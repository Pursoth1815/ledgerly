/// Made-up messages in the styles of the owner's banks (CLAUDE.md: no real
/// SMS in the repository). Every digit, name and reference is invented. Real
/// messages, scrambled, are added here once exported from the owner's phone.
library;

class Fixture {
  const Fixture(this.name, this.address, this.body, this.received);

  final String name;
  final String address;
  final String body;
  final DateTime received;
}

final nov = DateTime(2026, 11, 15, 11);

final fixtures = <Fixture>[
  // YES BANK credit card paid by UPI QR (format seen on 15 Nov 2026).
  Fixture(
    'yes_card_upi_qr',
    'AX-YESBNK-S',
    'INR 705.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 14-11-2026 10:39:21 am. '
        'Avl Lmt INR 1,23,456.00. SMS BLKCC 4417 to 9876500000 if not you',
    nov,
  ),
  Fixture(
    'federal_upi',
    'VM-FEDBNK-S',
    'Rs 62.00 debited from your A/c XX2210 to VPA malabarcorn@okaxis on 13-11-2026 10:29. '
        'UPI Ref No 456712398765. Not you? Call 18004251199 - Federal Bank',
    nov,
  ),
  Fixture(
    'federal_person',
    'AD-FEDBNK-S',
    'Rs 2,000.00 sent to Arun Kumar via UPI from A/c XX2210 on 14-11-2026. Ref 556677889900 - Federal Bank',
    nov,
  ),
  Fixture(
    'hdfc_upi_sent',
    'AD-HDFCBK-S',
    'Sent Rs.1250.00 From HDFC Bank A/C *8124 To SWIGGY On 11/11/26 Ref 612345678901 '
        'Not You? Call 18001234567/SMS BLOCK UPI to 7300000000',
    nov,
  ),
  Fixture(
    'hdfc_card',
    'VM-HDFCBK-S',
    'Spent Rs.420 On HDFC Bank Card 2290 At SWIGGY On 2026-11-04:20:15:30 Bal Rs.12345 Not You? Call 18001234567',
    nov,
  ),
  Fixture(
    'hdfc_atm',
    'AD-HDFCBK-S',
    'Rs.2000 withdrawn at ATM S1AN0000 from A/c XX8124 on 12-Nov-26 18:05. Avl bal Rs 9,876.00',
    nov,
  ),
  Fixture(
    'icici_card',
    'AX-ICICIT-S',
    'INR 1,299.00 spent using ICICI Bank Card XX7781 on 07-Nov-26 on AMAZON. Avl Limit: INR 45,000.00. '
        'If not you, call 18001080000.',
    nov,
  ),
  Fixture(
    'icici_salary',
    'VM-ICICIT-S',
    'Dear Customer, Acct XX5520 is credited with Rs 52,000.00 on 01-Nov-26 from ACME TECH. UPI:000000000000',
    nov,
  ),
  Fixture(
    'rbl_card',
    'AD-RBLBNK-S',
    'Your RBL Bank credit card ending 5512 has been used for INR 649.00 at NETFLIX on 05-11-2026 08:10 PM.',
    nov,
  ),
  Fixture(
    'indian_autodebit',
    'VM-INDBNK-S',
    'Your A/c XX6630 is debited by Rs.2000.00 on 05NOV26 towards NACH MUTUAL FUND SIP. -Indian Bank',
    nov,
  ),
  Fixture(
    'card_bill_from_bank',
    'AD-FEDBNK-S',
    'Rs 8,450.00 debited from your A/c XX2210 via UPI to Kiwi Credit on 10-11-2026. Ref 778899001122',
    nov,
  ),
  Fixture(
    'card_bill_received',
    'AX-YESBNK-S',
    'Payment of INR 8,450.00 has been received on your YES BANK Credit Card X4417 on 10-11-2026. Thank you.',
    nov,
  ),
  // The app that paid the bill says so too; its sender ID is made up.
  Fixture(
    'card_bill_from_app',
    'AX-KIWIAP-S',
    'Your YES Bank Credit Card XXXX-4417 bill of Rs. 8450.0 has been successfully paid via Kiwi.',
    nov,
  ),
  Fixture(
    'debit_card_swipe',
    'AD-HDFCBK-S',
    'Rs.318.00 spent on HDFC Bank Debit Card XX8124 at STATIONERY HUB on 10-11-26.',
    nov,
  ),
  // Money back on a card: it names the old payment first (30 Nov 2026 bug).
  Fixture(
    'yes_dispute_credited',
    'AX-YESBNK-S',
    'Dear Cardmember, Dispute raised against your YES BANK Credit Card ending 4417 for transaction of INR 512.40 '
        'at UPI_STATE TRANSPORT IND merchant has been resolved in your favour. We have credited the disputed '
        'amount to your card account on 12-11-2026. Call 18000000000 for assistance.',
    nov,
  ),
  Fixture('unknown_method', 'AX-ICICIT-S', 'Rs 899.00 paid to PAYU MERCHANT on 12-11-26. Ref 112233445566', nov),
];

/// Messages that must never become a card.
final ignored = <Fixture>[
  Fixture('otp', 'AD-HDFCBK-S', '123456 is your OTP for a txn of Rs 499.00 at FLIPKART. Do not share it.', nov),
  Fixture('declined', 'AX-YESBNK-S', 'Txn of INR 1,200.00 on YES BANK Card X4417 at SHOP was declined.', nov),
  Fixture('promo', 'AD-HDFCBK-P', 'Get Rs 500 cashback when you spend Rs 5000 this week!', nov),
  Fixture('phone', '+919876500000', 'Sent you Rs 500 for lunch', nov),
  Fixture('due', 'AX-YESBNK-S', 'Your YES BANK Credit Card bill of INR 8,450.00 is due on 20-11-2026.', nov),
  Fixture('request', 'VM-FEDBNK-S', 'Arun has requested money Rs 300 from you on UPI.', nov),
  Fixture('balance', 'AD-HDFCBK-S', 'Your A/c XX8124 balance is Rs 9,876.00 as on 12-11-26.', nov),
];
