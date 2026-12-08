import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// Bank emails into the Review Inbox (Phase 6, ADR 0018). Made-up emails,
/// addresses and digits only.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String kiwi;
  final posted = DateTime(2026, 12, 8, 13, 32);
  const address = 'asha.k@example.com';
  const text =
      'Dear Customer, INR 249.00 spent on YES BANK Card X4417 @UPI_ZEPTO MARKETPLACE 08-12-2026 01:31:22 pm. '
      'Avl Lmt INR 1,23,456.00. If not done by you, call the bank.';

  IncomingEmail email({String to = address, String body = text}) =>
      IncomingEmail(address: to, text: body, postedAt: posted, sender: 'YES BANK Alerts');

  Future<int> live() async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM ledger_transactions WHERE deleted_at IS NULL').getSingle())
          .read<int>('n');

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => posted);
    await ledger.ensureDefaults();
    kiwi = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankCode: 'YESBNK',
      last4: '4417',
      alertEmail: address,
    );
    inbox = CaptureInboxEngine(db, ledger, clock: () => posted);
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  test('a bank email to a saved alert email waits in the inbox, from an email, and is not money yet', () async {
    final report = await inbox.ingestEmails([email()]);
    expect(report.added, 1);
    final item = (await inbox.pending()).single;
    expect(item.isEmail, isTrue);
    expect(item.isPasted, isFalse);
    expect(item.senderCode, 'YESBNK');
    expect(item.accountId, kiwi);
    expect(item.amountPaise, 24900);
    expect(item.receivedAt, posted);
    expect(await live(), 0, reason: 'nothing detected is saved silently');
  });

  test('mail to an address that is not saved is not read', () async {
    final report = await inbox.ingestEmails([email(to: 'someone@example.com')]);
    expect(report.added, 0);
    expect(report.skipped, 1);
    expect(await inbox.pending(), isEmpty);
  });

  test('an email that is not a payment is not kept', () async {
    final report = await inbox.ingestEmails([email(body: 'Your statement for November is ready to view.')]);
    expect(report.added, 0);
    expect(await inbox.pending(), isEmpty);
  });

  test('the same email read twice is kept once', () async {
    await inbox.ingestEmails([email()]);
    final again = await inbox.ingestEmails([email(), email()]);
    expect(again.added, 0);
    expect(again.skipped, 2);
    expect(await inbox.pending(), hasLength(1));
  });

  test('the alert email picks the card when the digits fit two at one bank', () async {
    final other = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Second',
      bankCode: 'YESBNK',
      last4: '9417',
      alertEmail: 'asha.work@example.com',
    );
    // Three digits fit both cards; only one of them uses this address.
    final short = text.replaceFirst('X4417', 'XX417');
    await inbox.ingestEmails([email(to: 'asha.work@example.com', body: short)]);
    expect((await inbox.pending()).single.accountId, other);
  });

  test('without the alert email, three digits that fit two cards pick none', () async {
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Second', bankCode: 'YESBNK', last4: '9417');
    await inbox.ingest([
      IncomingSms(address: 'AX-YESBNK-S', body: text.replaceFirst('X4417', 'XX417'), receivedAt: posted),
    ]);
    expect((await inbox.pending()).single.accountId, isNull);
  });

  test('an email is never announced as a payment notification', () async {
    await inbox.ingestEmails([email()]);
    expect((await inbox.detectedAfter(0)).ids, isEmpty);
  });
}
