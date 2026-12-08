@Tags(['golden'])
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bank_emails.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/bank_email_setting.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/fake_mail_api.dart';
import '../../support/golden_fonts.dart';

/// Visual tests for the bank email sheet, E1 to E5, in both themes (Mac
/// only). The mockup's made-up names and addresses.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<FakeMailApi> pumpSheet(
    WidgetTester tester,
    Brightness brightness, {
    BankEmailStep start = BankEmailStep.allow,
    MailAccess access = MailAccess.granted,
    Size size = const Size(1080, 2340),
    double textScale = 1,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    for (final (kind, name, code, last4, email) in const [
      (AccountKind.creditCard, 'Kiwi card', 'YESBNK', '4417', 'asha.k@example.com'),
      (AccountKind.bank, 'Primary', 'FEDBNK', '2210', 'asha.k@example.com'),
      (AccountKind.bank, 'Salary', 'HDFCBK', '5520', 'asha.work@example.com'),
      (AccountKind.bank, 'Savings', 'SBIINB', '8124', null),
      (AccountKind.creditCard, 'Swiggy card', 'HDFCBK', '2290', null),
    ]) {
      await ledger.addAccount(kind: kind, name: name, bankCode: code, last4: last4, alertEmail: email);
    }
    final inbox = CaptureInboxEngine(database, ledger);
    final api = FakeMailApi()..access = access;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
          bankEmailReaderProvider.overrideWithValue(
            BankEmailReader(api, inbox, ledger, BankEmailSettingStore(database), sleep: (_) async {}),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showBankEmailSetupSheet(context, start: start),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return api;
  }

  Future<void> comeBack(WidgetTester tester) async {
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }

  Future<void> snap(String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/bank_email_$name.png'));

  for (final brightness in Brightness.values) {
    final theme = brightness.name;

    testWidgets('E1 allow, $theme', (tester) async {
      await pumpSheet(tester, brightness);
      await snap('allow_$theme');
    });

    testWidgets('E2 blocked, $theme', (tester) async {
      await pumpSheet(tester, brightness, access: MailAccess.denied);
      await tester.tap(find.byKey(BankEmailSetupSheet.allowKey));
      await tester.pumpAndSettle();
      await comeBack(tester);
      await snap('blocked_$theme');
    });

    testWidgets('E3 Gmail, $theme', (tester) async {
      await pumpSheet(tester, brightness);
      await tester.tap(find.byKey(BankEmailSetupSheet.allowKey));
      await tester.pumpAndSettle();
      await snap('gmail_$theme');
    });

    testWidgets('E4 on, $theme', (tester) async {
      await pumpSheet(tester, brightness, start: BankEmailStep.on);
      await snap('on_$theme');
    });

    testWidgets('E5 paused, $theme', (tester) async {
      await pumpSheet(tester, brightness, start: BankEmailStep.paused);
      await snap('paused_$theme');
    });
  }

  testWidgets('E3 on a small phone with large text', (tester) async {
    await pumpSheet(tester, Brightness.dark, size: const Size(720, 1520), textScale: 1.3);
    await tester.tap(find.byKey(BankEmailSetupSheet.allowKey));
    await tester.pumpAndSettle();
    await snap('gmail_small');
  });
}
