import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/platform/usage_platform.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/wellbeing/presentation/providers/screen_time_providers.dart';
import 'package:loopd/features/wellbeing/wellbeing.dart';

import '../../support/fake_usage_platform.dart';

/// Today's Screen time card (mockup 1): the total and the top three apps,
/// shown only when it has something to say.
void main() {
  Future<List<BuildContext>> pump(WidgetTester tester, FakeUsagePlatform usage) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final opened = <BuildContext>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          usagePlatformProvider.overrideWithValue(usage),
          screenTimeClockProvider.overrideWithValue(() => mockupNow),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: Scaffold(
            body: ListView(children: [ScreenTimeTodayCard(onOpen: opened.add)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets("shows today's total and the three most-used apps", (tester) async {
    final opened = await pump(tester, FakeUsagePlatform());
    expect(find.text('Screen time today'), findsOneWidget);
    expect(find.text('3 h 12 m'), findsOneWidget);
    // Android's names, most used first; the fourth is left out.
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('Chrome'), findsNothing);
    expect(tester.getTopLeft(find.text('YouTube')).dy, lessThan(tester.getTopLeft(find.text('WhatsApp')).dy));

    await tester.tap(find.text('Screen time today'));
    expect(opened, hasLength(1));
  });

  testWidgets('a screen reader hears the total and the apps', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, FakeUsagePlatform());
    expect(
      find.bySemanticsLabel('Screen time today, 3 h 12 m. YouTube 57 m, WhatsApp 46 m, Instagram 30 m'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('hidden while usage access is off', (tester) async {
    await pump(tester, FakeUsagePlatform(access: false));
    expect(find.text('Screen time today'), findsNothing);
  });

  testWidgets('hidden on iOS', (tester) async {
    final usage = FakeUsagePlatform(available: false);
    await pump(tester, usage);
    expect(find.text('Screen time today'), findsNothing);
    expect(usage.reads, 0);
  });

  testWidgets('hidden until an app was used for a minute today', (tester) async {
    final report = mockupReport();
    final today = report.days.last;
    report.days[report.days.length - 1] = UsageDayReport(
      dayStart: today.dayStart,
      hourMillis: List.filled(24, 0)..[0] = 50000,
      unlocks: 1,
      apps: [UsageAppDay(packageName: 'test.chat', millis: 50000, opens: 1)],
    );
    await pump(tester, FakeUsagePlatform(report: report));
    expect(find.text('Screen time today'), findsNothing);
  });
}
