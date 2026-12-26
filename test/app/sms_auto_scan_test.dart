import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/settings/bank_mailbox_setting.dart';

import '../support/fake_mail_api.dart';
import '../support/fake_notice_api.dart';
import '../support/pump_loopd_app.dart';

void main() {
  const address = 'asha.k@example.com';

  // Owner, 13 Dec 2026: closing the notification panel fetched the bank
  // emails again. Now only the start fetches them by itself; the owner pulls
  // Today down for more.
  testWidgets('bank emails are fetched by themselves only when Loopd starts', (tester) async {
    var now = DateTime(2026, 12, 13, 10);
    final mail = FakeMailApi();
    final binding = tester.binding;
    Future<void> go(List<AppLifecycleState> states) async {
      for (final state in states) {
        binding.handleAppLifecycleStateChanged(state);
        await tester.pumpAndSettle();
      }
    }

    await pumpLoopdApp(
      tester,
      mail: mail,
      notices: FakeNoticeApi(),
      mailClock: () => now,
      seed: (database) async {
        final ledger = LedgerEngine(database);
        await ledger.ensureDefaults();
        await ledger.addAccount(
          kind: AccountKind.creditCard,
          name: 'Kiwi',
          bankCode: 'YESBNK',
          last4: '4417',
          alertEmail: address,
        );
        mail.kept.add(address);
        await BankMailboxStore(database).save(
          BankMailbox(address: address, uidValidity: mail.uidValidity, lastUid: 0, connectedAt: now, checkedAt: now),
        );
      },
    );
    expect(mail.fetches, hasLength(1), reason: 'fetched when Loopd starts');

    // The notification panel pulled down and closed, a minute later.
    now = now.add(const Duration(minutes: 1));
    await go([AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect(mail.fetches, hasLength(1), reason: 'Loopd never left the screen');

    // Home, then back to Loopd.
    now = now.add(const Duration(minutes: 1));
    await go([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(mail.fetches, hasLength(1), reason: 'coming back fetches no mail');
  });

  // Owner, 26 Dec 2026: Gmail is read before a payment is called "Not seen
  // yet", even when Loopd only comes back to the screen.
  testWidgets('a late payment reads Gmail once that day, then says Not seen yet', (tester) async {
    const address = 'asha@example.com';
    final mail = FakeMailApi();
    final today = DateTime.now();
    // Loopd was started yesterday.
    var now = DateTime(today.year, today.month, today.day - 1, 12);
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    Future<void> comeBack() async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
    }

    await pumpLoopdApp(
      tester,
      mail: mail,
      notices: FakeNoticeApi(),
      mailClock: () => now,
      seed: (database) async {
        final ledger = LedgerEngine(database);
        await ledger.ensureDefaults();
        await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', last4: '2210', alertEmail: address);
        mail.kept.add(address);
        await BankMailboxStore(database).save(
          BankMailbox(address: address, uidValidity: mail.uidValidity, lastUid: 0, connectedAt: now, checkedAt: now),
        );
        await TasksEngine(database).add(
          TaskInput(
            title: 'Skytel recharge',
            due: DateTime(today.year, today.month, today.day - 1),
            amountPaise: 85900,
          ),
        );
      },
    );
    expect(mail.fetches, hasLength(1));
    expect(find.textContaining('Not seen yet'), findsNothing, reason: 'Gmail was read yesterday, not today');
    expect(find.text('Skytel recharge'), findsOneWidget);

    now = today;
    await comeBack();
    expect(mail.fetches, hasLength(2));
    expect(find.textContaining('Not seen yet'), findsOneWidget);

    now = now.add(const Duration(minutes: 5));
    await comeBack();
    expect(mail.fetches, hasLength(2), reason: 'once a day');
  });
}
