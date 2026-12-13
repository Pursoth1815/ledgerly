import 'package:sms_parser/sms_parser.dart';
import 'package:test/test.dart';

import 'email_fixtures.dart';

/// Bank alert emails (Phase 6, part 3), in the owner's banks' wording,
/// scrambled.
void main() {
  ParsedSms read(String name) => parseEmail(body: emailFixtures.firstWhere((f) => f.name == name).body, now: dec)!;

  test('every email reads as a payment, and only its own part is read', () {
    for (final f in emailFixtures) {
      expect(
        parseEmail(body: f.body, now: dec)?.kind,
        SmsKind.spend,
        reason: f.name,
      );
    }
  });

  test('read as an SMS, the advice makes most of them unreadable or wrong', () {
    // "Never share your OTP" is skipped as an OTP message.
    expect(parsePasted(body: emailFixtures.first.body, now: dec), isNull);
  });

  test('ICICI: an online NEFT or IMPS payment to a person, from the savings account', () {
    final neft = read('icici_neft');
    expect(neft.amountPaise, 1240000);
    expect(neft.method, SmsMethod.upi);
    expect(neft.digits, '2210');
    expect(neft.payee, 'Asha K');
    expect(neft.toPerson, isTrue);
    expect(neft.occurredAt, DateTime(2026, 12, 2, 21, 41));
    expect(neft.reference, 'IN45120098765432');
    final imps = read('icici_imps');
    expect((imps.amountPaise, imps.reference, imps.toPerson), (275000, '451200987654', true));
    expect(imps.occurredAt, DateTime(2026, 12, 2, 20, 15));
  });

  test('ICICI card: the shop after Info, not the card holder in the limits', () {
    final card = read('icici_card');
    expect((card.amountPaise, card.method, card.digits), (34900, SmsMethod.card, '4417'));
    expect(card.payee, 'GOOGLEPLAY');
    expect(card.occurredAt, DateTime(2026, 12, 5, 11, 22, 7));
  });

  // Owner, 12 Dec 2026: ICICI's card email gave 02:19:04 for a payment made
  // at 2:19 pm, with no am or pm, so its SMS (at 2:19 pm) was not its twin.
  test('ICICI card: a time with no am or pm is the half of the day it came in', () {
    final body = emailFixtures
        .firstWhere((f) => f.name == 'icici_card')
        .body
        .replaceFirst('Dec 05, 2026 at 11:22:07', 'Dec 05, 2026 at 02:19:04');
    DateTime? at(DateTime now) => parseEmail(body: body, now: now)!.occurredAt;
    expect(at(DateTime(2026, 12, 5, 14, 20)), DateTime(2026, 12, 5, 14, 19, 4));
    expect(at(DateTime(2026, 12, 5, 2, 21)), DateTime(2026, 12, 5, 2, 19, 4));
    expect(at(DateTime(2026, 12, 6, 9)), DateTime(2026, 12, 5, 2, 19, 4), reason: 'another day: as written');
  });

  test('HDFC: the name shown for the UPI id, and the reference on its own line', () {
    final upi = read('hdfc_upi');
    expect((upi.amountPaise, upi.method, upi.digits), (64000, SmsMethod.upi, '5520'));
    expect(upi.payee, 'RAVI M');
    expect(upi.reference, '634512309876');
    expect(upi.occurredAt, DateTime(2026, 12, 5, 12), reason: 'a date only: midday');
  });

  test('HDFC card: the shop after towards, and a date written 27 Nov, 2026', () {
    final card = read('hdfc_card');
    expect((card.amountPaise, card.method, card.digits), (31800, SmsMethod.card, '2290'));
    expect(card.payee, 'SWIGGY PVT LTD FOO');
    expect(card.occurredAt, DateTime(2026, 11, 27, 13, 45, 10));
  });

  test('SBI card paid by UPI', () {
    final card = read('sbi_card');
    expect((card.amountPaise, card.method, card.channel, card.digits), (41250, SmsMethod.card, 'upi_qr', '7731'));
    expect((card.payee, card.reference), ('LAKEAUTOSERVICES', '634400112233'));
  });

  test('RBL card: the email is the SMS', () {
    final card = read('rbl_card');
    expect((card.amountPaise, card.digits, card.payee), (127500, '5566', 'LAKE VIEW MEALS'));
  });

  test("RBL card: the email of a bill's payment is its SMS (owner, 13 Dec 2026)", () {
    // It came on the day it says.
    final paid = parseEmail(body: rblPaymentEmail, now: DateTime(2026, 12, 11, 18))!;
    expect(
      (paid.kind, paid.amountPaise, paid.method, paid.digits),
      (SmsKind.cardPayment, 238000, SmsMethod.card, '42'),
    );
    expect(paid.payee, isNull, reason: 'not "realization", from "subject to realization"');
    expect((paid.occurredAt.year, paid.occurredAt.month, paid.occurredAt.day), (2026, 12, 11));
    expect(paid.dateFromMessage, isTrue);
  });

  test("ICICI card: a bill's payment names the card's last four, not its first (owner, 13 Dec 2026)", () {
    final paid = parseEmail(body: iciciCardPaymentEmail, now: DateTime(2026, 12, 7, 18))!;
    expect(
      (paid.kind, paid.amountPaise, paid.method, paid.last4),
      (SmsKind.cardPayment, 520000, SmsMethod.card, '7781'),
    );
    expect(paid.payee, isNull, reason: 'not "be of service to you", from its closing line');
  });

  test("YES Bank card: the UPI shop's name, without UPI_", () {
    final card = read('yes_card');
    expect((card.amountPaise, card.channel, card.digits), (18500, 'upi_qr', '4417'));
    expect(card.payee, 'LAKE MESS');
    expect(card.occurredAt, DateTime(2026, 12, 7, 13, 12, 45));
  });

  test('an email is told from an SMS', () {
    expect(emailFixtures.every((f) => f.name == 'rbl_card' || looksLikeEmail(f.body)), isTrue);
    expect(looksLikeEmail('Rs 62.00 debited from your A/c XX2210 to VPA lake@okaxis on 13-11-2026.'), isFalse);
  });

  test('an email of a payment that did not happen is still skipped', () {
    const failed = '''
Dear Customer,

Your transaction of Rs. 500.00 on your HDFC Bank Credit Card ending 2290 has failed.

Never share your OTP with anyone.''';
    expect(parseEmail(body: failed, now: dec), isNull);
  });
}
