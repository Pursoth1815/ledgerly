import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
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

/// The bank email sheet (mockup `EmailSetup.dc.html`, E1 to E5). Names,
/// addresses and digits are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<({BankEmailSettingStore settings, Future<BankEmailSetupResult?> result})> pumpSheet(
    WidgetTester tester,
    FakeMailApi api, {
    BankEmailStep start = BankEmailStep.allow,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankCode: 'YESBNK',
      last4: '4417',
      alertEmail: 'asha.k@example.com',
    );
    await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankCode: 'FEDBNK', last4: '8124');
    final inbox = CaptureInboxEngine(database, ledger);
    final settings = BankEmailSettingStore(database);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
          bankEmailReaderProvider.overrideWithValue(BankEmailReader(api, inbox, ledger, settings, sleep: (_) async {})),
        ],
        child: MaterialApp(theme: loopdTheme(Brightness.dark), home: const Scaffold()),
      ),
    );
    final result = showBankEmailSetupSheet(tester.element(find.byType(Scaffold)), start: start);
    await tester.pumpAndSettle();
    return (settings: settings, result: result);
  }

  /// The owner comes back from Android's settings.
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

  testWidgets('Allow opens Notification access; Android blocks it, so the restricted-settings guide', (tester) async {
    final api = FakeMailApi()..access = MailAccess.denied;
    await pumpSheet(tester, api);
    expect(find.text('Read bank emails'), findsOneWidget);
    await tester.tap(find.byKey(BankEmailSetupSheet.allowKey));
    await tester.pumpAndSettle();
    expect(api.settingsOpened, 1);
    await comeBack(tester);
    expect(find.text('One more step'), findsOneWidget);
    await tester.tap(find.byKey(BankEmailSetupSheet.appInfoKey));
    expect(api.appInfoOpened, 1);
    api.access = MailAccess.granted;
    await comeBack(tester);
    expect(find.text('Turn on Gmail notifications'), findsOneWidget);
    expect(find.text('asha.k@example.com'), findsOneWidget);
  });

  testWidgets('access already on goes straight to the Gmail step; Done turns bank emails on', (tester) async {
    final api = FakeMailApi();
    final sheet = await pumpSheet(tester, api);
    await tester.tap(find.byKey(BankEmailSetupSheet.allowKey));
    await tester.pumpAndSettle();
    expect(api.settingsOpened, 0);
    expect(find.text('Turn on Gmail notifications'), findsOneWidget);
    await tester.tap(find.byKey(BankEmailSetupSheet.openGmailKey));
    expect(api.mailOpened, 1);
    await tester.tap(find.byKey(BankEmailSetupSheet.gmailDoneKey));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('Bank emails are on'), findsOneWidget);
    expect(await tester.runAsync(sheet.settings.isEnabled), isTrue);
  });

  testWidgets('on: the saved addresses and who uses them, and what has none opens Accounts and cards', (tester) async {
    final sheet = await pumpSheet(tester, FakeMailApi(), start: BankEmailStep.on);
    expect(find.text('Bank emails are on'), findsOneWidget);
    expect(find.text('asha.k@example.com'), findsOneWidget);
    expect(find.text('Kiwi ••4417'), findsOneWidget);
    expect(find.text('1 has no alert email'), findsOneWidget);
    expect(find.text('Savings ••8124'), findsOneWidget);
    await tester.tap(find.byKey(BankEmailSetupSheet.missingKey));
    await tester.pumpAndSettle();
    expect(await sheet.result, BankEmailSetupResult.openAccounts);
  });

  testWidgets('paused: Open settings, and Paste an email opens the paste sheet', (tester) async {
    final api = FakeMailApi();
    final sheet = await pumpSheet(tester, api, start: BankEmailStep.paused);
    expect(find.text('Bank emails are paused'), findsOneWidget);
    await tester.tap(find.byKey(BankEmailSetupSheet.settingsKey));
    expect(api.settingsOpened, 1);
    await tester.tap(find.byKey(BankEmailSetupSheet.pasteKey));
    await tester.pumpAndSettle();
    expect(await sheet.result, BankEmailSetupResult.paste);
  });
}
