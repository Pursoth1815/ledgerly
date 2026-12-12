import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/usage_platform.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/wellbeing/presentation/providers/screen_time_providers.dart';
import 'package:loopd/features/wellbeing/presentation/screen_time_parts.dart';
import 'package:loopd/features/wellbeing/presentation/usage_access_sheet.dart';
import 'package:loopd/features/wellbeing/wellbeing.dart';

import '../../support/fake_usage_platform.dart';

/// Screen time's page and its usage access sheet (mockup 11, W1 to W4).
void main() {
  Future<FakeUsagePlatform> pump(WidgetTester tester, {bool access = true, FakeUsagePlatform? platform}) async {
    final usage = platform ?? FakeUsagePlatform(access: access);
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          usagePlatformProvider.overrideWithValue(usage),
          screenTimeClockProvider.overrideWithValue(() => mockupNow),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ScreenTimeScreen())),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return usage;
  }

  /// Loopd leaves the screen for Android's Settings and comes back.
  Future<void> awayAndBack(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('shows today, the seven days and the apps (mockup 11)', (tester) async {
    await pump(tester);
    expect(find.text('3 h 12 m'), findsOneWidget);
    expect(find.text('115 unlocks'), findsOneWidget);
    expect(find.text('Average 3 h 47 m / day'), findsOneWidget);
    // Only today's bar says its time; Wednesday is the busiest (round 35).
    expect(find.text('3h12'), findsOneWidget);
    expect(find.text('4h50'), findsNothing);
    expect(find.text('9% less than last week. Heaviest day: Wednesday.'), findsOneWidget);
    expect(find.text('Since midnight'), findsOneWidget);
    // Android's names, ranked.
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('14 opens'), findsOneWidget);
    expect(tester.getTopLeft(find.text('YouTube')).dy, lessThan(tester.getTopLeft(find.text('WhatsApp')).dy));
  });

  testWidgets('This week lists Monday to today (W4)', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(AppsSpanSwitch.keyOf(AppsSpan.week)));
    await tester.pumpAndSettle();
    expect(find.text('Mon 7 Dec to today'), findsOneWidget);
    // Six days of 62 opens.
    expect(find.text('372 opens'), findsOneWidget);
  });

  testWidgets('the first days are dashed and not compared yet (W3)', (tester) async {
    await pump(
      tester,
      platform: FakeUsagePlatform(report: mockupReport(firstDay: DateTime(2026, 12, 10))),
    );
    expect(find.text('Average 3 h 25 m / day · 3 days'), findsOneWidget);
    expect(find.text('3 days so far. The comparison with last week starts once Loopd has two weeks.'), findsOneWidget);
  });

  group('a day picked (W5)', () {
    Finder bar(int day) => find.byKey(WeekPanel.barKeyOf(DateTime(2026, 12, day)));

    testWidgets("tapping a day's bar shows that day and its apps", (tester) async {
      await pump(tester);
      await tester.tap(bar(9));
      await tester.pumpAndSettle();
      // At the top and under Most used.
      expect(find.text('Wednesday 9 Dec'), findsNWidgets(2));
      expect(find.text('4 h 50 m'), findsOneWidget);
      expect(find.text('100 unlocks'), findsOneWidget);
      expect(find.text('4h50'), findsOneWidget);
      expect(find.text('3h12'), findsNothing);
      // The switch's first choice is the day; its apps are Wednesday's.
      expect(find.text('Wed'), findsWidgets);
      expect(find.text('1 h 27 m'), findsOneWidget);
      // This week stays Monday to today.
      await tester.tap(find.byKey(AppsSpanSwitch.keyOf(AppsSpan.week)));
      await tester.pumpAndSettle();
      expect(find.text('Mon 7 Dec to today'), findsOneWidget);
      expect(find.text('4 h 50 m'), findsOneWidget);
    });

    testWidgets('the picked bar again, or Today, goes back to today', (tester) async {
      await pump(tester);
      await tester.tap(bar(9));
      await tester.pumpAndSettle();
      await tester.tap(bar(9));
      await tester.pumpAndSettle();
      expect(find.text('3 h 12 m'), findsOneWidget);
      expect(find.text('Since midnight'), findsOneWidget);

      await tester.tap(bar(10));
      await tester.pumpAndSettle();
      expect(find.text('Thursday 10 Dec'), findsNWidgets(2));
      await tester.tap(bar(12));
      await tester.pumpAndSettle();
      expect(find.text('3 h 12 m'), findsOneWidget);
      expect(find.text('Thursday 10 Dec'), findsNothing);
    });

    testWidgets("picking a day from This week shows that day's apps", (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(AppsSpanSwitch.keyOf(AppsSpan.week)));
      await tester.pumpAndSettle();
      expect(find.text('372 opens'), findsOneWidget);
      await tester.tap(bar(9));
      await tester.pumpAndSettle();
      expect(find.text('Wednesday 9 Dec'), findsNWidgets(2));
      expect(find.text('Mon 7 Dec to today'), findsNothing);
      expect(find.text('1 h 27 m'), findsOneWidget);
      // And back to today, still on the day's apps.
      await tester.tap(find.byKey(AppsSpanSwitch.keyOf(AppsSpan.week)));
      await tester.pumpAndSettle();
      await tester.tap(bar(12));
      await tester.pumpAndSettle();
      expect(find.text('Since midnight'), findsOneWidget);
    });

    testWidgets('a day without figures cannot be picked', (tester) async {
      await pump(
        tester,
        platform: FakeUsagePlatform(report: mockupReport(firstDay: DateTime(2026, 12, 10))),
      );
      await tester.tap(bar(8));
      await tester.pumpAndSettle();
      expect(find.text('3 h 12 m'), findsOneWidget);
      expect(find.text('Tuesday 8 Dec'), findsNothing);
    });

    testWidgets('a screen reader hears each day as a button', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      expect(
        tester.getSemantics(bar(9)),
        matchesSemantics(
          label: 'Wednesday 9 Dec, 4 h 50 m',
          isButton: true,
          hasTapAction: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      semantics.dispose();
    });
  });

  testWidgets('a real icon shows where Android gives one', (tester) async {
    // A 1 x 1 PNG.
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==',
    );
    await pump(tester, platform: FakeUsagePlatform(icons: {'test.video': png}));
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('without usage access it asks (W1), then W2 when still off', (tester) async {
    final usage = await pump(tester, access: false);
    expect(find.text('See your screen time'), findsOneWidget);
    await tester.tap(find.byKey(UsageAccessSheet.openKey));
    await tester.pumpAndSettle();
    expect(usage.openedUsageAccess, 1);

    await awayAndBack(tester);
    expect(find.text('Usage access is still off'), findsOneWidget);
    await tester.tap(find.byKey(UsageAccessSheet.appInfoKey));
    await tester.pumpAndSettle();
    expect(usage.openedAppInfo, 1);

    // Turned on in Settings: the sheet closes and the figures show.
    usage.access = true;
    await awayAndBack(tester);
    expect(find.byType(UsageAccessSheet), findsNothing);
    expect(find.text('3 h 12 m'), findsOneWidget);
  });

  testWidgets('closing the sheet without access goes back', (tester) async {
    await pump(tester, access: false);
    expect(find.byType(UsageAccessSheet), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenTimeScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('coming back to the sheet without having left does nothing', (tester) async {
    final usage = await pump(tester, access: false);
    await awayAndBack(tester);
    expect(find.text('See your screen time'), findsOneWidget);
    expect(usage.openedUsageAccess, 0);
  });
}
