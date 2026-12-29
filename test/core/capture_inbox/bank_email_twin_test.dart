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

  // Owner, 12 Dec 2026: a transfer's SMS pair was dealt with, and the bank's
  // email of the money arriving came back as a new card.
  test('the email of a self transfer already answered by its SMS pair is kept closed', () async {
    await ledger.addAccount(kind: AccountKind.bank, name: 'Spare', bankCode: 'ICICIT', last4: '864');
    await inbox.ingest([
      IncomingSms(
        address: 'AD-ICICIT-S',
        body: 'ICICI Bank Acc XX864 debited Rs. 7,350.00 on 07-Dec-26 InfoBIL*NEFT*IN12.Avl Bal Rs. 8,615.40.',
        receivedAt: at,
      ),
      IncomingSms(
        address: 'AD-HDFCBK-S',
        body:
            'Update! INR 7,350.00 deposited in HDFC Bank A/c XX5520 on 07-DEC-26 for '
            'NEFT Cr-ABCD0EF0001-ASHA KUMAR-Asha Kumar-INXXXXXXXXXX0000.Avl bal INR 9,615.40.',
        receivedAt: at.add(const Duration(minutes: 1)),
      ),
    ]);
    await inbox.dismissPair((await inbox.view()).pairs.single);
    await inbox.ingestEmails([
      email(
        'Dear Customer,\n\nUpdate! INR 7,350.00 deposited in HDFC Bank A/c XX5520 on 07-DEC-26 for '
        'NEFT Cr-ABCD0EF0001-ASHA KUMAR-Asha Kumar-INXXXXXXXXXX0000.\n\nWarm regards,\nHDFC Bank',
      ),
    ]);
    final view = await inbox.view();
    expect(view.items, isEmpty);
    expect(view.pairs, isEmpty);
    expect((await drafts('email')).single.status, 'dismissed');
  });

  // Owner, 12 Dec 2026: a card tap was shown twice, once from its SMS and
  // once from its email.
  test('an SMS that names no card is still the twin of its card\'s email', () async {
    const icici = 'icici.alerts@example.com';
    final card = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Amazon',
      bankCode: 'ICICIT',
      last4: '3861',
      alertEmail: icici,
    );
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Coral', bankCode: 'ICICIT', last4: '9902');
    await inbox.ingest([
      IncomingSms(
        address: 'AX-ICICIB-S',
        body: 'INR 340.00 spent using ICICI Bank Card on 07-Dec-26 on LAKE VIEW HOTEL. Avl Limit: INR 1,23,456.00.',
        receivedAt: at,
      ),
    ]);
    await inbox.ingestEmails([
      IncomingEmail(
        address: icici,
        text:
            'Dear Customer,\n\nYour ICICI Bank Credit Card XX3861 has been used for a transaction of INR 340.00 on '
            'Dec 07, 2026 at 13:12:39. Info: LAKE VIEW HOTEL.\n\nSincerely,\n\nTeam ICICI Bank',
        postedAt: at.add(const Duration(minutes: 2)),
      ),
    ]);
    final waiting = await inbox.pending();
    expect(waiting, hasLength(1));
    expect((await drafts('email')).single.accountId, card);
  });

  // Owner, 12 Dec 2026, with the bank's own wording (scrambled here): a self
  // transfer's arriving half by SMS, then the same credit by email.
  group('HDFC\'s credit alert by SMS and by email', () {
    const creditSms =
        'Credit Alert!\nRs.18250.00 credited to HDFC Bank A/c XX5520 on 07-12-26 from VPA *9081@hdfc (UPI 634500112233)';
    const creditMail = """
Dear Customer,

Greetings from HDFC Bank!

We're writing to inform you that Rs.18250.00 has been successfully credited to your HDFC Bank account ending in 5520.

Transaction Details:
a. Date: 07-12-26
b. Sender: Mr ASHA K (VPA: ****9081@hdfc)
c. UPI Reference No.: 634500112233

Thank you for banking with HDFC Bank.

Warm Regards,
HDFC Bank""";

    Future<void> transfer() async {
      await ledger.addAccount(kind: AccountKind.bank, name: 'Indian', bankCode: 'INDBNK', last4: '6630');
      await inbox.ingest([
        IncomingSms(
          address: 'AD-INDBNK-S',
          body: 'A/c *6630 debited Rs. 18250.00 on 07-12-26 to ASHA K. UPI:634500112233.',
          receivedAt: at,
        ),
        IncomingSms(address: 'AD-HDFCBK-S', body: creditSms, receivedAt: at.add(const Duration(minutes: 1))),
      ]);
      expect((await inbox.view()).pairs, hasLength(1));
    }

    test('after the self transfer was answered, the email stays closed', () async {
      await transfer();
      await inbox.dismissPair((await inbox.view()).pairs.single);
      await inbox.ingestEmails([email(creditMail, when: at.add(const Duration(minutes: 30)))]);
      final view = await inbox.view();
      expect(view.items, isEmpty);
      expect(view.pairs, isEmpty);
      expect((await drafts('email')).single.status, 'dismissed');
    });

    test('while the self transfer still waits, the email does not add a card', () async {
      await transfer();
      await inbox.ingestEmails([email(creditMail, when: at.add(const Duration(minutes: 30)))]);
      final view = await inbox.view();
      expect(view.items, isEmpty);
      expect(view.pairs, hasLength(1));
    });
  });

  // Owner, 12 Dec 2026: ICICI's card email writes 2:19 pm as 02:19:04.
  for (final emailFirst in [false, true]) {
    test('an ICICI card tap by SMS and by email waits once (email first: $emailFirst)', () async {
      const icici = 'icici.alerts@example.com';
      final card = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Amazon',
        bankCode: 'ICICIT',
        last4: '3861',
        alertEmail: icici,
      );
      final tapped = DateTime(2026, 12, 7, 14, 19, 30);
      final text = IncomingSms(
        address: 'AX-ICICIT-S',
        body:
            'INR 340.00 spent using ICICI Bank Card XX3861 on 07-Dec-26 on LAKE VIEW HOT. Avl Limit: INR 1,23,456.78. '
            'If not you, call the bank/SMS BLOCK 3861 to 9876500000.',
        receivedAt: tapped,
      );
      final mail = IncomingEmail(
        address: icici,
        text:
            'Dear Customer,\n\nYour ICICI Bank Credit Card XX3861 has been used for a transaction of INR 340.00 on '
            'Dec 07, 2026 at 02:19:04. Info: LAKE VIEW HOTEL.\n\nSincerely,\n\nTeam ICICI Bank',
        postedAt: tapped.add(const Duration(minutes: 1)),
      );
      if (emailFirst) {
        await inbox.ingestEmails([mail]);
        await inbox.ingest([text]);
      } else {
        await inbox.ingest([text]);
        await inbox.ingestEmails([mail]);
      }
      final waiting = await inbox.pending();
      expect(waiting, hasLength(1));
      expect(waiting.single.accountId, card);
    });
  }

  // Owner, 29 Dec 2026: RBL's card SMS comes from RBLCRD, not RBLBNK. It said
  // the card isn't saved, and its email waited as a second card.
  for (final emailFirst in [false, true]) {
    test('an RBL card spend from RBLCRD finds its card, and waits once (email first: $emailFirst)', () async {
      const rbl = 'rbl.alerts@example.com';
      final card = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Movies',
        bankCode: 'RBLBNK',
        last4: '5566',
        alertEmail: rbl,
      );
      final spent = DateTime(2026, 12, 7, 11, 4);
      const line =
          'INR1,275.00 spent at LAKE VIEW MEALS on RBL Bank credit card (5566) on 07-12-2026.AVL limit- INR52,100.00. '
          'Not you? Call 0220000000';
      final text = IncomingSms(address: 'AX-RBLCRD-S', body: line, receivedAt: spent);
      final mail = IncomingEmail(address: rbl, text: 'Dear Customer,\n\n$line', postedAt: spent);
      if (emailFirst) {
        await inbox.ingestEmails([mail]);
        await inbox.ingest([text]);
      } else {
        await inbox.ingest([text]);
        expect((await inbox.pending()).single.accountId, card);
        await inbox.ingestEmails([mail]);
      }
      expect((await inbox.pending()).single.accountId, card);
    });
  }

  // Owner, 13 Dec 2026: an RBL card bill paid through Kiwi came as Kiwi's
  // SMS, RBL's SMS and RBL's email; the email waited as a card of its own.
  for (final emailFirst in [false, true]) {
    test('a card bill told by the app, the card\'s SMS and its email waits once (email first: $emailFirst)', () async {
      const rbl = 'rbl.alerts@example.com';
      final card = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Movies',
        bankCode: 'RBLBNK',
        last4: '6642',
        alertEmail: rbl,
      );
      final paid = DateTime(2026, 12, 7, 11, 4);
      final app = IncomingSms(
        address: 'AX-KIWIAP-S',
        body: 'Your RBL Bank Credit Card XXXX-6642 bill of Rs. 2380.0 has been successfully paid via Kiwi.',
        receivedAt: paid,
      );
      final text = IncomingSms(
        address: 'AX-RBLBNK-S',
        body:
            'Payment of INR 2380.00 received on RBL Bank Credit Card XX42 on 07-12-2026, Avl Limit INR 54000.75. '
            'View - https://example.com/x',
        receivedAt: paid.add(const Duration(minutes: 1)),
      );
      final mail = IncomingEmail(
        address: rbl,
        text: '''
Dear ASHA K,

A payment of Rs.2380.00 has been received towards your RBL Bank Credit Card ending with 42 on 07-12-2026 through BBPS. Payment is subject to realization.

Available Credit Limit on your Card is Rs. 54000.75. Please find the payment details pertaining to your Credit Card Account below:

Payment received: Rs. 2380.00
Date of receipt: 07-12-2026
Payment reference no. : HGANP0ABC12345678901
Payment made towards Card no. : XXXX XXXX XXXX XX42

Sincerely,

RBL Bank''',
        postedAt: paid.add(Duration(minutes: emailFirst ? -1 : 3)),
      );
      if (emailFirst) {
        await inbox.ingestEmails([mail]);
        await inbox.ingest([app, text]);
      } else {
        await inbox.ingest([app, text]);
        await inbox.ingestEmails([mail]);
      }
      final view = await inbox.view();
      expect(view.count, 1, reason: 'one card bill, not an expense from the email');
      final shown = [...view.items, for (final pair in view.pairs) pair.into ?? pair.out].single;
      expect(shown.kind, InboxKind.cardPayment);
      expect(shown.accountId, card);
      final counted = await inbox.cardBillPayments(card, DateTime(2026, 12), DateTime(2026, 12, 31));
      expect(counted.paise, 238000, reason: 'the payment counts once');
    });
  }

  // Owner, 13 Dec 2026: ICICI's "payment received" email for a card bill
  // came hours after its SMS, which was already dismissed, and waited as a
  // card of its own.
  for (final dismissed in [false, true]) {
    test('a card bill\'s email hours after its SMS is the same bill (SMS dismissed: $dismissed)', () async {
      const icici = 'icici.cards@example.com';
      final card = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Shop',
        bankCode: 'ICICIT',
        last4: '7781',
        alertEmail: icici,
      );
      final paid = DateTime(2026, 12, 7, 11, 4);
      await inbox.ingest([
        IncomingSms(
          address: 'AX-ICICIT-S',
          body:
              'Dear Customer, Payment of INR 5,200.00 has been received on your ICICI Bank Credit Card Account '
              '4xxx7781 on 07-DEC-26.Thank you.',
          receivedAt: paid,
        ),
      ]);
      if (dismissed) await inbox.dismiss((await inbox.view()).items.single.id);
      await inbox.ingestEmails([
        IncomingEmail(
          address: icici,
          text: '''
Dear Customer,

Greetings from ICICI Bank!

We have received payment of INR 5,200.00 on your ICICI Bank Credit Card account 4000 XXXX XXXX 7781 on 07-Dec-2026.

Sincerely,
ICICI Bank Credit Cards Team.''',
          postedAt: paid.add(const Duration(hours: 3)),
        ),
      ]);
      final view = await inbox.view();
      expect(view.count, dismissed ? 0 : 1, reason: 'the email is the SMS told again');
      final counted = await inbox.cardBillPayments(card, DateTime(2026, 12), DateTime(2026, 12, 31));
      expect(counted.paise, 520000, reason: 'the payment counts once');
    });
  }
}
