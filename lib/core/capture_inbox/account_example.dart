import 'package:sms_parser/sms_parser.dart';

import '../ledger/account_digits.dart';
import '../ledger/banks.dart';
import 'capture_inbox_engine.dart';

/// What an example SMS says about a bank account being added with three
/// digits (mockups A13 and A14).
enum ExampleStatus {
  /// It shows the same three digits.
  matches,

  /// It shows all four, and they end in the three.
  allFour,

  /// It shows other digits. It may be about another account.
  different,

  /// It can't be checked: it isn't a payment this bank's account sent, or it
  /// doesn't show three or four digits.
  unreadable,

  /// Loopd looked and found none.
  none,

  /// SMS detection is off or not allowed, so Loopd did not look.
  notLooked,
}

/// The result of checking one example. The message is never kept: only the
/// part that shows its digits is, while the sheet is open.
class AccountExample {
  const AccountExample(this.status, {this.digits, this.shown, this.receivedAt});

  final ExampleStatus status;

  /// The three or four digits it shows.
  final String? digits;

  /// How it shows them, such as "Account XX864".
  final String? shown;

  /// When it came, for one found on the phone.
  final DateTime? receivedAt;
}

/// Compares what [parsed] says with the [entered] digits. The SMS of a card,
/// a debit card or a card bill can show a card's digits, so those are not
/// used.
AccountExample compareExample(ParsedSms? parsed, String entered, {DateTime? receivedAt}) {
  final digits = parsed?.digits;
  if (parsed == null ||
      digits == null ||
      digits.length < 3 ||
      parsed.method != SmsMethod.upi ||
      parsed.channel == 'debit_card' ||
      parsed.kind == SmsKind.cardPayment) {
    return const AccountExample(ExampleStatus.unreadable);
  }
  final status = !sameEnding(digits, entered)
      ? ExampleStatus.different
      : digits.length > entered.length
      ? ExampleStatus.allFour
      : ExampleStatus.matches;
  return AccountExample(status, digits: digits, shown: parsed.digitsText, receivedAt: receivedAt);
}

/// Checks a pasted example for the bank with [bankCode]. It has no sender,
/// so the text must name the bank. Nothing is saved.
AccountExample checkPastedExample(String text, String entered, {required String bankCode, required DateTime now}) {
  final body = text.trim();
  if (body.isEmpty || body.length > CaptureInboxEngine.pasteMax || bankNamedIn(body)?.code != bankCode) {
    return const AccountExample(ExampleStatus.unreadable);
  }
  return compareExample(parsePasted(body: body, now: now), entered);
}
