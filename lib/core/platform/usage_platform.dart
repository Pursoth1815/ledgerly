import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'platform_api.g.dart';

part 'usage_platform.g.dart';

/// Screen time from Android's usage events (Phase 9, ADR 0020). Android
/// only: iOS keeps screen time inside Apple's sandbox, so the Screen time
/// entry is hidden there (proposal section 9).
class UsagePlatform {
  UsagePlatform([UsageApi? api]) : _api = api ?? UsageApi();

  final UsageApi _api;

  bool get isAvailable => defaultTargetPlatform == TargetPlatform.android;

  /// Whether usage access is on for Loopd.
  Future<bool> hasAccess() async {
    if (!isAvailable) return false;
    try {
      return await _api.hasAccess();
    } on PlatformException {
      return false;
    }
  }

  /// Opens Android's Usage access list (W1).
  Future<void> openUsageAccess() => _api.openUsageAccess();

  /// Opens Loopd's page in the phone's Settings, for "Allow restricted
  /// settings" (W2).
  Future<void> openAppInfo() => _api.openAppInfo();

  /// The last [days] days, today last.
  Future<UsageReport> read(int days) => _api.read(days);

  /// The names and icons of [packages], icons [iconPx] pixels square.
  Future<List<UsageAppInfo>> appInfo(List<String> packages, int iconPx) => _api.appInfo(packages, iconPx);

  /// Starts or stops the daily job that saves the finished days (Phase 9,
  /// part 2).
  Future<void> keepDailySave({required bool on}) => _api.keepDailySave(on);
}

@Riverpod(keepAlive: true)
UsagePlatform usagePlatform(Ref ref) => UsagePlatform();
