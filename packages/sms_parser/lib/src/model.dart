/// What a bank SMS says happened.
enum SmsKind {
  /// Money spent: a card purchase, a UPI payment, a debit card swipe, an
  /// auto-debit. The only kind that can become an expense.
  spend,

  /// Money received, such as salary or a refund. Loopd records spending
  /// only, so this is shown to dismiss (owner, 23 Nov 2026).
  moneyIn,

  /// Cash taken out at an ATM. Not spending.
  atm,

  /// A credit card bill paid, from either side: the bank's debit or the
  /// card's "payment received". Not spending.
  cardPayment,
}

/// How a payment was made, as far as the message says (proposal section 5,
/// step 5).
enum SmsMethod {
  /// A credit card, even when it was paid through a UPI QR code.
  card,

  /// From a bank account: UPI, a debit card, net banking or an auto-debit
  /// (owner, 17 Nov 2026: these all count as UPI).
  upi,

  /// The message does not say.
  unknown,
}

/// The [ParsedSms.channel] of a card bill told by the app that paid it, such
/// as Kiwi. It is about the card, like the card's own "payment received".
const billAppChannel = 'bill_app';

/// The [ParsedSms.payee] of an Atal Pension Yojana contribution, told by the
/// pension's record keeper and not by the bank (owner, 12 Dec 2026: kept as an
/// investment, paid by auto-debit).
const apyPayee = 'APY contribution';

/// The [ParsedSms.payee] of a Postal Life Insurance premium.
const pliPayee = 'Postal Life Insurance';

/// A debit the bank says is still to come. It is information, never a payment.
class UpcomingDebit {
  const UpcomingDebit({
    required this.amountPaise,
    required this.payee,
    required this.due,
    this.cardLast4,
    this.reference,
  });

  final int amountPaise;

  /// The shop, as the message writes it.
  final String payee;

  /// The day it is due by, at local midnight.
  final DateTime due;

  /// The last four digits of the credit card it will be taken from.
  final String? cardLast4;

  /// The bank's reference for the standing instruction, the same each time.
  final String? reference;
}

/// The details read from one transaction SMS. Amounts are in paise.
class ParsedSms {
  const ParsedSms({
    required this.senderCode,
    required this.kind,
    required this.amountPaise,
    required this.method,
    required this.occurredAt,
    required this.dateFromMessage,
    this.channel,
    this.cardBank,
    this.last4,
    this.shortDigits,
    this.digitsText,
    this.payee,
    this.toPerson = false,
    this.toldByReceiver = false,
    this.reference,
  });

  /// The six-letter sender code, such as `YESBNK`; null for a pasted message.
  final String? senderCode;
  final SmsKind kind;
  final int amountPaise;
  final SmsMethod method;

  /// `upi_qr` for a credit card paid by scanning a UPI code; `debit_card`,
  /// `auto_debit` or `net_banking` for a bank account paid that way (all
  /// counted as UPI); [billAppChannel] for a card bill told by the app that
  /// paid it; otherwise null.
  final String? channel;

  /// The card's bank as the text names it, such as "YES Bank". Only for
  /// [billAppChannel], because the app may send it and not the bank.
  final String? cardBank;

  /// The last four digits of the account or card, when the message has them.
  final String? last4;

  /// The last two or three, when the message shows only those, such as
  /// `XX864` from ICICI Bank. The missing ones are never filled in.
  final String? shortDigits;

  /// The part of the message the digits were read from, such as
  /// `Account XX864`.
  final String? digitsText;

  /// As many of the last four digits as the message shows: two to four.
  String? get digits => last4 ?? shortDigits;

  /// The shop or person, as the message writes it.
  final String? payee;

  /// True when the money went to a person, which may be a loan
  /// (proposal section 5, edge cases).
  final bool toPerson;

  /// Told by who was paid, such as a fund or a pension, not by the bank it
  /// was paid from: no account is named, and the bank may tell it too.
  final bool toldByReceiver;

  /// When it happened: the time written in the message, or when the message
  /// arrived if it has none.
  final DateTime occurredAt;

  /// Whether [occurredAt] was read from the message.
  final bool dateFromMessage;

  /// The bank's reference number, used to spot the same payment twice.
  final String? reference;

  @override
  String toString() =>
      'ParsedSms($senderCode ${kind.name} $amountPaise ${method.name}'
      '${channel == null ? '' : ' $channel'} digits=$digits payee=$payee person=$toPerson)';
}
