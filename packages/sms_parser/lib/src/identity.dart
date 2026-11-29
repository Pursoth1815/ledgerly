/// The identity of one message (ADR 0007): the same message read twice, from
/// the receiver and from an inbox scan, or after a reinstall, gets the same
/// value, so it is never imported twice.
///
/// It hashes the sender code and the text with spaces tidied (64-bit
/// FNV-1a), never the time it arrived, because a resent copy arrives later.
/// The text itself is not kept in the hash's place.
String smsIdentity(String senderCode, String body) {
  final text = '${senderCode.toUpperCase()}|${body.replaceAll(RegExp(r'\s+'), ' ').trim()}';
  // FNV-1a over UTF-16 code units, in two 32-bit halves so it is the same
  // on every platform.
  var high = 0xcbf29ce4;
  var low = 0x84222325;
  for (final unit in text.codeUnits) {
    low ^= unit;
    // Multiply the 64-bit value (high, low) by the FNV prime 0x100000001b3.
    final lowTimes = low * 0x1b3;
    final carry = lowTimes ~/ 0x100000000;
    final newLow = lowTimes & 0xffffffff;
    high = (high * 0x1b3 + low * 0x100 + carry) & 0xffffffff;
    low = newLow;
  }
  return high.toRadixString(16).padLeft(8, '0') + low.toRadixString(16).padLeft(8, '0');
}
