import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/wellbeing/screen_time.dart';

import '../../support/fake_usage_platform.dart';

/// Screen time's rules (mockup 11, W3, W4). Today is Saturday 12 Dec 2026.
void main() {
  ScreenTime from(UsageReport report, [DateTime? now]) => ScreenTime.fromReport(report, now ?? mockupNow);

  test('today is the last day, with its total from the hours', () {
    final data = from(mockupReport());
    expect(data.today.day, DateTime(2026, 12, 12));
    expect(data.today.total, const Duration(minutes: 192));
    expect(data.today.unlocks, 115);
    expect(data.lastSeven.first.day, DateTime(2026, 12, 6));
  });

  test('the average is over the seven days, today included', () {
    final data = from(mockupReport());
    expect(data.knownDays, 7);
    // 1,592 minutes over 7 days.
    expect(data.dailyAverage!.inMinutes, 227);
    expect(screenTimeText(data.dailyAverage!), '3 h 47 m');
  });

  test('the heaviest day is the busiest of the seven', () {
    expect(from(mockupReport()).heaviest!.day, DateTime(2026, 12, 9));
  });

  test('last week is cut at the same time of day', () {
    // This week 1,592 m; last week 1,525 m and 5 Dec up to 23:30, 218 m.
    expect(from(mockupReport()).changeOnLastWeek, -9);
    // At 8:00 none of 5 Dec counts yet (its time starts at 8:00): 1,592 m
    // against 1,525 m.
    expect(from(mockupReport(), DateTime(2026, 12, 12, 8)).changeOnLastWeek, 4);
  });

  test('with fewer days, only those count and there is no comparison (W3)', () {
    final data = from(mockupReport(firstDay: DateTime(2026, 12, 10)));
    expect(data.knownDays, 3);
    expect(data.isKnown(data.lastSeven[3]), isFalse);
    expect(data.isKnown(data.lastSeven[4]), isTrue);
    // (205 + 220 + 192) / 3.
    expect(screenTimeText(data.dailyAverage!), '3 h 25 m');
    expect(data.changeOnLastWeek, isNull);
    expect(data.heaviest!.day, DateTime(2026, 12, 11));
  });

  test('seven days known but not fourteen: no comparison yet', () {
    final data = from(mockupReport(firstDay: DateTime(2026, 12, 2)));
    expect(data.knownDays, 7);
    expect(data.changeOnLastWeek, isNull);
  });

  test('no events at all: nothing known', () {
    final report = mockupReport();
    final empty = from(UsageReport(days: report.days, firstEventAt: null));
    expect(empty.knownDays, 0);
    expect(empty.dailyAverage, isNull);
    expect(empty.heaviest, isNull);
  });

  test('apps are ranked by time, and those under a minute are left out', () {
    final report = mockupReport();
    report.days.last.apps.add(UsageAppDay(packageName: 'test.flash', millis: 59000, opens: 1));
    final apps = from(report).appsToday;
    expect(apps.first.packageName, 'test.video');
    expect([for (final a in apps) a.packageName], isNot(contains('test.flash')));
    for (var i = 1; i < apps.length; i++) {
      expect(apps[i].time <= apps[i - 1].time, isTrue);
    }
  });

  test("a picked day's apps are that day's, ranked (W5)", () {
    final data = from(mockupReport());
    final wednesday = data.lastSeven[3];
    expect(wednesday.day, DateTime(2026, 12, 9));
    final apps = data.appsOn(wednesday);
    expect(apps.first.packageName, 'test.video');
    expect(apps.first.time.inMinutes, 87);
    expect(data.appsOn(data.today).first.time, data.appsToday.first.time);
  });

  test('this week runs from Monday to today (W4)', () {
    final data = from(mockupReport());
    expect(data.weekStart, DateTime(2026, 12, 7));
    final week = data.appsThisWeek;
    final chat = week.firstWhere((a) => a.packageName == 'test.chat');
    // Six days of 62 opens.
    expect(chat.opens, 6 * 62);
    final total = week.fold(Duration.zero, (sum, a) => sum + a.time);
    // Mon to Sat: 245 + 230 + 290 + 205 + 220 + 192 minutes.
    expect(total, const Duration(minutes: 1382));
  });

  test('this week starts at the first day with figures when that is later', () {
    final data = from(mockupReport(firstDay: DateTime(2026, 12, 10)));
    expect(data.weekStart, DateTime(2026, 12, 10));
  });

  test('times read as the mockups write them', () {
    expect(screenTimeText(const Duration(minutes: 192)), '3 h 12 m');
    expect(screenTimeText(const Duration(minutes: 58, seconds: 59)), '58 m');
    expect(screenTimeText(Duration.zero), '0 m');
    expect(screenTimeBarLabel(const Duration(minutes: 245)), '4h05');
    expect(screenTimeBarLabel(const Duration(minutes: 40)), '40m');
  });
}
