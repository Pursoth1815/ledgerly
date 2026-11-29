import 'package:sms_parser/sms_parser.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

ParsedSms read(String name) {
  final f = fixtures.firstWhere((f) => f.name == name);
  final parsed = parseSms(address: f.address, body: f.body, receivedAt: f.received);
  expect(parsed, isNotNull, reason: name);
  return parsed!;
}

void main() {
  group('sender codes', () {
    test('drop the route prefix and the suffix', () {
      expect(senderCode('AX-YESBNK-S'), 'YESBNK');
      expect(senderCode('VM-YESBNK'), 'YESBNK');
      expect(senderCode('yesbnk'), 'YESBNK');
    });

    test('a phone number has none', () {
      expect(senderCode('+919876500000'), isNull);
      expect(senderCode('9876500000'), isNull);
    });

    test('promotions are marked', () {
      expect(isPromotional('AD-HDFCBK-P'), isTrue);
      expect(isPromotional('AD-HDFCBK-S'), isFalse);
    });
  });

  test('a credit card paid by UPI QR is a card expense', () {
    final s = read('yes_card_upi_qr');
    expect(s.senderCode, 'YESBNK');
    expect(s.kind, SmsKind.spend);
    expect(s.amountPaise, 70500);
    expect(s.method, SmsMethod.card);
    expect(s.channel, 'upi_qr');
    expect(s.last4, '4417');
    expect(s.payee, 'STATE TRANSPORT CO');
    expect(s.occurredAt, DateTime(2026, 11, 14, 10, 39, 21));
    expect(s.dateFromMessage, isTrue);
    expect(s.toPerson, isFalse);
  });

  test('a UPI payment from a bank account', () {
    final s = read('federal_upi');
    expect(s.kind, SmsKind.spend);
    expect(s.amountPaise, 6200);
    expect(s.method, SmsMethod.upi);
    expect(s.last4, '2210');
    expect(s.payee, 'malabarcorn@okaxis');
    expect(s.reference, '456712398765');
    expect(s.occurredAt, DateTime(2026, 11, 13, 10, 29));
  });

  test('money sent to a person is marked', () {
    final s = read('federal_person');
    expect(s.kind, SmsKind.spend);
    expect(s.amountPaise, 200000);
    expect(s.payee, 'Arun Kumar');
    expect(s.toPerson, isTrue);
    expect(s.occurredAt.day, 14);
  });

  test('HDFC UPI, written "Sent ... To SHOP"', () {
    final s = read('hdfc_upi_sent');
    expect(s.amountPaise, 125000);
    expect(s.method, SmsMethod.upi);
    expect(s.last4, '8124');
    expect(s.payee, 'SWIGGY');
    expect(s.toPerson, isFalse);
    expect(s.occurredAt.day, 11);
  });

  test('HDFC card, with its date and time joined', () {
    final s = read('hdfc_card');
    expect(s.method, SmsMethod.card);
    expect(s.channel, isNull);
    expect(s.last4, '2290');
    expect(s.payee, 'SWIGGY');
    expect(s.occurredAt, DateTime(2026, 11, 4, 20, 15, 30));
  });

  test('an ATM withdrawal is not spending', () {
    final s = read('hdfc_atm');
    expect(s.kind, SmsKind.atm);
    expect(s.amountPaise, 200000);
    expect(s.last4, '8124');
    expect(s.occurredAt, DateTime(2026, 11, 12, 18, 5));
  });

  test('ICICI card, the shop after the date', () {
    final s = read('icici_card');
    expect(s.method, SmsMethod.card);
    expect(s.amountPaise, 129900);
    expect(s.last4, '7781');
    expect(s.payee, 'AMAZON');
    expect(s.occurredAt.day, 7);
  });

  test('salary is money in, not spending', () {
    final s = read('icici_salary');
    expect(s.kind, SmsKind.moneyIn);
    expect(s.amountPaise, 5200000);
    expect(s.last4, '5520');
  });

  test('RBL card, "used for"', () {
    final s = read('rbl_card');
    expect(s.kind, SmsKind.spend);
    expect(s.method, SmsMethod.card);
    expect(s.last4, '5512');
    expect(s.payee, 'NETFLIX');
    expect(s.occurredAt, DateTime(2026, 11, 5, 20, 10));
  });

  test('an auto-debit counts as UPI', () {
    final s = read('indian_autodebit');
    expect(s.kind, SmsKind.spend);
    expect(s.method, SmsMethod.upi);
    expect(s.channel, 'auto_debit');
    expect(s.last4, '6630');
    expect(s.occurredAt.day, 5);
  });

  test('both halves of a card bill payment are not spending', () {
    expect(read('card_bill_from_bank').kind, SmsKind.cardPayment);
    final received = read('card_bill_received');
    expect(received.kind, SmsKind.cardPayment);
    expect(received.last4, '4417');
  });

  test('a debit card swipe counts as UPI', () {
    final s = read('debit_card_swipe');
    expect(s.method, SmsMethod.upi);
    expect(s.channel, 'debit_card');
    expect(s.last4, '8124');
    expect(s.payee, 'STATIONERY HUB');
  });

  test('no account or card named: the method is unknown', () {
    final s = read('unknown_method');
    expect(s.method, SmsMethod.unknown);
    expect(s.payee, 'PAYU MERCHANT');
  });

  for (final f in ignored) {
    test('ignores ${f.name}', () {
      expect(parseSms(address: f.address, body: f.body, receivedAt: f.received), isNull);
    });
  }

  group('dates', () {
    ParsedSms at(String body) =>
        parseSms(address: 'AD-HDFCBK-S', body: 'Rs 10 debited from A/c XX1111 $body', receivedAt: nov)!;

    test('every form banks use', () {
      expect(at('on 13-11-2026').occurredAt, DateTime(2026, 11, 13, 12));
      expect(at('on 05/11/26').occurredAt, DateTime(2026, 11, 5, 12));
      expect(at('on 13Nov26').occurredAt, DateTime(2026, 11, 13, 12));
      expect(at('on 03-Nov-26').occurredAt, DateTime(2026, 11, 3, 12));
      expect(at('on 03-Nov').occurredAt, DateTime(2026, 11, 3, 12));
      expect(at('on 2026-11-11').occurredAt, DateTime(2026, 11, 11, 12));
    });

    test('today keeps the time it arrived', () {
      expect(at('on 15-11-2026').occurredAt, nov);
    });

    test('a date in the future is not believed', () {
      final s = at('on 20-12-2026');
      expect(s.occurredAt, nov);
      expect(s.dateFromMessage, isFalse);
    });
  });

  group('identity', () {
    test('the same text from any route is one message', () {
      expect(smsIdentity('HDFCBK', 'Rs 10  debited'), smsIdentity('hdfcbk', 'Rs 10 debited'));
    });

    test('different text is a different message', () {
      expect(smsIdentity('HDFCBK', 'Rs 10 debited'), isNot(smsIdentity('HDFCBK', 'Rs 11 debited')));
      expect(smsIdentity('HDFCBK', 'Rs 10 debited'), isNot(smsIdentity('FEDBNK', 'Rs 10 debited')));
    });

    test('is 16 hex digits', () {
      expect(smsIdentity('HDFCBK', 'x'), matches(RegExp(r'^[0-9a-f]{16}$')));
    });
  });
}
