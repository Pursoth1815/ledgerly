import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'platform_api.g.dart';

part 'start_time.g.dart';

/// How long Loopd takes to show Today with its data (Phase 14, part 5). It
/// is told once, and Android logs it; there is nothing to do where that
/// fails (a test, or iOS).
@Riverpod(keepAlive: true)
Future<void> todayReady(Ref ref) async {
  try {
    await DeviceApi().todayReady();
  } on PlatformException {
    // Only a measurement.
  }
}
