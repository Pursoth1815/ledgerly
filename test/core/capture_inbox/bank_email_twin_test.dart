import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// One payment told by SMS and by email waits once (Phase 6, part 3), and a
/// bank email can be pasted (part 4). The banks' wording, scrambled: every
/// digit, name, shop and address is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late String kiwi;
  late String salary;
  final at = DateTime(2026, 12, 7, 13, 13);
  const address = 'asha.k@example.com';

  const yesSms =
      'INR 185.00 spent on YES BANK Card X4417 @UPI_LAKE MESS 07-12-2026 01:12:45 pm. '
      'Avl Lmt INR 1,23,456.00. SMS BLKCC 4417 to 9876500000 if not you';
  const yesEmail = '''
Dear Customer,
Greetings from YES BANK.

INR 185.00 has been spent on your YES BANK Credit Card ending with 4417 at UPI_LAKE MESS on 07-12-2026 at 01:12:45 pm. Avl Bal INR 1,23,456.00. In case of suspicious transaction, to block your card, SMS BLKCC {Space}{Last 4 digits of card number} to 9876500000 from registered mobile number

Kindly notify the Bank of any unauthorized electronic banking transaction at the earliest.

This is a system generated message. Please do not reply to this mail.
Sincerely,
YES BANK''';
  const hdfcEmail = '''
Dear Customer,

Greetings from HDFC Bank!

Rs.640.00 is debited from your account ending 5520 towards VPA ******1234@ybl (RAVI M) on 07-12-26.

UPI transaction reference no.: 634512309876.

If you did not authorize this transaction, please report it immediately at:
a. When in India (Toll free): 000 000 0000
c. Or SMS 'BLOCK UPI' to 9876500000.

Warm regards,
HDFC Bank''';

  IncomingSms sms(String body, {DateTime? when}) =>
      IncomingSms(address: 'AX-YESBNK-S', body: body, receivedAt: when ?? at);
  IncomingEmail email(String body, {DateTime? when}) =>
      IncomingEmail(address: address, text: body, postedAt: when ?? at.add(const Duration(minutes: 2)));

  Future<List<CaptureDraft>> drafts(String source) =>
      (db.select(db.captureDrafts)..where((row) => row.source.equals(source))).get();

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => at);
    await ledger.ensureDefaults();
    kiwi = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankCode: 'YESBNK',
      last4: '4417',
      alertEmail: address,
    );
    salary = await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Salary',
      bankCode: 'HDFCBK',
      last4: '5520',
      alertEmail: address,
    );
    inbox = CaptureInboxEngine(db, ledger, clock: () => at.add(const Duration(minutes: 5)));
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  test('the SMS came first: its email is kept closed, as its copy, and the payment waits once', () async {
    await inbox.ingest([sms(yesSms)]);
    final report = await inbox.ingestEmails([email(yesEmail)]);
    expect(report.added, 0);
    final waiting = await inbox.pending();
    expect(waiting, hasLength(1));
    expect(waiting.single.isEmail, isFalse);
    final copy = (await drafts('email')).single;
    expect((copy.status, copy.settledWith), ('dismissed', waiting.single.id));
    expect(copy.body, isNull, reason: 'a copy keeps no text');
  });

  test('the email came first: its SMS is kept closed and never announced', () async {
    await inbox.ingestEmails([email(yesEmail, when: at)]);
    final before = DateTime(2026).millisecondsSinceEpoch;
    await inbox.ingest([sms(yesSms, when: at.add(const Duration(minutes: 3)))]);
    final waiting = await inbox.pending();
    expect(waiting.single.isEmail, isTrue);
    expect(waiting.single.accountId, kiwi);
    expect(waiting.single.payee, 'LAKE MESS');
    expect((await inbox.detectedAfter(before)).ids, isEmpty, reason: 'no notification for the copy');
    expect((await drafts('sms')).single.settledWith, waiting.single.id);
  });

  test('Looks Good on the one that waits saves one expense', () async {
    await inbox.ingest([sms(yesSms)]);
    await inbox.ingestEmails([email(yesEmail)]);
    await inbox.confirm((await inbox.pending()).single.id);
    final spent = await db.customSelect('SELECT COUNT(*) AS n FROM ledger_transactions').getSingle();
    expect(spent.read<int>('n'), 1);
    expect(await inbox.pending(), isEmpty);
  });

  test('the same amount on the same card hours apart is two payments', () async {
    await inbox.ingest([sms(yesSms)]);
    await inbox.ingestEmails([
      email(yesEmail.replaceAll('01:12:45 pm', '04:40:10 pm'), when: at.add(const Duration(hours: 3, minutes: 30))),
    ]);
    expect(await inbox.pending(), hasLength(2));
  });

  test('another amount, or another card, is another payment', () async {
    await inbox.ingest([sms(yesSms)]);
    await inbox.ingestEmails([
      email(yesEmail.replaceAll('INR 185.00', 'INR 186.00')),
      email(hdfcEmail.replaceAll('Rs.640.00', 'Rs.185.00')),
    ]);
    expect(await inbox.pending(), hasLength(3));
  });

  test('when two SMS could be its twin, the email waits too, for the owner', () async {
    await inbox.ingest([
      sms(yesSms),
      sms(yesSms.replaceAll('01:12:45 pm', '01:20:02 pm'), when: at.add(const Duration(minutes: 8))),
    ]);
    await inbox.ingestEmails([email(yesEmail)]);
    expect(await inbox.pending(), hasLength(3));
  });

  test('a copy is only ever one: the second email of the same amount waits', () async {
    await inbox.ingest([sms(yesSms)]);
    await inbox.ingestEmails([
      email(yesEmail),
      email(yesEmail.replaceAll('01:12:45 pm', '01:15:30 pm'), when: at.add(const Duration(minutes: 4))),
    ]);
    expect(await inbox.pending(), hasLength(2));
  });

  test('a pasted bank email is read without its greeting and advice (part 4)', () async {
    final read = await inbox.readPasted(hdfcEmail);
    expect(read.status, PasteStatus.found);
    final item = read.item!;
    expect((item.amountPaise, item.payee, item.accountId), (64000, 'RAVI M', salary));
    expect((await inbox.addPasted(hdfcEmail)).outcome, PasteOutcome.added);
    expect((await inbox.readPasted(hdfcEmail)).status, PasteStatus.already);
  });

  test('a pasted email of a payment its email already told is kept once', () async {
    await inbox.ingestEmails([email(hdfcEmail)]);
    expect((await inbox.addPasted(hdfcEmail)).outcome, isNot(PasteOutcome.added));
    expect(await inbox.pending(), hasLength(1));
  });
}
