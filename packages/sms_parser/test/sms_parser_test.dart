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

  test('Indian Bank names the person and not their account', () {
    final s = parseSms(
      address: 'AD-INDBNK-S',
      body:
          'Sent Rs.150.00 from A/c *6630 on 14-11-26 to ASHA KUMAR.RRN 633400000001.Avl Bal Rs.1234.50.'
          'Not you?SMS BLOCK to 9200000000-Indian Bank',
      receivedAt: nov,
    )!;
    expect(s.kind, SmsKind.spend);
    expect(s.amountPaise, 15000);
    expect(s.method, SmsMethod.upi);
    expect(s.last4, '6630');
    expect(s.payee, 'ASHA KUMAR');
    expect(s.reference, '633400000001');
  });

  test('a UPI reference written as "UPI:" and twelve digits', () {
    final s = parseSms(
      address: 'AD-INDBNK-S',
      body: 'A/c *6630 debited Rs. 150.00 on 14-11-26 to ASHA K. UPI:633400000001. -Indian Bank',
      receivedAt: nov,
    )!;
    expect(s.reference, '633400000001');
    expect(s.last4, '6630');
  });

  group('money back is never spending, even when the old payment comes first', () {
    ParsedSms? parse(String body) => parseSms(address: 'AX-YESBNK-S', body: body, receivedAt: nov);

    test('a dispute settled in your favour', () {
      final f = fixtures.firstWhere((f) => f.name == 'yes_dispute_credited');
      final sms = parseSms(address: f.address, body: f.body, receivedAt: f.received)!;
      expect(sms.kind, SmsKind.moneyIn);
      expect(sms.amountPaise, 51240);
      expect(sms.method, SmsMethod.card);
      expect(sms.last4, '4417');
      expect(sms.payee, 'STATE TRANSPORT IND');
      expect(sms.occurredAt.day, 12);
    });

    test('a refund to the card, though it also says what is due (owner, 29 Dec 2026)', () {
      final f = fixtures.firstWhere((f) => f.name == 'yes_card_refund');
      final sms = parse(f.body)!;
      expect(sms.kind, SmsKind.moneyIn);
      expect(sms.amountPaise, 51240);
      expect(sms.method, SmsMethod.card);
      expect(sms.last4, '4417');
      expect(sms.payee, isNull);
      expect(sms.reference, '633400000002');
      expect(sms.occurredAt, DateTime(2026, 11, 12, 12));
      // Without the card's digits, it is still read.
      final bare = parse(f.body.replaceFirst('ending 4417', 'ending '))!;
      expect((bare.kind, bare.method, bare.last4), (SmsKind.moneyIn, SmsMethod.card, null));
      // A bill's own message, and a payment towards it, are as before.
      expect(parse('Current Total Amount Due on your YES BANK Credit Card is INR 8450.00 due on 07-12-26.'), isNull);
      expect(
        parse('Payment of INR 8,450.00 has been received on your YES BANK Credit Card X4417 on 10-11-2026.')!.kind,
        SmsKind.cardPayment,
      );
    });

    test('a payment that has been reversed or refunded', () {
      for (final done in ['has been reversed', 'has been refunded', 'was reversed']) {
        final sms = parse('Your transaction of Rs 300.00 at BOOK SHOP on YES BANK Card X4417 $done on 12-11-2026.');
        expect(sms!.kind, SmsKind.moneyIn, reason: done);
      }
    });

    test('a payment that only mentions disputes or refunds is still spending', () {
      for (final body in [
        'Rs.54.00 spent on your Credit Card ending with 4417 at BOOK SHOP on 11-11-26. Not you? Report at '
            'https://bank.example/Dispute',
        'Rs 99.00 debited from A/c XX2210 to BOOK SHOP; BOOK SHOP credited. To raise a dispute call 18000000000.',
        'INR 75.00 spent on YES BANK Card X4417 at BOOK SHOP. If cancelled, it will be refunded.',
      ]) {
        expect(parse(body)!.kind, SmsKind.spend, reason: body);
      }
    });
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

  test('a bill paid from a bank is a bank debit, even when it names the card', () {
    final s = parseSms(
      address: 'AD-FEDBNK-S',
      body: 'Rs 8,450.00 debited from your A/c XX2210 towards Credit Card payment on 10-11-2026.',
      receivedAt: nov,
    )!;
    expect(s.kind, SmsKind.cardPayment);
    expect(s.method, SmsMethod.upi);
    expect(s.last4, '2210');
    expect(read('card_bill_received').method, SmsMethod.card);
  });

  group('a card bill paid through an app such as Kiwi', () {
    ParsedSms? parse(String body, {String from = 'AX-KIWIAP-S'}) =>
        parseSms(address: from, body: body, receivedAt: nov);

    test('is a card bill on the card, for any bank and any sender', () {
      for (final bank in ['YES Bank', 'RBL Bank', 'HDFC Bank', 'SBI', 'Some New Bank']) {
        for (final from in ['AX-KIWIAP-S', 'AX-YESBNK-S']) {
          final s = parse(
            'Your $bank Credit Card XXXX-4417 bill of Rs. 8450.0 has been successfully paid via Kiwi.',
            from: from,
          )!;
          expect(s.kind, SmsKind.cardPayment, reason: bank);
          expect(s.method, SmsMethod.card, reason: bank);
          expect(s.channel, billAppChannel, reason: bank);
          expect(s.cardBank, bank);
          expect(s.last4, '4417', reason: bank);
          expect(s.amountPaise, 845000, reason: bank);
          expect(s.payee, isNull, reason: bank);
        }
      }
    });

    test('paid through UPI in the app, it is still not a purchase by UPI QR', () {
      final s = parse('Your YES Bank Credit Card XXXX-4417 bill of Rs. 512.5 has been paid via Kiwi UPI.')!;
      expect((s.kind, s.channel, s.amountPaise), (SmsKind.cardPayment, billAppChannel, 51250));
    });

    test('a bank that says which account paid is the bank’s own message', () {
      final s = parse(
        'Your YES Bank Credit Card bill of Rs. 8450.00 has been paid from A/c XX2210 on 10-11-2026.',
        from: 'AD-FEDBNK-S',
      )!;
      expect((s.kind, s.method, s.last4), (SmsKind.cardPayment, SmsMethod.upi, '2210'));
      expect(s.channel, isNull);
      expect(s.cardBank, isNull);
    });

    test('a purchase on the card, and the card’s own message, are not marked', () {
      expect(read('yes_card_upi_qr').cardBank, isNull);
      expect(read('card_bill_received').channel, isNull);
      expect(
        parse('INR 75.00 spent on YES Bank Credit Card XXXX-4417 at KIWI FRUITS.', from: 'AX-YESBNK-S')!.kind,
        SmsKind.spend,
      );
    });
  });

  group('who sent money in', () {
    String? sender(String body) {
      final s = parseSms(address: 'AD-HDFCBK-S', body: body, receivedAt: nov)!;
      expect(s.kind, SmsKind.moneyIn, reason: body);
      return s.payee;
    }

    test('a code, a branch or another word is never a name', () {
      expect(read('icici_salary_info').payee, isNull);
      expect(read('hdfc_cash_deposit').payee, isNull);
      for (final rest in [
        'by Rs.500.00 on 12-11-26',
        'by INR 500.00 on 12-11-26',
        'by UPI on 12-11-26',
        'by NEFT on 12-11-26',
        'by cash deposit on 12-11-26',
        'by cheque no 0001 on 12-11-26',
        'by transfer on 12-11-26',
        'by 12-11-26',
        'by INFT00012345 on 12-11-26',
        'from A/c XX2210 on 12-11-26',
        'from XX2210 on 12-11-26',
        'from HDFC Bank on 12-11-26',
        'from Lake Bank on 12-11-26',
        'on 12-11-26. If not done by you, call 18000000000',
        'on 12-11-26, not by you, call 18000000000',
        'on 12-11-26. Check by calling 18000000000.',
        'on 12-11-26. Beware of calls from Fraudsters.',
        'on 12-11-26 at LAKE VIEW BRANCH. Info: SAL*0001',
        'on 12-11-26. Deposits are subject to clearing',
      ]) {
        expect(sender('Rs.500.00 credited to A/c XX8124 $rest'), isNull, reason: rest);
      }
    });

    test('who received it is not who sent it', () {
      expect(sender('Premium Rs.1500.0 for Policy No 0001 received by LAKE OFFICE on 06/11/2026.'), isNull);
      expect(sender('Rs.1500.0 received by asha@okaxis on 06/11/2026.'), isNull);
    });

    test('the name is read where the message gives it', () {
      expect(read('hdfc_neft').payee, 'ASHA KUMAR');
      expect(read('indian_credit').payee, 'Asha Kumar');
      expect(read('icici_salary').payee, 'ACME TECH');
      for (final (rest, name) in [
        ('by MR. ASHA KUMAR on 12-11-26', 'ASHA KUMAR'),
        ('by NEFT from ACME TECH. Avl bal Rs 10', 'ACME TECH'),
        ('from VPA asha.k@okaxis (UPI 600000000001)', 'asha.k@okaxis'),
        ('on 12-11-26 from ASHA KUMAR. Not done by you? Call 18000000000', 'ASHA KUMAR'),
      ]) {
        expect(sender('Rs.500.00 credited to A/c XX8124 $rest'), name);
      }
      expect(sender('Rs 500 received from Asha Kumar in A/c XX8124.'), 'Asha Kumar');
    });

    test('a refund still names the shop', () {
      expect(read('yes_dispute_credited').payee, 'STATE TRANSPORT IND');
      expect(sender('Rs 300.00 paid to BOOK SHOP has been refunded to A/c XX8124.'), 'BOOK SHOP');
    });
  });

  group('card digits', () {
    test('in brackets, and after the first digit', () {
      expect(read('rbl_card_brackets').last4, '5512');
      expect(read('rbl_card_brackets').payee, 'LAKE BOOKS');
      expect(read('icici_bill_received').last4, '7781');
    });

    test('fewer than four are never filled in', () {
      expect(read('rbl_bill_received').last4, isNull);
      expect(read('icici_salary_info').last4, isNull);
    });

    ParsedSms icici(String body) => parseSms(address: 'AD-ICICIT-S', body: body, receivedAt: nov)!;

    test('two or three are read as they are, with the words that show them', () {
      expect((read('rbl_bill_received').digits, read('rbl_bill_received').digitsText), ('12', 'Card XX12'));
      expect((read('icici_salary_info').digits, read('icici_salary_info').digitsText), ('520', 'Account XX520'));
      final debit = icici('ICICI Bank Acct XX864 debited for Rs 150.00 on 14-Nov-26; LAKE FOODS credited.');
      expect((debit.kind, debit.method, debit.last4, debit.shortDigits), (SmsKind.spend, SmsMethod.upi, null, '864'));
      expect(icici('Rs 10.00 debited from A/c 5xxx864 on 14-Nov-26.').digits, '864');
      expect(icici('Rs 10.00 debited from A/c ending XX864 on 14-Nov-26.').digits, '864');
      // Four are still four.
      final four = icici('ICICI Bank Account XX4864 credited:Rs. 10.00 on 14-Nov-26.');
      expect((four.last4, four.shortDigits, four.digits, four.digitsText), ('4864', null, '4864', 'Account XX4864'));
    });

    test('the owner’s own account is read, not the other one', () {
      // Who was paid can show four digits.
      expect(icici('Acct XX864 debited for Rs 10.00 on 14-Nov-26 & A/c XX7742 credited.').digits, '864');
      expect(icici('Rs 10.00 sent to HDFC Bank A/c XX927 from your A/c XX864 on 14-Nov-26.').digits, '864');
      // So can who paid.
      expect(icici('Received Rs 10.00 from HDFC Bank A/c XX927 in your A/c XX7742 on 14-Nov-26.').digits, '7742');
      expect(icici('Rs 10.00 credited by NEFT in A/c XX864 on 14-Nov-26.').digits, '864');
      // A bank's message that names the card it paid.
      expect(icici('Rs 10.00 debited from A/c XX864 towards your credit card XX12 on 14-Nov-26.').digits, '864');
      expect(icici('Rs 10.00 debited via Debit Card XX12 from A/c XX864 on 14-Nov-26.').digits, '864');
    });

    test('a short number that is not masked, or is not an account’s, is never digits', () {
      for (final body in [
        'Rs 150.00 debited from your account on 14-Nov-26. Ref 864.',
        'Rs 150.00 debited from your account 864 on 14-Nov-26.',
        'Rs 150.00 debited from your A/c XX864,500.00 on 14-Nov-26.',
        'Rs 150.00 debited from your account ending 30 Nov.',
        'Rs 150.00 debited from your account on 14-Nov-26. Shop code XX864.',
      ]) {
        expect(icici(body).digits, isNull, reason: body);
      }
    });
  });

  test('a shop after a payment company’s code is read', () {
    ParsedSms card(String shop) => parseSms(
      address: 'VM-HDFCBK-S',
      body: 'Spent Rs.420 On HDFC Bank Card 2290 At $shop On 2026-11-04:20:15:30.Not You? Call 18001234567',
      receivedAt: nov,
    )!;
    expect(read('hdfc_card_gateway').payee, 'LAKE FOODS PVT LTD');
    expect(card('PYU*LAKE BOOKS').payee, 'LAKE BOOKS');
    // A longer word before the star is part of the name.
    expect(card('LAKESIDE*BOOKS').payee, 'LAKESIDE BOOKS');
    expect(card('LAKE BOOKS').payee, 'LAKE BOOKS');
  });

  test('a mandate that was paid names who it was for', () {
    ParsedSms? debit(String words) =>
        parseSms(address: 'AD-INDBNK-S', body: 'Your A/c *6630 is debited with Rs.640.00 $words', receivedAt: nov);
    for (final (words, name) in [
      ('towards mandate for LakeGold on 14-11-26. RRN 112233445566.', 'LakeGold'),
      ('towards mandate for LAKE GOLD on 14-Nov-26', 'LAKE GOLD'),
      ('towards UPI mandate for Lake Gold. Call 18001234567 to block.', 'Lake Gold'),
      ('towards your autopay mandate for LakeGold via UPI.', 'LakeGold'),
      ('towards e-mandate for LakeGold on 14-11-26', 'LakeGold'),
    ]) {
      final s = debit(words)!;
      expect((s.kind, s.payee, s.amountPaise), (SmsKind.spend, name, 64000), reason: words);
      expect((s.method, s.channel, s.toPerson), (SmsMethod.upi, 'auto_debit', false), reason: words);
    }
    // An amount, an account or another plain word is never a name.
    for (final words in [
      'towards mandate for Rs.640.00 on 14-11-26.',
      'towards mandate for INR 640 on 14-11-26.',
      'towards mandate for A/c *7742 on 14-11-26.',
      'towards mandate for your account on 14-11-26.',
      'towards mandate on 14-11-26.',
    ]) {
      expect(debit(words)!.payee, isNull, reason: words);
    }
    // Not paid yet, or only set up, is still never read.
    expect(
      parseSms(
        address: 'AD-INDBNK-S',
        body: 'Rs.640.00 will be debited from A/c *6630 towards mandate for LakeGold on 14-11-26.',
        receivedAt: nov,
      ),
      isNull,
    );
    expect(debit('limit: your mandate for LakeGold is created.'), isNull);
  });

  group('a standing instruction that was paid', () {
    String paid(String shop, {String on = 'ICICI Bank Credit Card 7781'}) =>
        'We have successfully processed payment of INR 640.00 to Merchant $shop, as per Standing Instruction '
        'AbCdEf1234 on 06/11/2026 for $on. To manage your Standing Instructions, visit the bank - Personal - '
        'Cards - Manage Standing Instructions. Call 18001234567 for queries.';
    ParsedSms? icici(String body) => parseSms(address: 'AD-ICICIT-S', body: body, receivedAt: nov);

    test('is spending on the card, at the shop and on its day, by SMS or pasted', () {
      for (final s in [icici(paid('Lake Play')), parsePasted(body: paid('Lake Play'), now: nov)]) {
        expect((s?.kind, s?.amountPaise, s?.method), (SmsKind.spend, 64000, SmsMethod.card));
        expect((s!.last4, s.payee, s.toPerson), ('7781', 'Lake Play', false));
        expect((s.occurredAt.year, s.occurredAt.month, s.occurredAt.day), (2026, 11, 6));
        expect((s.dateFromMessage, s.reference), (true, null));
      }
      for (final shop in ['LAKEFLIX.COM', 'Lake.com/bill', 'LAKE PLAY']) {
        expect(icici(paid(shop))!.payee, shop);
      }
      final account = icici(paid('Lake Play', on: 'ICICI Bank Account XX864'))!;
      expect((account.kind, account.method, account.digits), (SmsKind.spend, SmsMethod.upi, '864'));
    });

    test('that failed, or is only a request or a refund, is not spending', () {
      for (final body in [
        'We have not successfully processed payment of INR 640.00 to Merchant Lake Play for Credit Card 7781.',
        'We have unsuccessfully processed payment of INR 640.00 to Merchant Lake Play for Credit Card 7781.',
        'Payment of INR 640.00 to Merchant Lake Play for Credit Card 7781 could not be processed.',
        'Your request for INR 640.00 is processed for Credit Card 7781.',
        'We have successfully processed refund of INR 640.00 for Credit Card 7781.',
      ]) {
        expect(icici(body)?.kind, isNot(SmsKind.spend), reason: body);
      }
      expect(
        icici('We have successfully processed payment of INR 640.00 towards your Credit Card 7781.')?.kind,
        SmsKind.cardPayment,
      );
    });
  });

  group('a debit that has not happened yet', () {
    ParsedSms? icici(String body) => parseSms(address: 'AD-ICICIT-S', body: body, receivedAt: nov);

    test('is never read, by SMS or pasted', () {
      const notice =
          'Payment of INR 640.00 towards Merchant Lake Play to be debited from ICICI Bank Credit Card 7781, '
          'as per Standing Instruction AbCdEf1234';
      for (final body in [
        '$notice, is due by 18/11/2026. To cancel this debit, visit the bank.',
        '$notice.',
        '$notice on 18/11/2026.',
        'Rs.640.00 is to be auto-debited from A/c XX864 on 18-11-26 for LakeGold.',
        'Rs.640.00 to be charged to your Credit Card XX7781 on 18-11-26 at LAKE PLAY.',
        'Rs.640.00 will be charged to your Credit Card XX7781 on 18-11-26 at LAKE PLAY.',
        'Rs.640.00 will be deducted from A/c XX864 on 18-11-26.',
        'Rs.640.00 shall be debited from A/c XX864 on 18-11-26.',
        'Rs.640.00 will be auto debited from A/c XX864 on 18-11-26.',
      ]) {
        expect(icici(body), isNull, reason: body);
        expect(
          parsePasted(body: body, now: nov),
          isNull,
          reason: body,
        );
      }
    });

    test('is told to the Agenda, only in the one wording seen', () {
      const notice =
          'Payment of INR 1,640.50 towards Merchant Lake Play to be debited from ICICI Bank Credit Card 7781, '
          'as per Standing Instruction AbCdEf1234, is due by 18/11/2026. To cancel this debit, visit the bank.';
      UpcomingDebit? read(String body, {String from = 'AX-ICICIT-S'}) => parseUpcomingDebit(address: from, body: body);

      final debit = read(notice)!;
      expect((debit.amountPaise, debit.payee, debit.due), (164050, 'Lake Play', DateTime(2026, 11, 18)));
      expect((debit.cardLast4, debit.reference), ('7781', 'AbCdEf1234'));
      expect(read(notice.replaceAll('Card 7781', 'Card XX7781'))?.cardLast4, '7781');
      final unnamed = read(notice.replaceAll('Card 7781', 'Card'))!;
      expect((unnamed.amountPaise, unnamed.cardLast4), (164050, null));
      expect(read(notice.replaceAll(' towards', '\ntowards'))?.amountPaise, 164050);

      for (final body in [
        notice.replaceAll(', is due by 18/11/2026', ''),
        notice.replaceAll('18/11/2026', 'the due date'),
        notice.replaceAll('1,640.50', '0'),
        notice.replaceAll('to be debited', 'debited'),
        'Rs.640.00 is to be auto-debited from A/c XX864 on 18-11-26 for LakeGold.',
        'Rs.640.00 debited from A/c XX864 on 14-11-26 to Lake Play.',
      ]) {
        expect(read(body), isNull, reason: body);
      }
      expect(read(notice, from: '+919876500000'), isNull, reason: 'a person is not a bank');
      expect(read(notice, from: 'AX-ICICIT-P'), isNull, reason: 'an advert');
    });

    test('a real payment that only mentions one is still read', () {
      for (final body in [
        'Rs.640.00 debited from A/c XX864 on 14-11-26. If you did not authorise it to be debited, call us.',
        'INR 640.00 spent using ICICI Bank Card XX7781 on 14-Nov-26 on LAKE PLAY. A fee of Rs 5 will be charged.',
        'Rs.640.00 paid from A/c XX864 to LAKE PLAY. The next payment is to be deducted later.',
        'The payment of Rs.640.00 to be debited on 14-11-26 has been debited from A/c XX864.',
        'Rs.640.00 to be charged at LAKE PLAY was successfully charged to your Credit Card XX7781.',
      ]) {
        final s = icici(body);
        expect((s?.kind, s?.amountPaise), (SmsKind.spend, 64000), reason: body);
      }
    });
  });

  // Owner, 12 Dec 2026: the pension's monthly message is a payment, kept as
  // an investment. Scrambled: the digits and the link are made up.
  test('an APY contribution is an auto-debit of the month', () {
    final at = DateTime(2026, 12, 3, 10, 4);
    final s = parseSms(
      address: 'VM-PENSON-S',
      body:
          'APY(PRANXX0001) Contribution of Rs.210.00 for Dec-2026 credited to your PRAN. '
          'More details at https://example.com/x -Protean',
      receivedAt: at,
    )!;
    expect((s.kind, s.amountPaise, s.method, s.channel), (SmsKind.spend, 21000, SmsMethod.upi, 'auto_debit'));
    expect((s.payee, s.digits, s.occurredAt), (apyPayee, null, at));
  });

  // Owner, 26 Dec 2026: a SIP and a PLI premium are payments too. Made up,
  // worded as funds and the post office word them.
  test('a SIP is a payment, with the stamp duty the fund leaves out', () {
    ParsedSms sip(String amount, [String fund = 'Lake Fund - (G) - Direct Plan']) => parseSms(
      address: 'VM-LAKEMF-S',
      body:
          'Dear Investor, Payment of Rs. $amount towards your SIP installment in scheme $fund has been received '
          'and 8.421 units are allotted in Folio 1000001 at NAV of Rs.207.80. Lake Mutual Fund',
      receivedAt: nov,
    )!;
    final s = sip('1749.91');
    expect((s.kind, s.amountPaise, s.method, s.channel), (SmsKind.spend, 175000, SmsMethod.upi, 'auto_debit'));
    expect((s.payee, s.digits, s.occurredAt, s.toldByReceiver), ('Lake Fund', null, nov, true));
    expect(sip('499.98').amountPaise, 50000);
    expect(sip('4,999.75').amountPaise, 500000);
    expect(sip('1750.00').amountPaise, 175000);
    // Not a stamp duty: kept as it is.
    expect(sip('1749.50').amountPaise, 174950);
    expect(sip('1750.00', 'Lake Flexi Cap').payee, 'Lake Flexi Cap');
  });

  test('a PLI premium is a payment on the day it was received', () {
    final s = parseSms(
      address: 'VM-INPOST-S',
      body:
          'Dear Customer, Premium Rs.640.00 for PLI Policy No TN-0001 for 12/2026 received by Hill HO on 05/12/2026 '
          'under receipt No 0001 - India Post',
      receivedAt: DateTime(2026, 12, 6, 9),
    )!;
    expect((s.kind, s.amountPaise, s.channel, s.payee), (SmsKind.spend, 64000, 'auto_debit', pliPayee));
    expect((s.occurredAt.month, s.occurredAt.day, s.digits), (12, 5, null));
  });

  test('a SIP that is registered or still to be paid is not read', () {
    for (final body in [
      'Dear Investor, Your SIP of Rs 1750 in Lake Fund is registered. The mandate has been registered.',
      'Your SIP installment of Rs 1750 in Lake Fund is due on 11/12/2026.',
    ]) {
      expect(parseSms(address: 'VM-LAKEMF-S', body: body, receivedAt: nov), isNull);
    }
  });

  test('a shop called APY is still spending', () {
    final s = parseSms(
      address: 'AD-FEDBNK-S',
      body: 'Rs 99.00 debited from A/c XX2210 on 05-11-2026 to APY STORES.',
      receivedAt: nov,
    )!;
    expect((s.kind, s.payee), (SmsKind.spend, 'APY STORES'));
  });

  group('a bank transfer that ICICI calls InfoBIL', () {
    ParsedSms? icici(String info, {String account = 'Acc XX864'}) => parseSms(
      address: 'AD-ICICIT-S',
      body:
          'ICICI Bank $account debited Rs. 7,350.00 on 14-Nov-26 $info.Avl Bal Rs. 8,615.40.'
          'To dispute call 18000000000 or SMS BLOCK 864 to 9000000000',
      receivedAt: nov,
    );

    test('is money out of the account, and never a card bill', () {
      for (final info in ['InfoBIL*NEFT*IN12', 'InfoBIL*IMPS*IN12', 'INFOBIL*RTGS*IN12', 'InfoBIL*INFT*IN12']) {
        final sms = icici(info)!;
        expect((sms.kind, sms.method, sms.amountPaise), (SmsKind.spend, SmsMethod.upi, 735000), reason: info);
        expect((sms.digits, sms.payee), ('864', null), reason: info);
      }
    });

    test('any other InfoBIL is still a card bill', () {
      for (final info in ['InfoBIL*000012345678', 'InfoBIL*KIWI*NEFTY', 'InfoBIL']) {
        expect(icici(info)!.kind, SmsKind.cardPayment, reason: info);
      }
    });

    test('Acc is read like Acct, with three digits or four', () {
      for (final account in ['Acc XX864', 'Acct XX864', 'A/c XX864']) {
        expect(icici('InfoBIL*NEFT*IN12', account: account)!.digits, '864', reason: account);
      }
      expect(icici('InfoBIL*NEFT*IN12', account: 'Acc XX4864')!.digits, '4864');
    });
  });

  group('a pasted message', () {
    test('is read like an SMS, with no sender', () {
      for (final f in fixtures) {
        final sms = parseSms(address: f.address, body: f.body, receivedAt: f.received)!;
        final pasted = parsePasted(body: f.body, now: f.received)!;
        expect(pasted.senderCode, isNull, reason: f.name);
        expect(
          (pasted.kind, pasted.amountPaise, pasted.method, pasted.last4, pasted.payee, pasted.occurredAt),
          (sms.kind, sms.amountPaise, sms.method, sms.last4, sms.payee, sms.occurredAt),
          reason: f.name,
        );
      }
    });

    test('is skipped for the same reasons, except who sent it', () {
      for (final f in ignored.where((f) => f.name != 'phone' && f.name != 'promo')) {
        expect(
          parsePasted(body: f.body, now: f.received),
          isNull,
          reason: f.name,
        );
      }
      expect(parsePasted(body: '  ', now: nov), isNull);
      expect(parsePasted(body: 'See you at 5', now: nov), isNull);
    });
  });

  group('messages like this', () {
    bool alike(String a, String b, {String from = 'HDFCBK', String other = 'HDFCBK'}) =>
        smsPatternIdentity(from, a) == smsPatternIdentity(other, b);

    test('numbers, amounts, dates, times and masked digits may differ', () {
      expect(
        alike(
          'Rs.120 paid in reward points credited to card XX2290 on 03-Nov-26 10:15 am',
          'Rs.1,950.50 paid in reward points credited to card XX8124 on 28-Dec-26 9:05 pm',
        ),
        isTrue,
      );
      expect(alike('INR120 added on 13Nov26. Ref 612345678901', 'INR9,000 added on 1Dec26. Ref 1'), isTrue);
      expect(alike('Spent on 2026-11-04:20:15:30', 'Spent on 2026-12-31:01:02:03'), isTrue);
    });

    test('the words and the sender must be the same', () {
      expect(alike('Rs 10 paid to SWIGGY', 'Rs 10 paid to ZOMATO'), isFalse);
      expect(alike('Rs 10 paid', 'Rs 10 paid', other: 'ICICIT'), isFalse);
      expect(alike('Rs 10  Paid', 'rs 20 paid'), isTrue);
    });

    test('who was paid never varies, even when it is made of numbers', () {
      expect(alike('Rs 10 sent to paytmqr28100@paytm', 'Rs 10 sent to paytmqr99999@paytm'), isFalse);
      expect(alike('Rs 10 sent to 9876500000@ybl', 'Rs 10 sent to 9876511111@ybl'), isFalse);
      expect(alike('Rs 10 sent to 9876500000 on 1-11-26', 'Rs 10 sent to 9876511111 on 2-11-26'), isFalse);
      expect(alike('Rs 10 spent at Q1234567', 'Rs 10 spent at Q7654321'), isFalse);
      expect(alike('INR 10 spent @UPI_7 ELEVEN', 'INR 10 spent @UPI_9 ELEVEN'), isFalse);
    });

    test('a shop name that starts like a month is not a date', () {
      expect(alike('Rs 10 spent at 5 MARKET', 'Rs 10 spent at 5 MARINA'), isFalse);
    });

    test('the parts put together are the message', () {
      for (final f in fixtures) {
        expect(smsPattern(f.body).map((p) => p.text).join(), f.body.replaceAll(RegExp(r'\s+'), ' ').trim());
      }
    });

    test('no two different fixtures are alike', () {
      final seen = {for (final f in fixtures) smsPatternIdentity(senderCode(f.address)!, f.body)};
      expect(seen, hasLength(fixtures.length));
    });
  });
}
