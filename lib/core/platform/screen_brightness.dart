import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'platform_api.g.dart';

part 'screen_brightness.g.dart';

/// Full brightness for Loopd's window while a ticket is shown, for QR checks
/// (proposal section 7, mockup T6). The phone's own setting is never changed.
/// Android only; Not Yet Verified on iOS, where it does nothing.
abstract interface class ScreenBrightness {
  Future<void> full(bool on);
}

class PigeonScreenBrightness implements ScreenBrightness {
  PigeonScreenBrightness([DeviceApi? api]) : _api = api ?? DeviceApi();

  final DeviceApi _api;

  @override
  Future<void> full(bool on) async {
    try {
      await _api.setFullBrightness(on);
    } on PlatformException {
      // No window (a test, or iOS): the screen stays as it is.
    }
  }
}

/// The window's brightness; replaced in tests.
@Riverpod(keepAlive: true)
ScreenBrightness screenBrightness(Ref ref) => PigeonScreenBrightness();
