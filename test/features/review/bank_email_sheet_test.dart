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
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/bank_mailbox_setting.dart';
import 'package:loopd/core/shows/shows_engine.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/fake_mail_api.dart';

/// The Bank emails sheet (mockup `EmailSetup.dc.html`, E7 to E11). Every
/// address, card and digit is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final at = DateTime(2026, 12, 9, 10, 4);
  const address = 'asha.k@example.com';
  const code = 'abcdefghijklmnop';
  const yesEmail =
      'INR 185.00 has been spent on your YES BANK Credit Card ending with 4417 at UPI_LAKE MESS on '
      '09-12-2026 at 10:02:45 am. Avl Bal INR 1,23,456.00.';

  Future<(FakeMailApi, BankMailboxes, Future<BankEmailResult?>)> pumpSheet(
    WidgetTester tester, {
    Future<void> Function(BankMailboxes mailboxes, FakeMailApi api)? before,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => at);
    final inbox = CaptureInboxEngine(database, ledger, clock: () => at);
    final api = FakeMailApi();
    late final BankMailboxes mailboxes;
    await tester.runAsync(() async {
      // Built here, so its check queue runs outside the test's fake time.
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
      await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
      await before?.call(mailboxes, api);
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
        child: MaterialApp(theme: loopdTheme(Brightness.dark), home: const Scaffold()),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    final result = showBankEmailSheet(tester.element(find.byType(Scaffold)), clock: () => at);
    await settle(tester);
    return (api, mailboxes, result);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('E7: each alert email with Connect, and the accounts without one', (tester) async {
    final (_, _, result) = await pumpSheet(tester);
    expect(find.text('Bank emails'), findsOneWidget);
    expect(find.text('Read-only'), findsOneWidget);
    expect(find.text(address), findsOneWidget);
    expect(find.text('Not connected · Kiwi ••4417'), findsOneWidget);
    expect(find.byKey(BankEmailSheet.connectKey(address)), findsOneWidget);
    expect(find.text('1 has no alert email'), findsOneWidget);
    expect(find.byKey(BankEmailSheet.checkNowKey), findsNothing);

    await tap(tester, find.byKey(BankEmailSheet.missingKey));
    expect(await result, BankEmailResult.openAccounts);
  });

  testWidgets('E8 and E9: Connect waits for 16 letters, says why Gmail refused, then connects', (tester) async {
    final (api, _, _) = await pumpSheet(tester);
    await tap(tester, find.byKey(BankEmailSheet.connectKey(address)));
    expect(find.text('Connect Gmail'), findsOneWidget);

    await tap(tester, find.byKey(BankEmailSheet.googleKey));
    expect(api.opened, 1);

    await tester.enterText(find.byKey(BankEmailSheet.codeKey), 'abcd efgh');
    await tap(tester, find.byKey(BankEmailSheet.connectButtonKey));
    expect(api.connects, 0);

    await tester.enterText(find.byKey(BankEmailSheet.codeKey), 'wxyz wxyz wxyz wxyz');
    await tap(tester, find.byKey(BankEmailSheet.connectButtonKey));
    expect(api.connects, 1);
    expect(find.textContaining('Gmail didn’t accept this app password.'), findsOneWidget);

    // The same code again is not sent.
    await tap(tester, find.byKey(BankEmailSheet.connectButtonKey));
    expect(api.connects, 1);

    await tester.enterText(find.byKey(BankEmailSheet.codeKey), 'abcd efgh ijkl mnop');
    await tap(tester, find.byKey(BankEmailSheet.connectButtonKey));
    expect(api.connects, 2);
    expect(api.kept, {address});
    expect(find.text('Bank emails are on'), findsOneWidget);
    expect(find.text('Checked just now · Kiwi ••4417'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('E8: an account that cannot use app passwords, and no internet', (tester) async {
    final (api, _, _) = await pumpSheet(tester);
    await tap(tester, find.byKey(BankEmailSheet.connectKey(address)));
    api.problem = MailProblem.notAllowed;
    await tester.enterText(find.byKey(BankEmailSheet.codeKey), code);
    await tap(tester, find.byKey(BankEmailSheet.connectButtonKey));
    expect(find.textContaining('This account can’t use app passwords.'), findsOneWidget);

    api.problem = MailProblem.offline;
    await tester.enterText(find.byKey(BankEmailSheet.codeKey), 'abcdefghijklmnoq');
    await tap(tester, find.byKey(BankEmailSheet.connectButtonKey));
    expect(find.textContaining('No internet.'), findsOneWidget);
  });

  testWidgets('E10: Check now brings a new bank email in', (tester) async {
    final (api, _, _) = await pumpSheet(tester, before: (mailboxes, _) => mailboxes.connect(address, code));
    expect(find.text('Bank emails are on'), findsOneWidget);
    api.receive(1, yesEmail, at);
    await tap(tester, find.byKey(BankEmailSheet.checkNowKey));
    expect(find.text('1 new card in the Review Inbox'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tap(tester, find.byKey(BankEmailSheet.checkNowKey));
    expect(find.text('No new bank emails'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('E10: a refused app password asks to Reconnect', (tester) async {
    final (_, _, _) = await pumpSheet(
      tester,
      before: (mailboxes, api) async {
        await mailboxes.connect(address, code);
        api.problem = MailProblem.wrongPassword;
        await mailboxes.checkAll();
      },
    );
    expect(find.text('App password stopped working · Kiwi ••4417'), findsOneWidget);
    await tap(tester, find.byKey(BankEmailSheet.connectKey(address)));
    expect(find.text('Connect Gmail'), findsOneWidget);

    // Android's back returns to the list, and only then closes the sheet.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Bank emails are on'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(BankEmailSheet), findsNothing);
  });

  testWidgets('E11: one mailbox, then Disconnect', (tester) async {
    final (api, _, _) = await pumpSheet(tester, before: (mailboxes, _) => mailboxes.connect(address, code));
    await tap(tester, find.byKey(BankEmailSheet.mailboxKey(address)));
    expect(find.text('Connected on 9 Dec 2026'), findsOneWidget);
    expect(find.text('Kiwi ••4417'), findsOneWidget);

    await tap(tester, find.byKey(BankEmailSheet.disconnectKey));
    expect(api.kept, isEmpty);
    expect(find.text('Bank emails'), findsOneWidget);
    expect(find.text('Not connected · Kiwi ••4417'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}

/// The sheet reads the database between frames: pump until it is quiet.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}
