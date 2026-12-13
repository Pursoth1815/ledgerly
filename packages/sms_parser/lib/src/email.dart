/// Bank alert emails (Phase 6). An email says what an SMS says, with a
/// greeting before it and safety advice after it. The advice names words
/// the SMS rules skip, such as OTP, and phone numbers that look like a shop,
/// so only the part about the payment is read.
library;

/// Whether [text] looks like an email rather than an SMS: it greets the
/// reader, or runs over several lines.
bool looksLikeEmail(String text) => _greeting.hasMatch(text) || '\n'.allMatches(text.trim()).length >= 3;

/// The part of a bank email about the payment: the greeting is dropped, and
/// everything from the first piece of advice ("If you have not done this
/// transaction…", "Never share your OTP…") is cut off.
String emailCore(String text) {
  var core = text;
  final advice = _advice.firstMatch(core);
  if (advice != null) core = core.substring(0, advice.start);
  return core.replaceAll(_greeting, ' ').replaceAll(_opening, ' ').trim();
}

final _greeting = RegExp(
  r'^\s*dear [^,\n]{1,40},?|\bgreetings from [a-z ]{2,30}[!.]?',
  caseSensitive: false,
  multiLine: true,
);
final _opening = RegExp(r'\b(?:this is to inform you that|we would like to inform you that),?', caseSensitive: false);

/// Where an email's advice starts, in the words the owner's banks use.
final _advice = RegExp(
  [
    r"\bif you (?:have not|haven't|did not|didn't) (?:initiated|authori[sz]ed?|done|made|do)\b",
    r'\bin case (?:you have not|you did not|of (?:any )?suspicious|you require)\b',
    r'\bnot done by you\b',
    r'\bnot you\?',
    r'\bto check your available balance\b',
    r'\bnever share\b',
    r'\bkindly notify\b',
    r'\bthis is a system generated\b',
    r'\bimportant note\b',
    r'\breport unauthori[sz]ed\b',
    // ICICI's and RBL's card emails explain the limits after the payment.
    r'\b(?:the )?available credit limit\b',
    // RBL's payment email: "Payment is subject to realization."
    r'\bpayment is subject to reali[sz]ation\b',
    // ICICI's card email: "Looking forward to more opportunities to be of
    // service to you." (owner, 13 Dec 2026: "be of service to you" was taken
    // for who was paid).
    r'\blooking forward to more opportunities\b',
  ].join('|'),
  caseSensitive: false,
);
