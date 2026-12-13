import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/design_system/components/loopd_toast.dart';

/// A toast showing [message] in full. A message with a ' · ' shows as a bold
/// title and a detail line (T1), so `find.text` on the whole message finds
/// nothing.
Finder findToast(String message) => find.byKey(LoopdToast.keyFor(message));
