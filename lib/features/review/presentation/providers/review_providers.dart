import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/capture_inbox/sms_scanner.dart';
import '../../../../core/platform/platform_api.g.dart';

part 'review_providers.g.dart';

/// Whether SMS capture is on, for the switch in More. Turning it on the
/// first time goes through the setup sheet; after that the switch turns it
/// on and off, and capture carries on from where it stopped.
@riverpod
class SmsCaptureOn extends _$SmsCaptureOn {
  @override
  Future<bool> build() => ref.watch(smsScannerProvider).isEnabled();

  /// Turns capture back on without the setup sheet. False when it was never
  /// set up, or SMS access has been taken away since.
  Future<bool> turnOnAgain() async {
    final scanner = ref.read(smsScannerProvider);
    if (await scanner.access() != SmsAccess.granted) return false;
    if (!await scanner.turnOnAgain()) return false;
    state = const AsyncData(true);
    return true;
  }

  Future<void> turnOff() async {
    await ref.read(smsScannerProvider).turnOff();
    state = const AsyncData(false);
  }

  /// The setup sheet turned it on.
  void setOn() => state = const AsyncData(true);
}
