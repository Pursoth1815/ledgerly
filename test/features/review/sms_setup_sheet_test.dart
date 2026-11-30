import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/sms_scanner.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/fake_sms_api.dart';

/// The SMS setup sheet (mockup `SmsSetup.dc.html`, S1 to S4b). Messages,
/// names and digits are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final november = DateTime(2026, 11, 15, 12);

  Future<(AppDatabase, Future<SmsSetupResult?>)> pumpSetup(WidgetTester tester, FakeSmsApi api) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    final inbox = CaptureInboxEngine(database, ledger);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
          smsScannerProvider.overrideWithValue(SmsScanner(api, inbox, SmsCaptureSettingStore(database))),
        ],
        child: MaterialApp(theme: loopdTheme(Brightness.dark), home: const Scaffold()),
      ),
    );
    final result = showSmsSetupSheet(tester.element(find.byType(Scaffold)), clock: () => november);
    await tester.pumpAndSettle();
    return (database, result);
  }

  /// Bringing messages in reads the database between frames, so pump until
  /// the sheet has moved on.
  Future<void> bringIn(WidgetTester tester) async {
    await tester.tap(find.byKey(SmsSetupSheet.bringInKey));
    for (var i = 0; i < 50 && find.text('Reading…').evaluate().isNotEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('Android refuses first: the restricted-settings guide, then Try again', (tester) async {
    final api = FakeSmsApi(answers: [SmsAccess.denied, SmsAccess.granted]);
    await pumpSetup(tester, api);
    expect(find.text('Turn on SMS capture'), findsOneWidget);
    await tester.tap(find.byKey(SmsSetupSheet.allowKey));
    await tester.pumpAndSettle();
    expect(find.text('One more step'), findsOneWidget);
    expect(find.textContaining('Allow restricted settings'), findsWidgets);
    await tester.tap(find.byKey(SmsSetupSheet.appInfoKey));
    expect(api.appInfoOpened, 1);
    await tester.tap(find.byKey(SmsSetupSheet.retryKey));
    await tester.pumpAndSettle();
    expect(find.text('Bring in recent payments'), findsOneWidget);
    // The month by its name (owner, 29 Nov 2026).
    expect(find.text('November'), findsOneWidget);
    expect(find.text('1 Nov to today'), findsOneWidget);
  });

  testWidgets('this month is brought in and shown by bank; Open goes to the Review Inbox', (tester) async {
    final api = FakeSmsApi(inbox: sampleInbox());
    final (database, result) = await pumpSetup(tester, api);
    await tester.tap(find.byKey(SmsSetupSheet.allowKey));
    await tester.pumpAndSettle();
    await bringIn(tester);
    // October's payment, the OTP and nothing else is left out.
    expect(find.text('4 payments found'), findsOneWidget);
    expect(find.text('YES BANK'), findsOneWidget);
    expect(find.text('Federal Bank'), findsOneWidget);
    expect(find.text('Kiwi ••4417'), findsOneWidget);
    expect(await SmsCaptureSettingStore(database).isEnabled(), isTrue);
    await tester.tap(find.byKey(SmsSetupSheet.openKey));
    await tester.pumpAndSettle();
    final opened = await result;
    expect(opened, isNotNull);
    expect(opened!.bankCode, isNull);
  });

  testWidgets('tapping a bank opens the inbox on that bank', (tester) async {
    final api = FakeSmsApi(inbox: sampleInbox());
    final (_, result) = await pumpSetup(tester, api);
    await tester.tap(find.byKey(SmsSetupSheet.allowKey));
    await tester.pumpAndSettle();
    await bringIn(tester);
    await tester.tap(find.text('Federal Bank'));
    await tester.pumpAndSettle();
    expect((await result)!.bankCode, 'FEDBNK');
  });

  testWidgets('only new messages: nothing is read, capture is on', (tester) async {
    final api = FakeSmsApi(inbox: sampleInbox());
    final (database, result) = await pumpSetup(tester, api);
    await tester.tap(find.byKey(SmsSetupSheet.allowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Only new messages'));
    await tester.pumpAndSettle();
    await bringIn(tester);
    expect(await result, isNull);
    expect(await SmsCaptureSettingStore(database).isEnabled(), isTrue);
    final count = await database.customSelect('SELECT COUNT(*) AS n FROM capture_drafts').getSingle();
    expect(count.read<int>('n'), 0);
  });

  testWidgets('a pair counts as one in what was found', (tester) async {
    InboxSms sms(int id, String address, String body, int day) =>
        InboxSms(id: id, address: address, body: body, receivedAt: DateTime(2026, 11, day, 9).millisecondsSinceEpoch);
    final api = FakeSmsApi(
      inbox: [
        sms(1, 'AD-FEDBNK-S', 'Rs 8,450.00 debited from your A/c XX2210 via UPI to Kiwi Credit on 10-11-2026.', 10),
        sms(2, 'AX-YESBNK-S', 'Payment of INR 8,450.00 has been received on your YES BANK Credit Card X4417.', 11),
      ],
    );
    final (_, result) = await pumpSetup(tester, api);
    await tester.tap(find.byKey(SmsSetupSheet.allowKey));
    await tester.pumpAndSettle();
    await bringIn(tester);
    // Two messages, shown and counted as one.
    expect(find.text('1 payment found'), findsOneWidget);
    expect(find.text('Federal Bank'), findsNothing);
    await tester.tap(find.text('Card bill'));
    await tester.pumpAndSettle();
    expect((await result)!.bankCode, isNull);
  });
}
