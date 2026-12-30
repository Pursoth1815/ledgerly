@Tags(['golden'])
library;

import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/capture/capture.dart';
import 'package:loopd/features/capture/presentation/providers/capture_providers.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for the capture sheet with a line typed (mockups 12 to
/// 12e), in both themes (Mac only), on Tue 17 Nov 2026 as in the mockups,
/// with made-up accounts, friends, a ticket, tasks and copied text.
void main() {
  setUpAll(loadGoldenFonts);
  final now = DateTime(2026, 11, 17, 10);

  Future<void> pumpTyped(WidgetTester tester, String line, Brightness brightness) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    await tester.runAsync(() async {
      final ledger = LedgerEngine(database);
      await ledger.ensureDefaults();
      final federal = await ledger.addAccount(
        kind: AccountKind.bank,
        name: 'Federal Primary',
        bankName: 'Federal Bank',
        last4: '208',
        makeDefault: true,
      );
      await ledger.addAccount(kind: AccountKind.bank, name: 'HDFC Savings', bankName: 'HDFC Bank', last4: '6603');
      final kiwi = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: 'Kiwi card',
        bankName: 'YES Bank',
        last4: '7781',
        billDueDay: 22,
      );
      await ledger.recordLoan(
        person: 'Arun',
        amountPaise: 350000,
        fromAccountId: federal,
        occurredAt: DateTime(2026, 11, 2),
      );
      for (final (person, rupees) in [('Karthik', 2000), ('Divya', 700)]) {
        await ledger.recordLoan(
          person: person,
          amountPaise: rupees * 100,
          fromAccountId: federal,
          occurredAt: DateTime(2026, 11, 4),
        );
      }
      await ledger.recordExpense(
        amountPaise: 1424000,
        method: PaymentMethod.creditCard,
        fundingAccountId: kiwi,
        categoryId: 'category-shopping',
        occurredAt: DateTime(2026, 11, 5),
      );
      final tasks = TasksEngine(database);
      await tasks.add(TaskInput(title: 'Call electrician', due: DateTime(2026, 11, 17), minute: 18 * 60));
      await tasks.add(TaskInput(title: 'Renew insurance', due: DateTime(2026, 11, 21)));
      await TravelEngine(database).add(
        TripInput(
          kind: TripKind.train,
          planned: false,
          from: 'MS',
          to: 'TPJ',
          date: DateTime(2026, 11, 19),
          departMinute: 23 * 60 + 30,
          number: '12653',
          coach: 'S7',
          seat: '80',
          berth: 'UB',
        ),
      );
    });
    // A made-up packing list copied in another app, for the text tools.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? {'text': 'Tickets\nPhone charger\nSnacks for the train\nPhone charger\nTowel'}
          : null,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(const AppConfig(distribution: Distribution.personal)),
          appDatabaseProvider.overrideWithValue(database),
          captureClockProvider.overrideWithValue(() => now),
          decideRandomProvider.overrideWithValue(Random(1)),
          cardBillsProvider.overrideWithValue(
            CardBills(LedgerEngine(database), CaptureInboxEngine(database, LedgerEngine(database)), clock: () => now),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showCaptureSheet(context, onPaste: () {}, onDraft: (_) {}),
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
    await tester.enterText(find.byType(TextField), line);
    await tester.pumpAndSettle();
    // The keyboard's cursor blinks; the picture is taken without focus.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;
    for (final (state, line) in [
      ('expense', 'spent 250 on lunch hdfc upi'),
      ('repay', 'Arun paid 2000'),
      ('owed', 'who owes me'),
      ('summary', 'week ahead'),
      ('tool', 'remove repeats'),
      ('words', 'count words'),
      ('unknown', 'blue sky please'),
      ('choices', 'dosa, biryani or idli'),
    ]) {
      testWidgets('Capture sheet, $state, $name', (tester) async {
        await pumpTyped(tester, line, brightness);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/capture_${state}_$name.png'));
      });
    }

    testWidgets('Capture sheet, picked, $name', (tester) async {
      await pumpTyped(tester, 'dosa, biryani or idli', brightness);
      await tester.tap(find.text('Pick one'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/capture_picked_$name.png'));
    });
  }
}
