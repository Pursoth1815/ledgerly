import 'package:loopd/core/platform/journey_platform.dart';
import 'package:loopd/core/platform/platform_api.g.dart';

/// The journey notifications' Kotlin half, in memory.
class FakeJourneyPlatform implements JourneyPlatform {
  FakeJourneyPlatform({this.exact = true, this.asked = false, this.needsPermission = false});

  /// Whether exact alarms are allowed, and whether Allow alarms was asked.
  bool exact;
  bool asked;

  /// Whether Android's notification question is still to be asked.
  bool needsPermission;

  /// What a notification opened Loopd for, taken once.
  String? opened;

  /// Every list sent, in order.
  final synced = <List<JourneyNotice>>[];
  final bookBySynced = <List<BookByNotice>>[];

  /// Every number Call conductor opened the dialer with.
  final dialled = <String>[];
  int permissionAsks = 0;
  int settingsOpened = 0;

  @override
  bool isAvailable = true;

  @override
  Future<void> sync(List<JourneyNotice> journeys) async => synced.add(journeys);

  @override
  Future<void> syncBookBy(List<BookByNotice> trips) async => bookBySynced.add(trips);

  /// Each list of due-day notifications sent, in order.
  final List<List<BillNotice>> billsSynced = [];

  @override
  Future<void> syncBills(List<BillNotice> bills) async => billsSynced.add(bills);

  /// Each set of task reminders and summaries sent, in order.
  final List<({List<TaskNotice> tasks, List<TaskSummaryNotice> summaries, int snoozeMinutes, bool quietHours})>
  tasksSynced = [];

  @override
  Future<void> syncTasks(
    List<TaskNotice> tasks,
    List<TaskSummaryNotice> summaries, {
    required int snoozeMinutes,
    required bool quietHours,
  }) async =>
      tasksSynced.add((tasks: tasks, summaries: summaries, snoozeMinutes: snoozeMinutes, quietHours: quietHours));

  /// Each list of document expiry reminders sent, in order.
  final List<List<DocumentNotice>> documentsSynced = [];

  @override
  Future<void> syncDocuments(List<DocumentNotice> documents) async => documentsSynced.add(documents);

  @override
  Future<void> dial(String number) async => dialled.add(number);

  @override
  Future<bool> exactAlarms() async => exact;

  @override
  Future<bool> alarmsAsked() async => asked;

  @override
  Future<void> markAlarmsAsked() async => asked = true;

  @override
  Future<void> openAlarmSettings() async {
    settingsOpened++;
    opens.add('alarms');
  }

  @override
  Future<bool> needsNotificationPermission() async => needsPermission;

  @override
  Future<void> askNotificationPermission() async {
    permissionAsks++;
    needsPermission = false;
    allowed = true;
  }

  /// Whether notifications are allowed, the battery is Unrestricted, and an
  /// alarm may open over other apps.
  bool allowed = true;
  bool overOthers = true;
  bool unrestricted = true;

  /// Android's pages opened, in order.
  final opens = <String>[];

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<void> openNotificationSettings() async => opens.add('notifications');

  @override
  Future<bool> overOtherApps() async => overOthers;

  @override
  Future<void> openOverOtherApps() async => opens.add('over_others');

  @override
  Future<bool> batteryUnrestricted() async => unrestricted;

  @override
  Future<void> askBatteryUnrestricted() async => opens.add('battery');

  @override
  Future<String?> takeOpened() async {
    final target = opened;
    opened = null;
    return target;
  }
}
