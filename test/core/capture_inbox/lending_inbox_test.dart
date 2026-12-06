import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/repayment_matches.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// Detected payments that are loans or repayments (Phase 4). Everything here
/// is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String primary;
  final now = DateTime(2026, 11, 15, 11);

  Matcher refuses(InboxFailure failure) => throwsA(isA<InboxException>().having((e) => e.failure, 'failure', failure));
  Matcher fails(LedgerFailure failure) => throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', failure));

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  var count = 0;

  /// A detected item, as the parser would have left it.
  Future<String> detect(InboxKind kind, {int paise = 150000, String? payee = 'MEENA R', String? method = 'upi'}) async {
    final id = 'item-${count++}';
    await db
        .into(db.captureDrafts)
        .insert(
          CaptureDraftsCompanion.insert(
            id: id,
            identity: id,
            source: 'sms',
            senderCode: const Value('FEDBNK'),
            body: const Value('made up'),
            receivedAt: now.millisecondsSinceEpoch,
            occurredAt: now.millisecondsSinceEpoch,
            kind: kind.db,
            amountPaise: paise,
            method: Value(method),
            payee: Value(payee),
            toPerson: Value(kind == InboxKind.spend),
            accountId: Value(primary),
            status: 'pending',
            transactionId: 'transaction-$id',
            createdAt: now.millisecondsSinceEpoch,
            updatedAt: now.millisecondsSinceEpoch,
          ),
        );
    return id;
  }

  Future<String> asLoan(String id, {String person = 'Meena', int paise = 150000}) =>
      inbox.confirmLoan(id, person: person, amountPaise: paise, fromAccountId: primary, occurredAt: now);
  Future<String> lend(String person, int paise) =>
      ledger.recordLoan(person: person, amountPaise: paise, fromAccountId: primary, occurredAt: DateTime(2026, 11, 2));
  Future<CaptureDraft> draft(String id) => (db.select(db.captureDrafts)..where((d) => d.id.equals(id))).getSingle();

  group('Add to Lending', () {
    test('saves a loan once, under the id it was given, and removes the text', () async {
      final id = await detect(InboxKind.spend, method: 'net_banking');
      expect((await ledger.lending()).people, isEmpty, reason: 'nothing detected is saved silently');
      expect(await asLoan(id), 'transaction-$id');
      final entry = (await ledger.lending()).people.single.entries.single;
      expect((entry.id, entry.amountPaise, entry.account?.id), ('transaction-$id', 150000, primary));
      final saved = await (db.select(db.ledgerTransactions)).getSingle();
      expect(saved.paymentMethod, 'net_banking');
      expect(((await draft(id)).status, (await draft(id)).body), ('confirmed', null));
      expect((await inbox.view()).isEmpty, isTrue);
      await expectLater(asLoan(id), refuses(InboxFailure.alreadyHandled));
      final report = await ledger.watchSpending(DateTime(2026, 11), DateTime(2026, 12)).first;
      expect(report.entries, isEmpty);
    });

    test('takes one marked as lent, and Undo puts it back under Lent', () async {
      final id = await detect(InboxKind.spend);
      await inbox.markLent(id);
      await asLoan(id);
      expect((await inbox.view()).lent, isEmpty);
      await inbox.undoConfirm(id);
      expect((await inbox.view()).lent.single.id, id);
      expect((await ledger.lending()).people, isEmpty);
      // It has a new id, so it can be added again.
      expect(await asLoan(id), isNot('transaction-$id'));
      expect((await ledger.lending()).owedPaise, 150000);
    });

    test('cannot be undone once something was paid back', () async {
      final id = await detect(InboxKind.spend);
      await asLoan(id);
      await ledger.recordRepayment(
        personId: (await ledger.lending()).people.single.id,
        amountPaise: 5000,
        toAccountId: primary,
        occurredAt: now,
      );
      await expectLater(inbox.undoConfirm(id), fails(LedgerFailure.loanHasRepayments));
      expect((await draft(id)).status, 'confirmed', reason: 'all of it is undone, or none');
      expect((await ledger.lending()).owedPaise, 145000);
    });

    test('is refused for anything that is not money out', () async {
      for (final kind in [InboxKind.moneyIn, InboxKind.atm, InboxKind.cardPayment]) {
        await expectLater(asLoan(await detect(kind)), refuses(InboxFailure.notSpending));
      }
      expect((await ledger.lending()).people, isEmpty);
    });

    test('keeps the item when the loan cannot be saved', () async {
      final id = await detect(InboxKind.spend);
      await expectLater(asLoan(id, person: ' '), fails(LedgerFailure.invalidPerson));
      expect(((await draft(id)).status, (await draft(id)).body), ('pending', 'made up'));
    });
  });

  group('Record as repayment', () {
    test('saves once, and Undo brings the item back', () async {
      await lend('Karthik', 210000);
      final personId = (await ledger.lending()).people.single.id;
      final id = await detect(InboxKind.moneyIn, paise: 80000, payee: 'KARTHIK');
      Future<String> save(int paise) =>
          inbox.confirmRepayment(id, personId: personId, amountPaise: paise, toAccountId: primary, occurredAt: now);
      await expectLater(save(210001), fails(LedgerFailure.moreThanOwed));
      expect((await draft(id)).status, 'pending');
      expect(await save(80000), 'transaction-$id');
      expect((await ledger.lending()).owedPaise, 130000);
      await expectLater(save(80000), refuses(InboxFailure.alreadyHandled));
      await inbox.undoConfirm(id);
      expect((await ledger.lending()).owedPaise, 210000);
      expect((await inbox.view()).items.single.id, id);
    });

    test('is refused for money out', () async {
      await lend('Karthik', 210000);
      final id = await detect(InboxKind.spend);
      await expectLater(
        inbox.confirmRepayment(
          id,
          personId: (await ledger.lending()).people.single.id,
          amountPaise: 1100,
          toAccountId: primary,
          occurredAt: now,
        ),
        refuses(InboxFailure.notMoneyIn),
      );
    });
  });

  group('the suggestion', () {
    Future<List<RepaymentMatch>> matches() async => matchRepayments((await inbox.view()).items, await ledger.lending());

    test('is by name, only for money in, and only while something is owed', () async {
      await lend('Karthik', 210000);
      await detect(InboxKind.spend, payee: 'KARTHIK');
      await detect(InboxKind.moneyIn, payee: null);
      await detect(InboxKind.moneyIn, payee: 'Someone Else');
      final id = await detect(InboxKind.moneyIn, paise: 80000, payee: 'karthik.s@okaxis');
      final match = (await matches()).single;
      expect((match.item.id, match.person.name, match.owedAfterPaise), (id, 'Karthik', 130000));
      await ledger.writeOff(match.person.id);
      expect(await matches(), isEmpty);
    });

    test('a whole name beats part of one, and a tie suggests nobody', () async {
      await lend('Arun Kumar', 11000);
      await lend('Arun Das', 11000);
      await detect(InboxKind.moneyIn, payee: 'ARUN');
      expect(await matches(), isEmpty);
      await detect(InboxKind.moneyIn, payee: 'DAS ARUN');
      expect((await matches()).single.person.name, 'Arun Das');
    });

    test('more than is owed has no amount left over to show', () async {
      await lend('Karthik', 11000);
      await detect(InboxKind.moneyIn, paise: 11001, payee: 'KARTHIK');
      expect((await matches()).single.owedAfterPaise, isNull);
    });
  });

  group('Is this lending?', () {
    Future<List<String>> asked({String? ownName}) async {
      final items = (await inbox.view()).items;
      final repayments = matchRepayments(items, await ledger.lending());
      return [for (final item in matchLendingQuestions(items, repayments, ownName: ownName)) item.payee ?? 'no name'];
    }

    test('asks about money in that no Money back card asks about, even with no name', () async {
      await lend('Karthik', 210000);
      await detect(InboxKind.moneyIn, payee: 'KARTHIK');
      await detect(InboxKind.moneyIn, payee: 'DEEPA S');
      await detect(InboxKind.moneyIn, payee: null);
      await detect(InboxKind.spend, payee: 'MEENA R');
      expect(await asked(), unorderedEquals(['DEEPA S', 'no name']));
    });

    test('never for the owner, a refund, salary, interest or a company', () async {
      await detect(InboxKind.moneyIn, payee: 'ASHA KUMAR');
      await detect(InboxKind.moneyIn, payee: 'Refund from Lake Foods');
      await detect(InboxKind.moneyIn, payee: 'SALARY');
      await detect(InboxKind.moneyIn, payee: 'Savings interest');
      await detect(InboxKind.moneyIn, payee: 'River Stones Pvt Ltd');
      await detect(InboxKind.moneyIn, payee: 'DEEPA S');
      expect(await asked(ownName: 'Asha Kumar'), ['DEEPA S']);
    });
  });

  group('typed in by hand first', () {
    IncomingSms sms(String body) => IncomingSms(address: 'VM-FEDBNK-S', body: body, receivedAt: now);

    test('the SMS of a loan is attached to it, not added again', () async {
      await ledger.recordLoan(person: 'Meena', amountPaise: 6200, fromAccountId: primary, occurredAt: now);
      final report = await inbox.ingest([
        sms('Rs 62.00 debited from your A/c XX2210 to VPA meena@okaxis on 15-11-2026 10:29. UPI Ref No 456712398765'),
      ]);
      expect((report.matched, report.added), (1, 0));
      expect((await ledger.lending()).owedPaise, 6200);
    });

    test('the SMS of a repayment is attached to it, and other money in still waits', () async {
      await lend('Meena', 11000);
      await ledger.recordRepayment(
        personId: (await ledger.lending()).people.single.id,
        amountPaise: 6200,
        toAccountId: primary,
        occurredAt: now,
      );
      final same = sms(
        'Rs 62.00 credited to your A/c XX2210 from VPA meena@okaxis on 15-11-2026. UPI Ref 456712398766',
      );
      final other = sms(
        'Rs 63.00 credited to your A/c XX2210 from VPA meena@okaxis on 15-11-2026. UPI Ref 456712398767',
      );
      final report = await inbox.ingest([same, other]);
      expect((report.matched, report.added), (1, 1));
      expect((await inbox.pending()).single.amountPaise, 6300);
    });
  });
}
