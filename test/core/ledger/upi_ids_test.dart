import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/upi_ids.dart';

/// The owner's own UPI IDs. Made-up names and IDs.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late UpiIdBook book;
  late String primary;
  late String savings;
  // The clock stands still, so the order can't come from it.
  final now = DateTime(2026, 12, 31, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    savings = await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'HDFCBK', last4: '8124');
    book = UpiIdBook(db, clock: () => now);
  });
  tearDown(() => db.close());

  Matcher fails(LedgerFailure failure) => throwsA(isA<LedgerException>().having((e) => e.failure, 'failure', failure));

  test('knows a UPI ID from what is typed', () {
    expect(cleanUpiId('  Asha.K-1@OkExample '), 'asha.k-1@okexample');
    for (final wrong in ['', 'asha', 'asha@', '@bank', 'asha k@bank', 'asha@example.com', 'a@b@c', 'asha@1bank']) {
      expect(cleanUpiId(wrong), isNull, reason: wrong);
    }
  });

  test('the QR says who to pay, and no amount', () {
    expect(
      upiPayText('asha@okexample', name: 'Asha K & Co'),
      'upi://pay?pa=asha@okexample&pn=Asha%20K%20%26%20Co&cu=INR',
    );
    expect(upiPayText('asha@okexample'), 'upi://pay?pa=asha@okexample&pn=asha&cu=INR');
  });

  test('a bank can have more than one; the one picked stays, whatever is added', () async {
    await book.add(primary, 'asha@okexample');
    await book.add(primary, 'asha@exphone');
    await book.add(savings, 'asha@example');
    var ids = await book.watch().first;
    expect(ids[primary]!.all, unorderedEquals(['asha@okexample', 'asha@exphone']));
    expect(ids[primary]!.shown, 'asha@okexample', reason: 'its first');
    await book.show('asha@exphone');
    await book.add(primary, 'asha@exthird');
    ids = await book.watch().first;
    expect(ids[primary]!.shown, 'asha@exphone', reason: 'picked, so not the one just added');
    expect(ids[savings]!.shown, 'asha@example');
    expect(await book.accounts(), {
      'asha@okexample': primary,
      'asha@exphone': primary,
      'asha@exthird': primary,
      'asha@example': savings,
    });
  });

  test('refuses what is not an ID, one already saved, and a card', () async {
    await book.add(primary, 'asha@okexample');
    await expectLater(book.add(primary, 'asha'), fails(LedgerFailure.invalidUpiId));
    await expectLater(book.add(savings, 'ASHA@okexample'), fails(LedgerFailure.duplicateUpiId));
    final kiwi = await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    await expectLater(book.add(kiwi, 'asha@exphone'), fails(LedgerFailure.notFound));
  });

  test('Undo brings a deleted one back as it was', () async {
    await book.add(primary, 'asha@okexample');
    await book.add(primary, 'asha@exphone');
    await book.show('asha@exphone');
    final gone = await book.remove('asha@exphone');
    expect((await book.watch().first)[primary]!.shown, 'asha@okexample');
    await book.restore(gone!);
    expect((await book.watch().first)[primary]!.shown, 'asha@exphone');
  });

  test('a removed account takes its IDs with it, and they can be used again', () async {
    await book.add(primary, 'asha@okexample');
    await ledger.removeAccount(primary);
    expect(await book.watch().first, isEmpty);
    expect(await book.accounts(), isEmpty);
    await book.add(savings, 'asha@okexample');
    expect(await book.accounts(), {'asha@okexample': savings});
  });
}
