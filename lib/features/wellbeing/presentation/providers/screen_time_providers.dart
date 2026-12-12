import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/platform/platform_api.g.dart';
import '../../../../core/platform/usage_platform.dart';
import '../../../../core/wellbeing/screen_time.dart';

part 'screen_time_providers.g.dart';

/// Today's date and time for Screen time; fixed in tests.
@Riverpod(keepAlive: true)
DateTime Function() screenTimeClock(Ref ref) => DateTime.now;

/// Screen time for the last 14 days, read from Android (mockup 11); null
/// while usage access is off, and on iOS. Read again when Loopd comes back
/// to the screen, at most every 30 seconds, and by [ScreenTimeData.refresh].
@Riverpod(keepAlive: true)
class ScreenTimeData extends _$ScreenTimeData {
  static const _quiet = Duration(seconds: 30);

  DateTime? _readAt;

  @override
  Future<ScreenTime?> build() {
    final lifecycle = AppLifecycleListener(onResume: () => refresh(ifOlderThan: _quiet));
    ref.onDispose(lifecycle.dispose);
    return _read();
  }

  Future<ScreenTime?> _read() async {
    final platform = ref.read(usagePlatformProvider);
    final now = ref.read(screenTimeClockProvider)();
    _readAt = now;
    if (!await platform.hasAccess()) return null;
    return ScreenTime.fromReport(await platform.read(ScreenTime.comparisonDays), now);
  }

  /// Reads again, keeping what is shown until the new figures come.
  Future<void> refresh({Duration ifOlderThan = Duration.zero}) async {
    final readAt = _readAt;
    if (readAt != null && ref.read(screenTimeClockProvider)().difference(readAt) < ifOlderThan) return;
    state = await AsyncValue.guard(_read);
  }
}

/// App names and icons, kept for as long as Loopd runs. A package Android no
/// longer knows stays out, and shows as its letter.
@Riverpod(keepAlive: true)
class AppLabels extends _$AppLabels {
  final _asked = <String>{};

  @override
  Map<String, UsageAppInfo> build() => const {};

  /// Asks Android for the [packages] not asked for yet, with icons [iconPx]
  /// pixels square.
  Future<void> ensure(Iterable<String> packages, int iconPx) async {
    final missing = [
      for (final p in packages)
        if (_asked.add(p)) p,
    ];
    if (missing.isEmpty) return;
    try {
      final infos = await ref.read(usagePlatformProvider).appInfo(missing, iconPx);
      state = {...state, for (final info in infos) info.packageName: info};
    } on PlatformException {
      _asked.removeAll(missing);
    }
  }
}
