import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/app/shell/more_page.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/task_reminder_setting.dart';
import 'package:loopd/core/settings/theme_setting.dart';
import 'package:loopd/design_system/components/loopd_switch.dart';
import 'package:loopd/features/accounts/accounts.dart';
import 'package:loopd/features/backup/backup.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/tasks/tasks.dart';
import 'package:loopd/features/wellbeing/wellbeing.dart';

import '../../support/fake_mail_api.dart';
import '../../support/fake_share_api.dart';
import '../../support/fake_usage_platform.dart';
import '../../support/find_toast.dart';
import '../../support/pump_loopd_app.dart';

void main() {
  Future<void> openMore(WidgetTester tester) async {
    await tester.tap(find.descendant(of: find.byType(LoopdTabBar), matching: find.text('More')));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the tiles and the settings groups', (tester) async {
    await pumpLoopdApp(tester);
    await openMore(tester);
    for (final text in ['Vault', 'Screen time', 'Money', 'Accounts and cards', 'Expense categories', 'SMS detection']) {
      expect(
        find.descendant(of: find.byType(MorePage), matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    await tester.scrollUntilVisible(find.text('Dark theme'), 200);
    for (final text in ['Reminders', 'Task reminders', 'Privacy and backup', 'Backup & restore', 'Appearance']) {
      expect(
        find.descendant(of: find.byType(MorePage), matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
  });

  testWidgets('the store build has no SMS detection row', (tester) async {
    await pumpLoopdApp(tester, distribution: Distribution.store);
    await openMore(tester);
    expect(find.text('SMS detection'), findsNothing);
  });

  testWidgets('Setup and help is the last group, and shares Loopd Tester', (tester) async {
    final share = FakeShareApi();
    await pumpLoopdApp(tester, share: share);
    await openMore(tester);
    final row = find.text('Share Loopd Tester');
    await tester.scrollUntilVisible(row, 200);
    double top(String text) =>
        tester.getTopLeft(find.descendant(of: find.byType(MorePage), matching: find.text(text))).dy;
    expect(top('Appearance'), lessThan(top('Setup and help')));
    expect(top('Setup and help'), lessThan(top('Set up Loopd')));
    expect(top('Set up Loopd'), lessThan(top('Export logs')));
    expect(top('Export logs'), lessThan(top('Share Loopd Tester')));

    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(share.testerShared, 1);

    share.hasTester = false;
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(findToast('This build has no tester app in it.'), findsOneWidget);
  });

  testWidgets('Loopd Tester finds bank SMS, but reads no Gmail and cannot share itself', (tester) async {
    await pumpLoopdApp(tester, distribution: Distribution.tester);
    await openMore(tester);
    expect(find.text('SMS detection'), findsOneWidget);
    expect(find.text('Bank emails'), findsNothing);
    await tester.scrollUntilVisible(find.text('Tester build'), 200);
    expect(find.text('Export logs'), findsOneWidget);
    expect(find.text('Share Loopd Tester'), findsNothing);
  });

  testWidgets('no Bank emails row where Gmail cannot be read', (tester) async {
    await pumpLoopdApp(tester);
    await openMore(tester);
    expect(find.text('Bank emails'), findsNothing);
  });

  testWidgets('Bank emails opens its sheet, and says On once connected', (tester) async {
    final mail = FakeMailApi();
    await pumpLoopdApp(
      tester,
      mail: mail,
      seed: (database) async {
        final ledger = LedgerEngine(database);
        await ledger.ensureDefaults();
        await ledger.addAccount(
          kind: AccountKind.creditCard,
          name: 'Kiwi',
          bankCode: 'YESBNK',
          last4: '4417',
          alertEmail: 'asha.k@example.com',
        );
      },
    );
    await openMore(tester);
    final row = find.descendant(of: find.byType(MorePage), matching: find.text('Bank emails'));
    expect(row, findsOneWidget);
    expect(find.text('Checks Gmail when Loopd starts and when you pull Today down'), findsOneWidget);
    expect(find.descendant(of: find.byType(MorePage), matching: find.text('On')), findsNothing);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(BankEmailSheet), findsOneWidget);
    await tester.tap(find.byKey(BankEmailSheet.connectKey('asha.k@example.com')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(BankEmailSheet.codeKey), 'abcdefghijklmnop');
    await tester.ensureVisible(find.byKey(BankEmailSheet.connectButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BankEmailSheet.connectButtonKey));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(BankEmailSheet.doneKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BankEmailSheet.doneKey));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(MorePage), matching: find.text('On')), findsOneWidget);
  });

  testWidgets('every switch works; SMS detection starts off, Task reminders on', (tester) async {
    await pumpLoopdApp(tester);
    await openMore(tester);
    LoopdSwitch switchFor(String label) =>
        tester.widget<LoopdSwitch>(find.byWidgetPredicate((widget) => widget is LoopdSwitch && widget.label == label));
    // SMS detection works from Phase 3; it starts off.
    expect(switchFor('SMS detection').onChanged, isNotNull);
    expect(switchFor('SMS detection').value, isFalse);
    await tester.scrollUntilVisible(find.text('Dark theme'), 200);
    expect(switchFor('Task reminders').onChanged, isNotNull);
    expect(switchFor('Task reminders').value, isTrue);
    expect(switchFor('Dark theme').onChanged, isNotNull);
  });

  testWidgets('Task reminders: the switch turns them off; the name opens its page (10g)', (tester) async {
    final database = await pumpLoopdApp(tester);
    await openMore(tester);
    // The test screen is short: bring the row to the middle, clear of the
    // floating capture button.
    await Scrollable.ensureVisible(tester.element(find.text('Task reminders', skipOffstage: false)), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(find.text('On · At the time'), findsOneWidget);

    await tester.tap(find.byWidgetPredicate((widget) => widget is LoopdSwitch && widget.label == 'Task reminders'));
    await tester.pumpAndSettle();
    expect((await TaskReminderSettingStore(database).load()).on, isFalse);
    expect(find.text('Off · tasks won’t notify you'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Open Task reminders'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskRemindersSheet), findsOneWidget);
    expect(find.text('How a reminder looks'), findsOneWidget);
  });

  testWidgets('the Dark theme switch changes the theme and remembers it', (tester) async {
    final database = await pumpLoopdApp(tester);
    await openMore(tester);
    // Scroll to the end, as a person would, so the switch is clear of the
    // floating capture button.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();

    await tester.tap(find.byWidgetPredicate((widget) => widget is LoopdSwitch && widget.label == 'Dark theme'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('Dark theme'))).brightness, Brightness.light);
    expect(await ThemeSettingStore(database).load(), ThemeMode.light);
  });

  testWidgets('the Screen time tile shows today and opens Screen time (Phase 9)', (tester) async {
    await pumpLoopdApp(tester, usage: FakeUsagePlatform());
    await openMore(tester);
    expect(find.text('3 h 12 m today'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(MorePage), matching: find.text('Screen time')));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenTimeScreen), findsOneWidget);
    // Back returns to More.
    await tester.tap(
      find.descendant(of: find.byType(ScreenTimeScreen), matching: find.byIcon(Icons.arrow_back_rounded)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ScreenTimeScreen), findsNothing);
    expect(find.byType(MorePage), findsOneWidget);
  });

  testWidgets('without usage access the tile says Tap to set up', (tester) async {
    await pumpLoopdApp(tester);
    await openMore(tester);
    expect(find.text('Tap to set up'), findsOneWidget);
  });

  testWidgets('Screen time is hidden where it cannot be read (iOS)', (tester) async {
    await pumpLoopdApp(tester, usage: FakeUsagePlatform(available: false));
    await openMore(tester);
    expect(find.descendant(of: find.byType(MorePage), matching: find.text('Screen time')), findsNothing);
  });

  testWidgets('Backup & restore opens as a sheet over the tab bar', (tester) async {
    await pumpLoopdApp(tester);
    await openMore(tester);
    // Near the top, so the row is clear of the floating capture button.
    await tester.scrollUntilVisible(find.text('Backup & restore'), 200);
    await tester.ensureVisible(find.text('Backup & restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Backup & restore'));
    await tester.pumpAndSettle();
    expect(find.byType(BackupSheet), findsOneWidget);
    expect(find.text('Backups are off'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')).hitTestable(),
      findsNothing,
      reason: 'the tab bar sits behind the sheet',
    );
    expect(find.bySemanticsLabel('Back to More'), findsNothing, reason: 'a sheet, not a page');
    // The phone's back closes it.
    await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(BackupSheet), findsNothing);
  });

  testWidgets('Expense categories opens its sheet', (tester) async {
    await pumpLoopdApp(tester);
    await openMore(tester);
    await tester.tap(find.text('Expense categories'));
    await tester.pumpAndSettle();
    expect(find.byType(CategorySheet), findsOneWidget);
    expect(find.byKey(CategorySheet.listKey), findsOneWidget, reason: 'loaded by the time it is up');
  });

  testWidgets('Accounts and cards opens as a sheet over the tab bar', (tester) async {
    await pumpLoopdApp(tester);
    await openMore(tester);
    expect(find.text('0 · 0'), findsNothing, reason: 'no count on the row (owner, 18 Nov 2026)');
    await tester.tap(find.text('Accounts and cards'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountsSheet), findsOneWidget);
    expect(find.byKey(AccountsSheet.listKey), findsOneWidget, reason: 'loaded by the time it is up');
    expect(
      find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')).hitTestable(),
      findsNothing,
      reason: 'the tab bar sits behind the sheet',
    );

    await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(AccountsSheet), findsNothing);
    await tester.tap(find.descendant(of: find.byType(LoopdTabBar), matching: find.text('Money')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(LoopdTabBar), matching: find.text('More')));
    await tester.pumpAndSettle();
    expect(find.byType(MorePage), findsOneWidget, reason: 'More comes back as More');
    expect(find.byType(AccountsSheet), findsNothing);
  });
}
