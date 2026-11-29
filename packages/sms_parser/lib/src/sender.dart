/// The six-letter sender code in a header such as `AD-HDFCBK`, `VM-YESBNK-S`
/// or `HDFCBK`, in capitals. The two-letter prefix only names the telecom
/// route, so it is dropped (review decision, 15 Nov 2026).
///
/// Null for a phone number or anything else that is not a business sender:
/// those are never read.
String? senderCode(String address) {
  final parts = address.trim().toUpperCase().split('-');
  for (final part in parts) {
    if (part.length == 6 && _letters.hasMatch(part)) return part;
  }
  return null;
}

/// True for a header marked promotional (`-P`, in use since 6 May 2025).
/// Promotions are never read.
bool isPromotional(String address) => address.trim().toUpperCase().endsWith('-P');

final _letters = RegExp(r'^[A-Z]{6}$');
