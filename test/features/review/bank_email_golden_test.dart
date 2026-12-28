@Tags(['golden'])
library;

import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bank_mailboxes.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/bank_mailbox_setting.dart';
import 'package:loopd/core/shows/shows_engine.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/fake_mail_api.dart';
import '../../support/golden_fonts.dart';

/// Visual tests for the Bank emails sheet, E7 to E11 (mockup
/// `EmailSetup.dc.html`), in both themes (Mac only). Every address, card
/// and digit is made up.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final at = DateTime(2026, 12, 9, 10, 4);
  const address = 'asha.k@example.com';
  const code = 'abcdefghijklmnop';

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  /// Each screen: whether the mailbox is connected first, then what to do.
  final screens = <String, (bool, Future<void> Function(WidgetTester))>{
    'start': (false, (_) async {}),
    'connect': (
      false,
      (tester) async {
        await tap(tester, find.byKey(BankEmailSheet.connectKey(address)));
        await tester.enterText(find.byKey(BankEmailSheet.codeKey), 'abcd efgh ijkl');
        await tester.pumpAndSettle();
      },
    ),
    'wrong': (
      false,
      (tester) async {
        await tap(tester, find.byKey(BankEmailSheet.connectKey(address)));
        await tester.enterText(find.byKey(BankEmailSheet.codeKey), 'wxyz wxyz wxyz wxyz');
        await tap(tester, find.byKey(BankEmailSheet.connectButtonKey));
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      },
    ),
    'on': (true, (_) async {}),
    'mailbox': (true, (tester) => tap(tester, find.byKey(BankEmailSheet.mailboxKey(address)))),
  };

  for (final brightness in Brightness.values) {
    for (final MapEntry(key: name, value: (connected, steps)) in screens.entries) {
      testWidgets('Bank emails, $name, ${brightness.name}', (tester) async {
        final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
        addTearDown(database.close);
        final ledger = LedgerEngine(database, clock: () => at);
        final inbox = CaptureInboxEngine(database, ledger, clock: () => at);
        final api = FakeMailApi();
        late final BankMailboxes mailboxes;
        await tester.runAsync(() async {
          mailboxes = BankMailboxes(
            api,
            BankMailboxStore(database),
            inbox,
            ledger,
            ShowsEngine(database, clock: () => at),
            clock: () => at,
          );
          await ledger.ensureDefaults();
          await ledger.addAccount(
            kind: AccountKind.creditCard,
            name: 'Kiwi',
            bankCode: 'YESBNK',
            last4: '4417',
            alertEmail: address,
          );
          await ledger.addAccount(
            kind: AccountKind.bank,
            name: 'Salary',
            bankCode: 'HDFCBK',
            last4: '5520',
            alertEmail: address,
          );
          await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
          if (connected) await mailboxes.connect(address, code);
        });
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(database),
              ledgerEngineProvider.overrideWithValue(ledger),
              captureInboxEngineProvider.overrideWithValue(inbox),
              bankMailboxesProvider.overrideWithValue(mailboxes),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: loopdTheme(brightness),
              home: const Scaffold(),
            ),
          ),
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
        });
        unawaited(
          showBankEmailSheet(tester.element(find.byType(Scaffold)), clock: () => at.add(const Duration(minutes: 2))),
        );
        await settle(tester);
        await steps(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/bank_email_${name}_${brightness.name}.png'),
        );
      });
    }
  }
}
