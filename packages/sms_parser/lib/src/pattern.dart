import 'identity.dart';

/// One piece of a message's pattern: fixed words, or a number or date that
/// may differ in "messages like this".
class SmsPatternPart {
  const SmsPatternPart(this.text, {required this.varies});

  final String text;

  /// True for a number, an amount, a date, a time or the digits of a masked
  /// account.
  final bool varies;
}

/// Splits a message into its fixed words and the numbers and dates that may
/// differ (owner, 30 Nov 2026: the same sender and the same words).
///
/// Who was paid never varies: a UPI id, a phone number after "to" or "from",
/// and any code of letters and digits together are words. Otherwise every
/// `paytmqr…@paytm` shop would look the same, and ignoring one message could
/// hide real payments. A pattern that is too strict only ignores less.
List<SmsPatternPart> smsPattern(String body) {
  final text = body.replaceAll(RegExp(r'\s+'), ' ').trim();
  final parts = <SmsPatternPart>[];
  final fixed = StringBuffer();
  void endFixed() {
    if (fixed.isEmpty) return;
    parts.add(SmsPatternPart(fixed.toString(), varies: false));
    fixed.clear();
  }

  var from = 0;
  for (final m in _piece.allMatches(text)) {
    fixed.write(text.substring(from, m.start));
    if (m.namedGroup('keep') != null) {
      fixed.write(m[0]);
    } else {
      endFixed();
      parts.add(SmsPatternPart(m[0]!, varies: true));
    }
    from = m.end;
  }
  fixed.write(text.substring(from));
  endFixed();
  return parts;
}

/// The identity of a message's pattern, with its sender. Only this hash is
/// kept for an ignored message, never its words.
String smsPatternIdentity(String senderCode, String body) => smsIdentity(
  senderCode,
  [for (final part in smsPattern(body)) part.varies ? '\u0001' : part.text.toLowerCase()].join(),
);

const _month =
    r'(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?'
    r'|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)';

final _piece = RegExp(
  [
    // Kept as words: a UPI id, and a phone number named as the payee.
    r'(?<keep>[a-z0-9._-]+@[a-z0-9._-]+|(?<=\b(?:to|from) )\+?\d{6,}\b)',
    // 13Nov26, 03-Nov-26, 3 Nov 2026, 03-Nov
    r'(?<![a-z0-9_])\d{1,2}[- ]?' + _month + r'(?![a-z])(?:[- ,]*(?:\d{4}|\d{2})(?!\d))?',
    // 10:39:21 am
    r'(?<![a-z0-9_])\d{1,2}:\d{2}(?::\d{2})?(?: ?[ap]m\b)?',
    // Rs420, INR1,299.00
    r'(?<=(?<![a-z0-9])(?:rs|inr))\d[\d,]*(?:\.\d+)?',
    // The digits of a masked account: XX2210, x4417, *8124
    r'(?<=(?<![a-z0-9])[x*•#]{1,12})\d{2,6}(?![a-z0-9])',
    // Any other number, with its separators
    r'(?<![a-z0-9_])\d(?:[\d,.:/-]*\d)?(?![a-z0-9_])',
  ].join('|'),
  caseSensitive: false,
);
