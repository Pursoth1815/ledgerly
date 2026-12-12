import 'dart:typed_data';

import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/platform/usage_platform.dart';

/// Screen time without Android: [access] says whether usage access is on,
/// and [report] is what Android would give.
class FakeUsagePlatform extends UsagePlatform {
  FakeUsagePlatform({this.access = true, UsageReport? report, this.available = true, this.icons = const {}})
    : report = report ?? mockupReport();

  bool access;
  UsageReport report;
  final bool available;

  /// Icons by package; others have none and show their letter.
  final Map<String, Uint8List> icons;

  int openedUsageAccess = 0;
  int openedAppInfo = 0;
  int reads = 0;

  /// How many days each read asked for.
  final readDays = <int>[];

  /// Whether the daily job is set; null until Loopd says.
  bool? dailySave;

  @override
  bool get isAvailable => available;

  @override
  Future<bool> hasAccess() async => available && access;

  @override
  Future<void> openUsageAccess() async => openedUsageAccess++;

  @override
  Future<void> openAppInfo() async => openedAppInfo++;

  @override
  Future<UsageReport> read(int days) async {
    reads++;
    readDays.add(days);
    return report;
  }

  @override
  Future<void> keepDailySave({required bool on}) async => dailySave = on;

  @override
  Future<List<UsageAppInfo>> appInfo(List<String> packages, int iconPx) async => [
    for (final p in packages)
      if (mockupApps.containsKey(p)) UsageAppInfo(packageName: p, label: mockupApps[p]!.$1, icon: icons[p]),
  ];
}

/// Made-up apps, as in mockup 11: package, name, share of a day and opens
/// in a day.
const mockupApps = <String, (String, double, int)>{
  'test.video': ('YouTube', 0.30, 14),
  'test.chat': ('WhatsApp', 0.24, 62),
  'test.photos': ('Instagram', 0.16, 28),
  'test.browser': ('Chrome', 0.11, 9),
  'test.camera': ('Camera', 0.07, 6),
  'test.maps': ('Maps', 0.05, 4),
  'test.settings': ('Settings', 0.04, 5),
  'test.loopd': ('Loopd', 0.03, 11),
};

/// Saturday 12 Dec 2026, 23:30: the "now" of the Screen time tests.
final mockupNow = DateTime(2026, 12, 12, 23, 30);

/// Minutes on each of the 14 days to 12 Dec 2026: the week before, then
/// mockup 11's Sun to today (3 h 30 m … 3 h 12 m), which is 9% less.
const mockupMinutes = [235, 265, 250, 300, 230, 245, 225, 210, 245, 230, 290, 205, 220, 192];

/// Today's minutes in each hour (mockup 11's pattern, busiest 21:00 to 22:00).
const mockupTodayHours = [2, 0, 0, 0, 0, 0, 4, 9, 12, 6, 8, 10, 14, 9, 6, 5, 8, 11, 10, 12, 16, 28, 13, 9];

/// The report for [mockupNow]. Days before [firstDay] have no figures, as
/// when Android kept only those (W3).
UsageReport mockupReport({DateTime? firstDay, int unlocks = 115}) {
  const minute = 60000;
  final days = <UsageDayReport>[];
  for (var i = 0; i < mockupMinutes.length; i++) {
    final day = DateTime(2026, 12, 12 - (mockupMinutes.length - 1 - i));
    final known = firstDay == null || !day.isBefore(firstDay);
    final total = known ? mockupMinutes[i] : 0;
    final isToday = i == mockupMinutes.length - 1;
    final hours = isToday
        ? [for (final m in mockupTodayHours) m * minute]
        : [for (var h = 0; h < 24; h++) h >= 8 ? total * minute ~/ 16 : 0];
    // Each app's share of the day; the last one takes what is left.
    final apps = <UsageAppDay>[];
    var left = total * minute;
    final entries = mockupApps.entries.toList();
    for (final (n, entry) in entries.indexed) {
      final millis = n == entries.length - 1 ? left : (total * minute * entry.value.$2).round();
      left -= millis;
      if (total > 0) apps.add(UsageAppDay(packageName: entry.key, millis: millis, opens: entry.value.$3));
    }
    days.add(
      UsageDayReport(
        dayStart: day.millisecondsSinceEpoch,
        hourMillis: known ? hours : List.filled(24, 0),
        unlocks: known ? (isToday ? unlocks : 100) : 0,
        apps: apps,
      ),
    );
  }
  final first = firstDay ?? DateTime(2026, 11, 28, 22);
  return UsageReport(days: days, firstEventAt: first.add(const Duration(minutes: 7)).millisecondsSinceEpoch);
}
