import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/rupees.dart';
import 'review_look.dart';

/// What a bank message in [text] holds, for Save to Loopd's Bank message row
/// (mockup 8c): "Payment found · ₹175 at CHAI KINGS", or for anything else
/// found, such as "Found · ATM withdrawal · ₹500". Null when the text holds
/// none, or it is in Loopd already. Nothing is saved.
Future<String?> foundInText(CaptureInboxEngine engine, String text) async {
  final read = await engine.readPasted(text);
  final item = read.item;
  if (read.status != PasteStatus.found || item == null) return null;
  final amount = formatRupees(item.amountPaise);
  if (item.kind != InboxKind.spend) return 'Found · ${itemTitle(item)} · $amount';
  final payee = item.payee;
  return payee == null ? 'Payment found · $amount' : 'Payment found · $amount at $payee';
}
