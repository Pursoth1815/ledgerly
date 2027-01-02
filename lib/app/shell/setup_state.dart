import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/backup/backup_engine.dart';
import '../../core/capture_inbox/bank_emails.dart';
import '../../core/capture_inbox/bank_mailboxes.dart';
import '../../core/capture_inbox/sms_scanner.dart';
import '../../core/platform/journey_platform.dart';
import '../../core/platform/platform_api.g.dart';
import '../../core/platform/usage_platform.dart';
import '../../features/review/review.dart';
import '../config/app_config.dart';
import 'capture_button_visibility.dart';

part 'setup_state.g.dart';

final _log = Logger('app.setup');
String? _logged;

/// What Loopd needs from the phone, in the order Set up Loopd asks for it
/// (Phase 14, part 3, mockup 31b).
enum SetupItem { sms, notifications, alarms, fullScreen, battery, gmail, screenTime, backup }

/// Which of them this phone has ready, for those this build has: the store
/// build reads no SMS and no Gmail. Empty on iOS (Coming Soon).
///
/// Read again when Loopd comes back to the screen, and whenever a sheet opens
/// or closes: each of these is changed in a sheet or in Android's settings.
@riverpod
Future<Map<SetupItem, bool>> setupState(Ref ref) async {
  ref.watch(openOverlaysProvider);
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);

  final journeys = ref.watch(journeyPlatformProvider);
  if (!journeys.isAvailable) return const {};
  final scanner = ref.watch(smsScannerProvider);
  final usage = ref.watch(usagePlatformProvider);
  final backup = ref.watch(backupEngineProvider);
  final smsOn = ref.watch(smsCaptureOnProvider.future);
  final mailboxes = ref.watch(bankEmailsAvailableProvider) ? ref.watch(mailboxViewsProvider.future) : null;
  final readsSms = ref.watch(appConfigProvider).distribution.readsSms;

  final (sms, notifications, alarms, fullScreen, battery, gmail, screenTime, weekly) = await (
    _ready(() async => await smsOn && await scanner.access() == SmsAccess.granted),
    _ready(journeys.notificationsAllowed),
    _ready(journeys.exactAlarms),
    _ready(journeys.overOtherApps),
    _ready(journeys.batteryUnrestricted),
    _ready(() async => (await mailboxes)?.any((view) => view.connected && !view.needsPassword) ?? false),
    _ready(usage.hasAccess),
    _ready(() async => (await backup.watchStatus().first).isSetUp && (await backup.watchWeekly().first).on),
  ).wait;
  final ready = {
    if (readsSms) SetupItem.sms: sms,
    SetupItem.notifications: notifications,
    SetupItem.alarms: alarms,
    SetupItem.fullScreen: fullScreen,
    SetupItem.battery: battery,
    if (mailboxes != null) SetupItem.gmail: gmail,
    SetupItem.screenTime: screenTime,
    SetupItem.backup: weekly,
  };
  // What this phone allows explains many problems: logged when it changes.
  final now = [for (final MapEntry(:key, :value) in ready.entries) '${key.name}=$value'].join(' ');
  if (now != _logged) _log.info('allowed ${_logged = now}');
  return ready;
}

/// One that can't be read shows as off, and never hides the others.
Future<bool> _ready(Future<bool> Function() read) async {
  try {
    return await read();
  } on Object catch (error) {
    _log.warning('setup_read_failed type=${error.runtimeType}');
    return false;
  }
}
