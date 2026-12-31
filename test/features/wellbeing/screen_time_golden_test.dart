@Tags(['golden'])
library;

import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/platform_api.g.dart' show UsageReport;
import 'package:loopd/core/platform/usage_platform.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/wellbeing/presentation/providers/screen_time_providers.dart';
import 'package:loopd/features/wellbeing/presentation/screen_time_parts.dart';
import 'package:loopd/features/wellbeing/wellbeing.dart';

import '../../support/fake_usage_platform.dart';
import '../../support/golden_fonts.dart';

/// Visual tests for Screen time (mockup 11, round 34: W1 to W4), in both
/// themes (Mac only). Made-up apps and figures, as in the mockups; now is
/// Saturday 12 Dec 2026, 23:30. App icons are letters here: the phone shows
/// the apps' own.
void main() {
  setUpAll(loadGoldenFonts);

  Future<void> pump(
    WidgetTester tester,
    Brightness brightness, {
    FakeUsagePlatform? platform,
    double height = 1400,
    Widget home = const ScreenTimeScreen(),
  }) async {
    tester.view.physicalSize = Size(1080, height * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          usagePlatformProvider.overrideWithValue(platform ?? FakeUsagePlatform()),
          screenTimeClockProvider.overrideWithValue(() => mockupNow),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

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

  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets('11, Screen time, $name', (tester) async {
      await pump(tester, brightness);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/screen_time_$name.png'));
    });

    testWidgets('11, Screen time while it loads, $name', (tester) async {
      await pump(tester, brightness, platform: _ReadingPlatform());
      expect(find.byKey(ScreenTimeScreen.loadingKey), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/screen_time_loading_$name.png'));
    });

    testWidgets('W1, allow usage access, $name', (tester) async {
      await pump(tester, brightness, platform: FakeUsagePlatform(access: false), height: 844);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/usage_access_$name.png'));
    });

    testWidgets('W2, usage access still off, $name', (tester) async {
      await pump(tester, brightness, platform: FakeUsagePlatform(access: false), height: 844);
      await tester.tap(find.byKey(UsageAccessSheet.openKey));
      await awayAndBack(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/usage_access_off_$name.png'));
    });

    testWidgets('W3, the first days, $name', (tester) async {
      await pump(
        tester,
        brightness,
        platform: FakeUsagePlatform(report: mockupReport(firstDay: DateTime(2026, 12, 10))),
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/screen_time_first_days_$name.png'));
    });

    testWidgets('W4, most used this week, $name', (tester) async {
      await pump(tester, brightness);
      await tester.tap(find.byKey(AppsSpanSwitch.keyOf(AppsSpan.week)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/screen_time_week_$name.png'));
    });

    testWidgets("1, Today's Screen time card, $name", (tester) async {
      await pump(
        tester,
        brightness,
        height: 300,
        // Today's margins.
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [ScreenTimeTodayCard(onOpen: (_) {})],
          ),
        ),
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/screen_time_today_card_$name.png'));
    });

    testWidgets('W5, a day picked, $name', (tester) async {
      await pump(tester, brightness);
      await tester.tap(find.byKey(WeekPanel.barKeyOf(DateTime(2026, 12, 9))));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/screen_time_day_$name.png'));
    });
  }
}

/// Its figures never come.
class _ReadingPlatform extends FakeUsagePlatform {
  @override
  Future<UsageReport> read(int days) => Completer<UsageReport>().future;
}
