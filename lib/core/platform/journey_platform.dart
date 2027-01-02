import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../security/device_auth.dart';
import 'platform_api.g.dart';

part 'journey_platform.g.dart';

/// The Kotlin half of the journey notifications (ADR 0008): it keeps the
/// schedule, sets the alarms and draws the notifications. Android only;
/// Coming Soon on iOS.
abstract interface class JourneyPlatform {
  bool get isAvailable;

  /// Every saved ticket, in place of what was sent before.
  Future<void> sync(List<JourneyNotice> journeys);

  /// Every planned trip's Book by reminder (T9), in place of what was sent
  /// before.
  Future<void> syncBookBy(List<BookByNotice> trips);

  /// Every card's next due-day notification (A8), in place of what was sent
  /// before.
  Future<void> syncBills(List<BillNotice> bills);

  /// Every open task's reminder and the daily summaries (Phase 7, part 3),
  /// in place of what was sent before, with the snooze and quiet hours.
  Future<void> syncTasks(
    List<TaskNotice> tasks,
    List<TaskSummaryNotice> summaries, {
    required int snoozeMinutes,
    required bool quietHours,
  });

  /// Opens the phone's dialer with [number] filled in (Call conductor).
  /// Every Vault document's expiry reminder (V10); one left out is removed.
  Future<void> syncDocuments(List<DocumentNotice> documents);

  Future<void> dial(String number);

  /// Whether Android lets Loopd ring at an exact minute.
  Future<bool> exactAlarms();

  /// Allow alarms (T7) is asked once on each phone.
  Future<bool> alarmsAsked();
  Future<void> markAlarmsAsked();
  Future<void> openAlarmSettings();

  /// Whether an alarm may open its screen over the app in use, and Android's
  /// page to change that.
  Future<bool> overOtherApps();
  Future<void> openOverOtherApps();

  /// Whether Android's question to allow notifications is still to be asked
  /// on this phone. It is asked once.
  Future<bool> needsNotificationPermission();

  /// Asks it, and returns once it is answered.
  Future<void> askNotificationPermission();

  /// Whether Android shows Loopd's notifications, and its page to change that.
  Future<bool> notificationsAllowed();
  Future<void> openNotificationSettings();

  /// Whether Loopd's battery use is Unrestricted, and Android's question to
  /// make it so.
  Future<bool> batteryUnrestricted();
  Future<void> askBatteryUnrestricted();

  /// What a journey notification opened Loopd for, once: `trip:<id>`,
  /// `show:<id>`, or `book:<id>` for the Book by reminder's I booked it;
  /// `task:<id>`, `pay:<id>` for a payment's Paid, or `tasks:summary` for a
  /// task notification.
  Future<String?> takeOpened();
}

class PigeonJourneyPlatform implements JourneyPlatform {
  PigeonJourneyPlatform([JourneyApi? api, NoticeApi? notices])
    : _api = api ?? JourneyApi(),
      _notices = notices ?? NoticeApi();

  final JourneyApi _api;
  final NoticeApi _notices;

  @override
  bool get isAvailable => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> sync(List<JourneyNotice> journeys) => _api.sync(journeys);

  @override
  Future<void> syncBookBy(List<BookByNotice> trips) => _api.syncBookBy(trips);

  @override
  Future<void> syncBills(List<BillNotice> bills) => _api.syncBills(bills);

  @override
  Future<void> syncTasks(
    List<TaskNotice> tasks,
    List<TaskSummaryNotice> summaries, {
    required int snoozeMinutes,
    required bool quietHours,
  }) => _api.syncTasks(tasks, summaries, snoozeMinutes, quietHours);

  // The dialer is another app: App lock counts it as leaving, like settings.
  @override
  Future<void> syncDocuments(List<DocumentNotice> documents) => _api.syncDocuments(documents);

  @override
  Future<void> dial(String number) => _api.dial(number);

  @override
  Future<bool> exactAlarms() => _api.exactAlarms();

  @override
  Future<bool> alarmsAsked() => _api.alarmsAsked();

  @override
  Future<void> markAlarmsAsked() => _api.markAlarmsAsked();

  // Like the notification settings: App lock still counts this as leaving.
  @override
  Future<void> openAlarmSettings() => _api.openAlarmSettings();

  @override
  Future<bool> overOtherApps() => _api.overOtherApps();

  @override
  Future<void> openOverOtherApps() => _api.openOverOtherApps();

  @override
  Future<bool> needsNotificationPermission() async => await _notices.nextSetup() == NoticeSetup.permission;

  @override
  Future<void> askNotificationPermission() => OutsideActivity.during(_notices.askPermission);

  @override
  Future<bool> notificationsAllowed() => _notices.allowed();

  @override
  Future<void> openNotificationSettings() => _notices.openSettings();

  @override
  Future<bool> batteryUnrestricted() => _api.batteryUnrestricted();

  @override
  Future<void> askBatteryUnrestricted() => _api.askBatteryUnrestricted();

  @override
  Future<String?> takeOpened() => _api.takeOpened();
}

/// The journey notifications' platform; replaced in tests.
@Riverpod(keepAlive: true)
JourneyPlatform journeyPlatform(Ref ref) => PigeonJourneyPlatform();
