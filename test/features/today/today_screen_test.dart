import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/backup/backup_engine.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/core/settings/theme_setting.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/today/presentation/backup_card.dart';
import 'package:loopd/features/today/presentation/providers/today_providers.dart';
import 'package:loopd/features/today/presentation/today_date.dart';
import 'package:loopd/features/today/presentation/today_screen.dart';
import 'package:loopd/features/today/presentation/week_strip.dart';
import 'package:loopd/features/wellbeing/wellbeing.dart';

import '../../support/fake_usage_platform.dart';
import '../../support/pump_loopd_app.dart';

void main() {
  test('the date reads like the mockup', () {
    expect(todayDateLabel(DateTime(2026, 11, 15)), 'Sunday, 15 November');
    expect(todayDateLabel(DateTime(2026, 1, 5)), 'Monday, 5 January');
  });

  test('a week runs Monday to Sunday, across months and years', () {
    List<int> days(DateTime date) => [for (final day in weekOf(date)) day.day];
    expect(days(DateTime(2026, 11, 15)), [9, 10, 11, 12, 13, 14, 15]);
    expect(days(DateTime(2026, 11, 30, 23, 59)), [30, 1, 2, 3, 4, 5, 6]);
    expect(days(DateTime(2027, 1, 1)), [28, 29, 30, 31, 1, 2, 3]);
    expect(weekOf(DateTime(2027, 1, 1)).map(shortWeekday).join(' '), 'Mon Tue Wed Thu Fri Sat Sun');
  });

  group('the header', () {
    late DateTime now;

    Future<void> pump(WidgetTester tester, {String name = 'Asha Kumar'}) async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      addTearDown(database.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            initialThemeModeProvider.overrideWithValue(ThemeMode.dark),
            initialProfileNameProvider.overrideWithValue(name),
          ],
          child: MaterialApp(
            theme: loopdTheme(Brightness.dark),
            home: TodayScreen(onBackUp: (_) async {}, clock: () => now),
          ),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
      await tester.pumpAndSettle();
    }

    void expectToday(String day) =>
        expect(find.descendant(of: find.byKey(WeekStrip.todayKey), matching: find.text(day)), findsOneWidget);

    testWidgets('the name is larger than Today, over this week', (tester) async {
      now = DateTime(2026, 11, 15, 9);
      await pump(tester);
      expect(find.bySemanticsLabel('Hi Asha'), findsOneWidget);
      // "Hi", the hand, then the name, all in one colour.
      final hand = find.byIcon(Icons.waving_hand_rounded);
      final title = find.ancestor(of: hand, matching: find.byType(Text));
      final text = tester.widget<Text>(title);
      expect(text.textSpan!.toPlainText(includePlaceholders: false), 'Hi  Asha');
      expect(tester.widget<Icon>(hand).color, text.style!.color);
      final name = text.style!.fontSize!;
      expect(name, greaterThan(tester.widget<Text>(find.text('Today')).style!.fontSize!));
      expect(tester.getBottomLeft(title).dy, lessThan(tester.getTopLeft(find.byType(WeekStrip)).dy));
      expect(find.text('November'), findsOneWidget);
      expectToday('15');
      expectToday('Sun');
      expect(find.bySemanticsLabel('Sunday, 15 November'), findsOneWidget);
    });

    testWidgets('it moves to the new day at midnight', (tester) async {
      now = DateTime(2026, 11, 30, 23, 59);
      await pump(tester);
      expectToday('30');
      now = DateTime(2026, 12, 1, 0, 0, 1);
      await tester.pump(const Duration(minutes: 1, seconds: 1));
      await tester.pumpAndSettle();
      expectToday('1');
      expect(find.text('December'), findsOneWidget);
    });

    testWidgets('it moves to the new day when Loopd is opened again', (tester) async {
      now = DateTime(2026, 11, 30, 9);
      await pump(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      now = DateTime(2026, 12, 1, 8);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expectToday('1');
    });

    testWidgets('a long name fits a small phone with large text', (tester) async {
      now = DateTime(2026, 11, 30, 9);
      tester.view.physicalSize = const Size(640, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, name: 'Venkatasubramaniann Kumar');
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Switch to light theme').hitTestable(), findsOneWidget);
    });
  });

  testWidgets('with nothing to show, Today is all clear', (tester) async {
    await pumpLoopdApp(tester);
    expect(find.text('Today'), findsWidgets);
    expect(find.text('All clear'), findsOneWidget);
  });

  testWidgets('the Backup nudge is the last card, after Lent to friends', (tester) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    // Made up: money lent, and a backup set up but never made.
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    final primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', last4: '2210');
    await ledger.recordLoan(person: 'Arun', amountPaise: 50000, fromAccountId: primary, occurredAt: DateTime.now());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          initialThemeModeProvider.overrideWithValue(ThemeMode.dark),
          initialProfileNameProvider.overrideWithValue('Asha Kumar'),
          todayBackupStatusProvider.overrideWith((ref) => Stream.value(const BackupStatus(isSetUp: true))),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: TodayScreen(onBackUp: (_) async {}, lending: const Text('Lent card')),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(BackupCard), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(BackupCard)).dy, greaterThan(tester.getBottomLeft(find.text('Lent card')).dy));
  });

  testWidgets('a card stays while its data is read again, so Today never blanks (owner, 19 Dec 2026)', (tester) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    // Made up: money lent.
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    final primary = await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', last4: '2210');
    await ledger.recordLoan(person: 'Arun', amountPaise: 50000, fromAccountId: primary, occurredAt: DateTime.now());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          initialThemeModeProvider.overrideWithValue(ThemeMode.dark),
          initialProfileNameProvider.overrideWithValue('Asha Kumar'),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: TodayScreen(onBackUp: (_) async {}, lending: const Text('Lent card')),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
    expect(find.text('Lent card'), findsOneWidget);
    ProviderScope.containerOf(tester.element(find.byType(TodayScreen))).invalidate(lendingReportProvider);
    await tester.pump();
    expect(find.text('Lent card'), findsOneWidget, reason: 'kept while it is read again');
    expect(find.text('All clear'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Lent card'), findsOneWidget);
  });

  testWidgets('the sun button switches to light, the moon back to dark, and it is remembered', (tester) async {
    final database = await pumpLoopdApp(tester);

    await tester.tap(find.bySemanticsLabel('Switch to light theme'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('All clear'))).brightness, Brightness.light);
    expect(await ThemeSettingStore(database).load(), ThemeMode.light);

    await tester.tap(find.bySemanticsLabel('Switch to dark theme'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('All clear'))).brightness, Brightness.dark);
    expect(await ThemeSettingStore(database).load(), ThemeMode.dark);
  });

  testWidgets('the hourglass opens Screen time (Phase 9)', (tester) async {
    await pumpLoopdApp(tester, usage: FakeUsagePlatform());
    await tester.tap(find.bySemanticsLabel('Digital Wellbeing'));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenTimeScreen), findsOneWidget);
    expect(find.text('3 h 12 m'), findsOneWidget);
  });

  testWidgets("Today's Screen time card opens Screen time (Phase 9, part 4)", (tester) async {
    await pumpLoopdApp(tester, usage: FakeUsagePlatform());
    expect(find.text('Screen time today'), findsOneWidget);
    // Not something that needs attention: All clear still shows.
    expect(find.textContaining('All clear'), findsOneWidget);
    await tester.tap(find.text('Screen time today'));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenTimeScreen), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(ScreenTimeScreen), matching: find.byIcon(Icons.arrow_back_rounded)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ScreenTimeScreen), findsNothing);
    expect(find.text('Screen time today'), findsOneWidget);
  });

  testWidgets('no Screen time card while usage access is off', (tester) async {
    await pumpLoopdApp(tester);
    expect(find.text('Screen time today'), findsNothing);
  });

  testWidgets('the hourglass is hidden where Screen time cannot be read (iOS)', (tester) async {
    await pumpLoopdApp(tester, usage: FakeUsagePlatform(available: false));
    expect(find.bySemanticsLabel('Digital Wellbeing'), findsNothing);
  });
}
