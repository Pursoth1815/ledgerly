import 'dates.dart';
import 'email.dart';
import 'model.dart';
import 'sender.dart';

/// Reads one SMS (proposal section 5, steps 2 to 5). Returns null for
/// anything that is not a finished money movement: messages from phone
/// numbers, promotions, OTPs, failed or declined payments, reminders, bills
/// due, requests and balance alerts.
///
/// The rules are general, written for the way Indian banks word their
/// messages. They were written from made-up examples; they are checked
/// against the owner's own messages, with digits scrambled, before they are
/// trusted (Not Yet Verified).
ParsedSms? parseSms({required String address, required String body, required DateTime receivedAt}) {
  final code = senderCode(address);
  if (code == null || isPromotional(address)) return null;
  return _parse(code, body, receivedAt);
}

/// Reads a message the owner pasted or shared, by the same rules. Its sender
/// is not known, so who sent it is not checked. [now] is when it was pasted.
ParsedSms? parsePasted({required String body, required DateTime now}) => _parse(null, body, now);

/// Reads a bank alert email (Phase 6) by the same rules: only the part about
/// the payment ([emailCore]), as the rest is advice. Its sender is not
/// known here. [now] is when it arrived, or was pasted.
ParsedSms? parseEmail({required String body, required DateTime now}) => _parse(null, emailCore(body), now);

ParsedSms? _parse(String? code, String body, DateTime receivedAt) {
  final text = body.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (_toldByReceiver(code, text, receivedAt) case final told?) return told;
  final toCard = _refundToCard.hasMatch(text);
  // A card's refund also tells what is due on its bill.
  if (text.isEmpty || (!toCard && _ignore.hasMatch(text))) return null;

  final kind = toCard ? SmsKind.moneyIn : _kind(text);
  if (kind == null) return null;
  final amount = _amount(text);
  if (amount == null || amount <= 0) return null;

  final at = readMessageTime(text, receivedAt);
  final payee = _payee(text, kind);
  final fromBillApp = kind == SmsKind.cardPayment && _isBillAppMessage(text);
  var method = _method(text);
  if (fromBillApp) {
    method = SmsMethod.card;
  } else if (kind == SmsKind.cardPayment && _debitFirst(text)) {
    // A bill is paid from a bank account, even when the bank's message names
    // the credit card it paid.
    method = SmsMethod.upi;
  }
  String? channel;
  if (fromBillApp) {
    channel = billAppChannel;
  } else if (method == SmsMethod.card && _upiMarker.hasMatch(text)) {
    channel = 'upi_qr';
  }
  if (method == SmsMethod.upi) {
    if (_debitCard.hasMatch(text)) {
      channel = 'debit_card';
    } else if (_autoDebit.hasMatch(text)) {
      channel = 'auto_debit';
    } else if (_netBanking.hasMatch(text)) {
      channel = 'net_banking';
    }
  }
  if (kind != SmsKind.spend && method == SmsMethod.unknown) method = SmsMethod.upi;
  final (digits, digitsText) = _digits(text, kind, method);
  return ParsedSms(
    senderCode: code,
    kind: kind,
    amountPaise: amount,
    method: method,
    channel: channel,
    cardBank: fromBillApp ? _cardBank.firstMatch(text)?.group(1) : null,
    last4: digits?.length == 4 ? digits : null,
    shortDigits: digits != null && digits.length < 4 ? digits : null,
    digitsText: digitsText,
    payee: payee,
    toPerson: kind == SmsKind.spend && _toPerson(text, payee),
    occurredAt: at ?? receivedAt,
    dateFromMessage: at != null,
    reference: _reference(text),
  );
}

// --- Still to come ----------------------------------------------------------

/// Reads a debit that has not happened yet (Phase 12, part 1, PR C). Only the
/// one wording the owner's banks have sent is read, ICICI's for a card:
///
/// "Payment of INR 640.00 towards Merchant Lake Play to be debited from ICICI
/// Bank Credit Card 7781, as per Standing Instruction AbCdEf1234, is due by
/// 18/11/2026."
UpcomingDebit? parseUpcomingDebit({required String address, required String body}) {
  if (senderCode(address) == null || isPromotional(address)) return null;
  final m = _upcoming.firstMatch(body.replaceAll(RegExp(r'\s+'), ' '));
  if (m == null) return null;
  final amount = _amount('Rs ${m[1]}');
  final due = readDay(m[5]!);
  if (amount == null || amount <= 0 || due == null) return null;
  return UpcomingDebit(amountPaise: amount, payee: m[2]!.trim(), due: due, cardLast4: m[3], reference: m[4]);
}

final _upcoming = RegExp(
  r'\bpayment of '
  '$_rupees'
  r' towards (?:merchant )?(.{2,60}?),? to be debited from ICICI Bank Credit Card\b(?:[\sx*-]{1,16}(\d{4})\b)?.{0,20}?,? as per'
  r' standing instruction (\w+),? is due by (\d{1,2}[/-]\d{1,2}[/-]\d{2,4})',
  caseSensitive: false,
);

// --- Told by who was paid ---------------------------------------------------

/// An auto-debit told by who received it, not by the bank: a pension (APY)
/// contribution, a SIP or a Postal Life Insurance premium (owner, 12 and 26
/// Dec 2026). Each says "credited" or "received", but it is the owner's
/// payment. None names the owner's bank account.
///
/// - "APY(PRANXX1234) Contribution of Rs.210.00 for Dec-2026 credited to your
///   PRAN"
/// - "Payment of Rs. 1749.91 towards your SIP installment in scheme Lake Fund
///   - (G) has been received and 8.4 units are allotted"
/// - "Premium Rs.640.00 for PLI Policy No 1 for 12/2026 received by HO on
///   05/12/2026"
ParsedSms? _toldByReceiver(String? code, String text, DateTime receivedAt) {
  final (m, payee) = switch ((_apy.firstMatch(text), _sip.firstMatch(text), _pli.firstMatch(text))) {
    (final apy?, _, _) => (apy, apyPayee),
    (_, final sip?, _) => (sip, sip[2]!.split(RegExp(r'\s+-|\s*\(')).first.trim()),
    (_, _, final pli?) => (pli, pliPayee),
    _ => (null, ''),
  };
  if (m == null) return null;
  var amount = _amount('Rs ${m[1]}');
  if (amount == null || amount <= 0) return null;
  if (m.pattern == _sip) amount = _beforeStampDuty(amount);
  final at = m.pattern == _pli ? readMessageTime(text, receivedAt) : null;
  return ParsedSms(
    senderCode: code,
    kind: SmsKind.spend,
    amountPaise: amount,
    method: SmsMethod.upi,
    channel: 'auto_debit',
    payee: payee.isEmpty ? 'SIP' : payee,
    toldByReceiver: true,
    occurredAt: at ?? receivedAt,
    dateFromMessage: at != null,
  );
}

/// A fund tells a SIP without its stamp duty of 0.005%, while the bank takes
/// the whole rupees: Rs 1,749.91 for a SIP of Rs 1,750.
int _beforeStampDuty(int paise) {
  final whole = (paise / 100).ceil() * 100;
  return (whole * 0.99995 - paise).abs() <= 1 ? whole : paise;
}

const _rupees = r'(?:Rs\.?|INR|₹)\s*([\d,]+(?:\.\d{1,2})?)';
final _apy = RegExp(
  r'\bAPY\s*\(\s*PRAN[\w*]*\s*\)\s*Contribution of ' + _rupees + r' for [a-z]{3}[- ]?\d{2,4} credited to your PRAN\b',
  caseSensitive: false,
);
final _sip = RegExp(
  r'\bpayment of ' + _rupees + r' towards your SIP instal?lment in (?:scheme )?(.{2,90}?) has been received\b',
  caseSensitive: false,
);
final _pli = RegExp(r'\bpremium (?:of )?' + _rupees + r' for PLI policy\b.{0,60}?\breceived\b', caseSensitive: false);

// --- What is never read ---------------------------------------------------

final _ignore = RegExp(
  [
    r'\botp\b',
    r'one[- ]time password',
    r'verification code',
    r'\bdeclined\b',
    r'\bfailed\b',
    r'\bunsuccessful\b',
    r'could not be (processed|completed)',
    r'will be (auto[- ]?)?debited',
    r'is due\b',
    r'\bdue (date|on|by)\b',
    r'minimum (amount )?due',
    r'total (amount )?due',
    r'has requested',
    r'collect request',
    r'requested money',
    r'\bpre-?approved\b',
    r'\boffer\b',
    r'mandate .*(registered|created|set up)',
    // A bank's own debit for Atal Pension Yojana is not read: the pension's
    // message tells the same contribution, and is read instead (owner,
    // 12 Dec 2026; it was left out completely on 30 Nov 2026). A shop called
    // APY is read.
    r'\bapy\b.{0,40}\b(contribution|pran|pension)',
    r'\b(contribution|pension)\b.{0,20}\bapy\b',
    r'\batal pension\b',
  ].join('|'),
  caseSensitive: false,
);

// --- The kind of movement -------------------------------------------------

final _debitVerb = RegExp(
  r'\b(debited|spent|paid|sent|withdrawn|withdrawal|deducted|purchase[d]?|charged|used (for|at)|txn of|transaction of'
  // ICICI: a standing instruction that was paid.
  r'|(?<!\bnot )successfully processed (?:(?:a|the|your) )?payment of'
  // ICICI's emails: "You have made an online NEFT payment of Rs. 1,900.00".
  r'|have made an? (?:online )?(?:(?:neft|imps|rtgs|upi) )?payment of)\b',
  caseSensitive: false,
);
final _creditVerb = RegExp(r'\b(credited|received|deposited|refunded|reversed)\b', caseSensitive: false);
final _cardPaymentIn = RegExp(
  r'(payment|amount) (of (rs\.?|inr|₹)\s*[\d,]+(\.\d+)? )?(has been |is |was )?(received|credited)'
  r'|received (a |your )?payment|thank you for (the |your )?payment',
  caseSensitive: false,
);
final _cardPaymentOut = RegExp(
  r'credit card (bill|payment|dues)|\bcc (bill|payment)\b|towards (your )?(\w+ )?credit card'
  r'|\bto [a-z0-9 ]{1,30}? credit\b(?! (card|limit))|billdesk|\bcred\b'
  // ICICI writes InfoBIL for a bank transfer too: "InfoBIL*NEFT*IN12".
  r'|\binfobil\b(?![\s*:/-]*(?:neft|imps|rtgs|inft)\b)',
  caseSensitive: false,
);

/// "Your YES Bank Credit Card XXXX-4417 bill of Rs. 8450.0 has been
/// successfully paid via Kiwi", whichever the bank or the app.
final _billPaid = RegExp(
  r'credit card\b.{0,40}?\bbill of (?:rs\.?|inr|₹)\s*[\d,]+(?:\.\d+)? (?:has been|was|is) (?:successfully )?paid\b',
  caseSensitive: false,
);
final _cardBank = RegExp(r'\byour ([a-z][a-z ]{1,30}?) credit card\b', caseSensitive: false);
final _cardPurchase = RegExp(r'\b(spent|used (for|at)|purchase[d]?)\b', caseSensitive: false);

/// Money back that has already happened. Such a message often names the old
/// payment first. Only a finished refund counts: many payments mention
/// disputes, or a refund that may come later.
final _moneyBack = RegExp(
  r'\bwe have (credited|refunded|reversed)\b|\b(has|have) been (refunded|reversed)\b|\bwas (refunded|reversed)\b',
  caseSensitive: false,
);

/// YES BANK, for a UPI payment on the card that came back (owner, 29 Dec
/// 2026): "An amount of INR 512.40 received on your YES BANK Credit Card
/// ending 4417 from UPI RF 633400000002 on 12-11-26. Current Total Amount Due
/// is INR 8450.00 and Min Amount Due INR 250 due on 07-12-26." RF is the
/// refund; a bill payment says "Payment of INR".
final _refundToCard = RegExp(
  r'\bamount of '
  '$_rupees'
  r' (?:has been |is |was )?(?:received|credited) (?:on|to|in) your .{0,40}?\bcredit card\b.{0,30}?\bfrom upi[ -]?(?:rf|refund)\b',
  caseSensitive: false,
);
final _atm = RegExp(r'\batm\b|cash withdrawal|\bwithdrawn\b', caseSensitive: false);
final _cardWords = RegExp(r'credit card|\bcard\b', caseSensitive: false);

/// Whether money left the account: the first verb decides, because a debit
/// often adds who was credited.
bool _debitFirst(String text) {
  final debit = _debitVerb.firstMatch(text);
  final credit = _creditVerb.firstMatch(text);
  return debit != null && (credit == null || debit.start < credit.start);
}

// Right before a verb: it has not happened yet, "to be debited".
final _notYet = RegExp(r'\b(?:to|will|shall) be (?:auto[- ]?)?$', caseSensitive: false);
final _taken = RegExp(
  r'\b(?:has been|have been|was|is) (?:successfully )?(?:auto[- ]?)?(?:debited|deducted|charged)\b',
  caseSensitive: false,
);

/// Whether the money is still to be taken. The first verb decides, because a
/// real payment can mention a later one, such as a fee that will be charged.
/// A message that says the money was taken is never skipped here.
bool _isUpcoming(String text) {
  final debit = _debitVerb.firstMatch(text);
  return debit != null && _notYet.hasMatch(text.substring(0, debit.start)) && !_taken.hasMatch(text);
}

/// Whether the app that paid a card bill is telling, and not the bank it was
/// paid from: a bank names its account.
bool _isBillAppMessage(String text) => _billPaid.hasMatch(text) && !_bankAccount.hasMatch(text);

SmsKind? _kind(String text) {
  final debit = _debitVerb.firstMatch(text);
  final credit = _creditVerb.firstMatch(text);
  if (debit == null && credit == null) return null;
  if (_moneyBack.hasMatch(text)) return SmsKind.moneyIn;
  if (_billPaid.hasMatch(text)) return SmsKind.cardPayment;
  if (!_debitFirst(text)) {
    // A card's "payment received" is the second half of a bill payment.
    if (_cardPaymentIn.hasMatch(text) && _cardWords.hasMatch(text)) return SmsKind.cardPayment;
    return SmsKind.moneyIn;
  }
  if (_isUpcoming(text)) return null;
  if (_atm.hasMatch(text)) return SmsKind.atm;
  // Paying the card bill from a bank account; a purchase on the card is not.
  if (_cardPaymentOut.hasMatch(text) && !_cardPurchase.hasMatch(text)) return SmsKind.cardPayment;
  return SmsKind.spend;
}

// --- The amount -----------------------------------------------------------

final _money = RegExp(r'(?:rs\.?|inr|₹)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)', caseSensitive: false);

/// The first amount in the message, in paise. Banks put the payment first
/// and any balance or limit after it.
int? _amount(String text) {
  final m = _money.firstMatch(text);
  if (m == null) return null;
  final number = m[1]!.replaceAll(',', '');
  final parts = number.split('.');
  final rupees = int.tryParse(parts[0]);
  if (rupees == null) return null;
  final paise = parts.length > 1 ? int.parse(parts[1].padRight(2, '0')) : 0;
  return rupees * 100 + paise;
}

// --- How it was paid ------------------------------------------------------

final _creditCard = RegExp(
  r'credit card|\bcard\b(?! (bill|payment))\s*(no\.?\s*)?(ending|x|xx|\*|[0-9])|spent on .*card|\bcard [x*]+\d{4}',
  caseSensitive: false,
);
final _debitCard = RegExp(r'debit card|\bdc\b', caseSensitive: false);
final _autoDebit = RegExp(r'\bnach\b|\bach\b|\becs\b|auto-?debit|autopay|\bmandate\b|\bsi\b', caseSensitive: false);
final _netBanking = RegExp(r'net ?banking|\bnetbanking\b', caseSensitive: false);
final _upiMarker = RegExp(r'\bupi\b|@upi|upi_|\bvpa\b', caseSensitive: false);
final _bankAccount = RegExp(
  r'\ba/c\b|\bacct?\b|\baccount\b|\bimps\b|\bneft\b|\brtgs\b|\bnach\b|\bach\b|\becs\b|auto-?debit|autopay|net ?banking',
  caseSensitive: false,
);

SmsMethod _method(String text) {
  // A card is checked before UPI: a card paid by UPI QR is a Credit Card
  // expense (review decision, 15 Nov 2026).
  if (_creditCard.hasMatch(text) && !_debitCard.hasMatch(text)) return SmsMethod.card;
  if (_upiMarker.hasMatch(text) || _bankAccount.hasMatch(text) || _debitCard.hasMatch(text)) return SmsMethod.upi;
  return SmsMethod.unknown;
}

// --- The account or card --------------------------------------------------

final _last4Patterns = [
  // ICICI's card email: "account 4000 XXXX XXXX 4417", the whole number with
  // its middle masked; the first four are not the last (owner, 13 Dec 2026).
  RegExp(r'(?:^|[\s(])\d{4}(?:[\s-]+[x*•]{4}){1,3}[\s-]+(\d{4})\b', caseSensitive: false),
  RegExp(
    r'\b(?:card|a/c|ac|acct?|account)(?:\s*(?:no\.?|number))?\s*(?:ending(?:\s*(?:with|in))?\s*)?[:\-]?\s*[x*#•.]{0,12}\s*(\d{4})\b',
    caseSensitive: false,
  ),
  RegExp(r'(?:^|[\s(])[x*•]{1,12}(\d{4})\b', caseSensitive: false),
  // RBL: "credit card (4417)".
  RegExp(r'\b(?:card|a/c|acct?|account)\s*\([x*•]{0,12}(\d{4})\)', caseSensitive: false),
  // ICICI: "Account 4xxx4417", with the first digits shown too.
  RegExp(r'(?:^|[\s(])\d{1,6}[x*•]{2,12}(\d{4})\b', caseSensitive: false),
  // "XXXX-4417", and "XXXX-XXXX-XXXX-4417".
  RegExp(r'(?:^|[\s(])(?:[x*•]{2,4}-){1,3}(\d{4})\b', caseSensitive: false),
  RegExp(r'\bending(?:\s*(?:with|in))?\s*(\d{4})\b', caseSensitive: false),
];

// Only two or three, as ICICI's "Account XX864" and RBL's "Card XX12" show.
// They must be masked: a short plain number could be anything.
const _shortMask =
    r'(?:\s*(?:no\.?|number))?\s*(?:ending(?:\s*(?:with|in))?\s*)?[:\-]?\s*\(?'
    r'(?:\d{1,6}[x*•#]{2,12}|[x*•#]{1,12})-?(\d{2,3})(?!\w|[.,]\d)';
final _shortAccount = RegExp(r'\b(?:a/c|ac|acct?|account)' + _shortMask, caseSensitive: false);
final _shortAccountOrCard = RegExp(r'\b(?:card|a/c|ac|acct?|account)' + _shortMask, caseSensitive: false);

// A card "ending with 86" (RBL's payment email): two or three digits, not
// masked, but said to be the card's last ones.
final _cardEnding = RegExp(r'\bcard\s+ending\s+(?:with|in)\s+(\d{2,3})(?!\w|[.,]\d)', caseSensitive: false);

// Right before an account: it is the other side's, "from HDFC Bank A/c".
final _fromOther = RegExp(r'\b(?:from|by)\s+(?:(?!(?:in|into|to|on|your)\b)[a-z]+\s+){0,3}$', caseSensitive: false);
final _toOther = RegExp(r'\bto\s+(?:(?!(?:from|via|using|on|your)\b)[a-z]+\s+){0,3}$', caseSensitive: false);

/// The digits the message shows, and the part that shows them. Two or three
/// count only when no four come before them: a message can name who was paid
/// after the owner's own account.
(String?, String?) _digits(String text, SmsKind kind, SmsMethod method) {
  RegExpMatch? four;
  for (final pattern in _last4Patterns) {
    four = pattern.firstMatch(text);
    if (four != null) break;
  }
  // A bank account's message can name a card too, such as the one it paid.
  final pattern = method == SmsMethod.upi ? _shortAccount : _shortAccountOrCard;
  final other = kind == SmsKind.moneyIn ? _fromOther : _toOther;
  final short =
      pattern.allMatches(text).where((m) => !other.hasMatch(text.substring(0, m.start))).firstOrNull ??
      (method == SmsMethod.card ? _cardEnding.firstMatch(text) : null);
  final found = short != null && (four == null || short.start < four.start) ? short : four;
  if (found == null) return (null, null);
  return (found[1], found[0]!.replaceFirst(RegExp(r'^[\s(]+'), ''));
}

// --- The shop or person ---------------------------------------------------

const _nameEnd =
    r'\s+(?:on|via|using|ref|refno|txn|upi|avl|avbl|bal|for|dated|from|at|is|has|not)\b|[.,;(]|\s+\d{1,2}[-/]|$';
const _stop = '(?=$_nameEnd)';
final _payeePatterns = [
  // YES BANK cards: "@UPI_STATE TRANSPORT CO 14-11-2026"
  RegExp(r'@UPI_([A-Za-z0-9][A-Za-z0-9_ &.\x27-]{1,40}?)(?=\s+\d{1,2}[-/]|\s+on\b|[.,;]|$)'),
  // A standing instruction: "to Merchant LAKEFLIX.COM, as per".
  RegExp(
    r"\bto merchant\s+([A-Za-z0-9][A-Za-z0-9 &.'_/*-]{1,40}?)(?=,|\s+(?:as per|on|for|via)\b|$)",
    caseSensitive: false,
  ),
  // An auto-debit: "towards mandate for LAKE GOLD on 14-11-26".
  RegExp(
    r'\btowards\s+(?:(?:your|the|upi|auto-?pay)\s+)*(?:e-?)?mandate\s+for\s+'
    r'(?!(?:rs|inr)\b|(?:rs|inr)\.?\s*\d|(?:your|the|a/c|ac|acct|account|upi|payment)\b)'
    r'([A-Za-z0-9][A-Za-z0-9 &.\x27_-]{1,40}?)'
    '$_stop',
    caseSensitive: false,
  ),
  // HDFC's emails: "towards VPA ****1234@ybl (ASHA K)": the name the bank
  // shows for that UPI id.
  RegExp(r'\btowards vpa \S+ \(([A-Za-z][A-Za-z0-9 &.\x27_-]{1,40}?)\)', caseSensitive: false),
  // "towards RSP*LAKE FOODS on 28 Nov", "payment of Rs. 1,900.00 towards
  // Asha K on Dec 01": who was paid. Never a card or account of the owner's.
  RegExp(
    r'\btowards\s+(?!(?:your|the|my|mandate|upi|auto-?pay|e-?mandate|vpa)\b)'
    r'((?:[a-z]{2,12}\*)?[A-Za-z0-9][A-Za-z0-9 &.\x27_/-]{1,40}?)'
    '$_stop',
    caseSensitive: false,
  ),
  // "At RSP*LAKE FOODS": a payment company's code can come first.
  RegExp(r'\b(?:at|@)\s+((?:[a-z]{2,12}\*)?[A-Za-z0-9][A-Za-z0-9 &.\x27_/-]{1,40}?)' + _stop, caseSensitive: false),
  RegExp(
    r'\b(?:to|trf to|transferred to|sent to)\s+(?:vpa\s+)?(?!your\b|a/c\b|ac\b|account\b)([A-Za-z0-9][A-Za-z0-9 &.\x27_@-]{1,40}?)' +
        _stop,
    caseSensitive: false,
  ),
  RegExp(r'\binfo[:\s-]+([A-Za-z0-9][^.;]{1,40}?)(?=[.;]|\s+avl|\s+bal|$)', caseSensitive: false),
  // ICICI cards: "on 07-Nov-26 on AMAZON."
  RegExp(r'\bon ([A-Z][A-Z0-9 &.\x27_-]{1,40}?)(?=[.,;]|\s+avl|\s+avbl|$)'),
];
final _vpa = RegExp(r'\b([a-z0-9._-]{2,})@([a-z]{2,})\b', caseSensitive: false);
final _notPayee = RegExp(r'^(atm|upi|your|a/?c|card|bank|rs|inr|the|vpa)$', caseSensitive: false);

String? _payee(String text, SmsKind kind) {
  // A refund names the shop of the old payment.
  if (kind == SmsKind.moneyIn && !_moneyBack.hasMatch(text)) return _sender(text);
  for (final pattern in _payeePatterns) {
    for (final m in pattern.allMatches(text)) {
      final name = _clean(m[1]!);
      if (name != null) return name;
    }
  }
  final vpa = _vpa.firstMatch(text);
  return vpa == null ? null : vpa[0];
}

// --- Who sent money in ----------------------------------------------------

// HDFC: "NEFT Cr-ABCD0EF0001-ASHA KUMAR-...": the sender's bank, then them.
final _neftSender = RegExp(
  r"\b(?:neft|imps|rtgs) cr-[a-z]{4}0[a-z0-9]{6}-([a-z][a-z0-9 &.']{1,40}?)-",
  caseSensitive: false,
);
// "Received by" names who got it, so that "by" is left out.
final _senderVpa = RegExp(
  r'\b(?:from|(?<!received )by)\s+(?:vpa\s+)?([a-z0-9._-]{2,}@[a-z]{2,})\b',
  caseSensitive: false,
);
final _senderName = RegExp(
  r"\b(?:from|(?<!received )by)\s+(?:(?:mr|mrs|ms|dr|shri|smt)\b\.?\s*)?([a-z][a-z0-9 &.'_-]{1,40}?)"
  r'(?=\s+(?:in|into|to|through|towards|credited)\b|'
  '$_nameEnd)',
  caseSensitive: false,
);
final _titleDot = RegExp(r'\b(mr|mrs|ms|dr|shri|smt)\.', caseSensitive: false);

// A full stop inside an amount or a UPI id does not end a sentence.
final _sentenceEnd = RegExp(r'[?;]|\.\s*(?=[A-Z])|\.\s+(?=[a-z])');

/// Words after "from" or "by" that are not who sent it: how it came, an
/// amount, the owner, or advice such as "by calling".
final _notSender = RegExp(
  r'^(you|your|us|the|a/?c|acct?|account|mobile|linked|rs|inr|upi|vpa|neft|imps|rtgs|nach|ach|ecs|atm|cash|cheque|chq'
  r'|transfer|trf|clearing|deposit|net ?banking|calling|clicking|visiting|sending|sms|hdfc|icici|sbi|yes)\b'
  r'|\bbank$',
  caseSensitive: false,
);

/// Who sent the money, only where the message names them: null shows as
/// "Unknown" (owner, 30 Nov 2026). A branch, a code or another word is never
/// a name, so "from" and "by" count only in the sentence that says it came.
String? _sender(String text) {
  final neft = _neftSender.firstMatch(text);
  if (neft != null) return _clean(neft[1]!);
  final sentences = text.replaceAllMapped(_titleDot, (m) => m[1]!).split(_sentenceEnd);
  final said = sentences.where(_creditVerb.hasMatch).firstOrNull;
  if (said == null) return null;
  final vpa = _senderVpa.firstMatch(said);
  if (vpa != null) return vpa[1];
  for (final m in _senderName.allMatches(said)) {
    final name = _clean(m[1]!);
    if (name == null || _notSender.hasMatch(name)) continue;
    // A reference, such as "INFT00012345".
    if (RegExp(r'\d{4}').hasMatch(name)) continue;
    return name;
  }
  return null;
}

String? _clean(String raw) {
  // "RSP*LAKE FOODS": a short code is the payment company's, not the shop's.
  var name = raw.replaceFirst(RegExp(r'^[A-Z]{2,3}\*'), '').replaceAll('*', ' ');
  name = name.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  name = name.replaceFirst(RegExp(r'^vpa\s+', caseSensitive: false), '');
  // A dispute message: "at UPI_STATE TRANSPORT merchant".
  name = name.replaceFirstMapped(RegExp(r'^UPI (.+) merchant$'), (m) => m[1]!);
  // YES Bank's emails: "at UPI_LAKE MESS", the UPI shop's name.
  if (raw.startsWith('UPI_')) name = name.replaceFirst(RegExp(r'^UPI '), '');
  name = name.replaceFirst(RegExp(r'[\s.-]+$'), '');
  if (name.length < 2 || _notPayee.hasMatch(name)) return null;
  // A number alone is a phone number or an account, not a name.
  if (RegExp(r'^[\d\s*xX]+$').hasMatch(name)) return null;
  if (RegExp(r'^(a/c|ac|acct|account)\b', caseSensitive: false).hasMatch(name)) return null;
  return name;
}

final _personVerb = RegExp(
  r'\b(sent to|transferred to|trf to|imps to|neft to|paid to)\b'
  // ICICI's emails: "made an online NEFT payment of Rs. 1,900.00 towards".
  r'|\b(?:neft|imps|rtgs) payment of\b',
  caseSensitive: false,
);

bool _toPerson(String text, String? payee) {
  if (payee != null) {
    final vpa = _vpa.firstMatch(payee);
    // A UPI id made of a phone number belongs to a person.
    if (vpa != null && RegExp(r'^\d{10}$').hasMatch(vpa[1]!)) return true;
  }
  if (!_personVerb.hasMatch(text)) return false;
  // A shop name is usually in capitals; a person's is written as a name.
  // An initial counts: "Asha K".
  return payee != null && RegExp(r'^[A-Z][a-z]+( [A-Z][a-z]*){0,3}$').hasMatch(payee);
}

// --- The reference --------------------------------------------------------

final _referencePattern = RegExp(
  r'\b(?:upi\s*)?(?:ref(?:erence)?|refno|rrn|utr|txn\s*id|transaction\s*id)(?:\s*(?:no\.?|number|#))?\s*[:.\-]?\s*'
  // ICICI's emails: "The Transaction ID is IN12...".
  r'(?:is\s+)?([A-Za-z0-9]{6,})\b',
  caseSensitive: false,
);

// "UPI:633412345678": a UPI reference is always twelve digits.
final _upiReference = RegExp(r'\bupi\s*(?:[:/]|rf\b)\s*(\d{12})\b', caseSensitive: false);

String? _reference(String text) => (_upiReference.firstMatch(text) ?? _referencePattern.firstMatch(text))?[1];
