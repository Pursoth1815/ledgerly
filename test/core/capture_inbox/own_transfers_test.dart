import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/upi_ids.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';

/// Self transfers there is no doubt about are not asked about (owner, 31 Dec
/// 2026). Every name, ID and number is made up.
void main() {
  late AppDatabase db;
  late CaptureInboxEngine inbox;
  late UpiIdBook book;
  late String primary;
  late String savings;
  var now = DateTime(2026, 11, 14, 11);

  IncomingSms sms(String address, String body) => IncomingSms(address: address, body: body, receivedAt: now);
  IncomingSms sent({String to = 'VPA asha.k@okhd', String ref = '612345678901', int rupees = 5000}) =>
      sms('VM-FEDBNK-S', 'Rs $rupees.00 debited from your A/c XX2210 to $to on 14-11-2026. UPI Ref No $ref');
  IncomingSms came({String? from, String ref = '612345678901', int rupees = 5000}) => sms(
    'AD-HDFCBK-S',
    'Rs $rupees.00 credited to A/c XX8124 on 14-11-26${from == null ? '' : ' from VPA $from'}. UPI Ref No $ref',
  );

  setUp(() async {
    now = DateTime(2026, 11, 14, 11);
    db = AppDatabase(NativeDatabase.memory());
    final ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    savings = await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124');
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
    book = UpiIdBook(db);
  });
  tearDown(() => db.close());

  Future<int> saved() async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM ledger_transactions').getSingle()).read<int>('n');

  Future<void> expectClosed() async {
    final view = await inbox.view();
    expect(view.count, 0);
    expect(await inbox.pending(), isEmpty);
    final line = view.ownTransfers.single;
    expect((line.amountPaise, line.fromId, line.toId), (500000, primary, savings));
    expect(await saved(), 0, reason: 'never spending');
  }

  test('the same reference from both banks, in either order', () async {
    for (final order in [
      [sent(to: 'SOMEONE'), came()],
      [came(), sent(to: 'SOMEONE')],
    ]) {
      await inbox.ingest([order.first]);
      expect((await inbox.view()).count, 1, reason: 'one message alone is not sure');
      await inbox.ingest([order.last]);
      await expectClosed();
      await db.delete(db.captureDrafts).go();
    }
  });

  test('money to an own UPI ID is sure on its own', () async {
    await book.add(savings, 'asha.k@okhd');
    await inbox.ingest([sent()]);
    await expectClosed();
  });

  test('the other bank’s message goes with it, before or after', () async {
    await book.add(savings, 'asha.k@okhd');
    for (final order in [
      [sent(), came(ref: '700000000009')],
      [came(ref: '700000000009'), sent()],
    ]) {
      await inbox.ingest([order.first]);
      await inbox.ingest([order.last]);
      await expectClosed();
      await db.delete(db.captureDrafts).go();
    }
  });

  test('the same amount from a friend still waits', () async {
    await book.add(savings, 'asha.k@okhd');
    for (final order in [
      [sent(), came(from: 'friend@okaxis', ref: '700000000009')],
      [came(from: 'friend@okaxis', ref: '700000000009'), sent()],
    ]) {
      await inbox.ingest([order.first]);
      await inbox.ingest([order.last]);
      final view = await inbox.view();
      expect(view.items.single.kind, InboxKind.moneyIn);
      expect(view.ownTransfers, hasLength(1));
      await db.delete(db.captureDrafts).go();
    }
  });

  test('the name alone, the amount alone and another ID still ask', () async {
    await ProfileNameStore(db).save('Asha Kumar');
    await book.add(savings, 'asha.k@okhd');
    await inbox.ingest([
      sent(to: 'ASHA KUMAR', rupees: 100),
      sent(to: 'GROCER', rupees: 200, ref: '700000000002'),
      came(rupees: 200, ref: '700000000003'),
      sent(to: 'VPA shop@okaxis', rupees: 300, ref: '700000000004'),
    ]);
    final view = await inbox.view();
    expect(view.ownTransfers, isEmpty);
    expect(view.count, 3);
  });

  test('Undo makes it a payment, and it is never closed again', () async {
    await book.add(savings, 'asha.k@okhd');
    await inbox.ingest([sent(), came()]);
    final id = (await inbox.view()).ownTransfers.single.id;
    await inbox.undoOwnTransfer(id);
    // Something else comes, so the inbox is looked through again.
    await inbox.ingest([sent(to: 'GROCER', rupees: 200, ref: '700000000002')]);
    final view = await inbox.view();
    expect(view.ownTransfers, isEmpty);
    expect(view.pairs, isEmpty);
    expect(view.items, hasLength(3));
    await expectLater(inbox.undoOwnTransfer(id), throwsA(isA<InboxException>()));
  });

  test('the line leaves after a week', () async {
    await book.add(savings, 'asha.k@okhd');
    await inbox.ingest([sent()]);
    now = now.add(const Duration(days: 8));
    expect((await inbox.view()).ownTransfers, isEmpty);
    expect(await inbox.pending(), isEmpty);
  });
}
