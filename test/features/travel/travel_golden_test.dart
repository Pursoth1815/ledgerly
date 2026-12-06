@Tags(['golden'])
library;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/travel/travel.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for Travel (mockups 6, T1 to T3), in both themes (Mac only),
/// and on a small phone with large text. Everything is made up, as in the
/// mockups.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 10);

  late TravelEngine travel;
  late String plannedId;

  Future<void> pump(
    WidgetTester tester,
    Widget Function() home, {
    Brightness brightness = Brightness.dark,
    bool small = false,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    travel = TravelEngine(database, clock: () => now);
    await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60 + 30,
        number: '12653',
        travelClass: 'SL',
        coach: 'S7',
        seat: '80',
        reference: '4100000001',
      ),
    );
    await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60 + 30,
        number: '700A',
        operator: 'TNSTC',
        seat: '14',
      ),
    );
    plannedId = await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: true,
        from: 'MAS',
        to: 'CBE',
        date: DateTime(2026, 11, 27),
        quota: TripQuota.tatkal,
        tatkalClass: TatkalClass.nonAc,
      ),
    );
    await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Chennai',
        to: 'Trichy',
        date: DateTime(2026, 11, 9),
        departMinute: 22 * 60,
        number: '700A',
        operator: 'TNSTC',
      ),
    );
    await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MAS',
        to: 'SBC',
        date: DateTime(2026, 11, 8),
        departMinute: 6 * 60,
        number: '12675',
        travelClass: '3E',
        coach: 'M2',
        seat: '40',
      ),
    );
    if (small) {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    } else {
      tester.view.physicalSize = const Size(1100, 2340);
      tester.view.devicePixelRatio = 2.75;
    }
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), travelEngineProvider.overrideWithValue(travel)],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: home()),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
  }

  Widget list() => TravelScreen(clock: () => now);
  Widget planned() => PlannedTripPage(tripId: plannedId, clock: () => now);
  BuildContext page(WidgetTester tester) => tester.element(find.byType(Scaffold).first);

  Future<void> showSheet(WidgetTester tester, {Trip? trip}) async {
    showTripSheet(page(tester), trip: trip, clock: () => now).ignore();
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;
    Future<void> matches(String screen) =>
        expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${screen}_$name.png'));

    testWidgets('6, Travel, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await matches('travel');
    });

    testWidgets('6, an earlier trip swiped open for Delete, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await tester.drag(find.text('Chennai → Trichy'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      await matches('travel_swiped');
    });

    testWidgets('T1, Add trip, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showSheet(tester);
      await tester.enterText(find.byKey(TripSheet.fromKey), 'MS');
      await tester.enterText(find.byKey(TripSheet.toKey), 'TPJ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await matches('trip_sheet');
    });

    testWidgets('T2, Plan a trip, Tatkal Non-AC, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showSheet(tester, trip: await tester.runAsync<Trip?>(() => travel.trip(plannedId)));
      await matches('trip_sheet_planned');
    });

    testWidgets('T3, a planned trip, $name', (tester) async {
      await pump(tester, planned, brightness: brightness);
      await matches('planned_trip');
    });
  }

  testWidgets('6 and T2 on a small phone with large text', (tester) async {
    await pump(tester, list, small: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/travel_small.png'));
    await showSheet(tester, trip: await tester.runAsync<Trip?>(() => travel.trip(plannedId)));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/trip_sheet_planned_small.png'));
  });
}
