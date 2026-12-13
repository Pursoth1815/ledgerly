import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/bank_mailbox_setting.dart';
import 'package:loopd/design_system/components/loopd_pull_to_check.dart';
import 'package:loopd/features/today/today.dart';

import '../../support/fake_mail_api.dart';
import '../../support/fake_notice_api.dart';
import '../../support/pump_loopd_app.dart';

/// Pull Today down to check the bank emails (owner, 13 Dec 2026: option H of
/// round 38, `PullRefresh.dc.html`).
void main() {
  const address = 'asha.k@example.com';

  Future<FakeMailApi> pump(WidgetTester tester, {bool connected = true}) async {
    final mail = FakeMailApi();
    await pumpLoopdApp(
      tester,
      mail: mail,
      notices: FakeNoticeApi(),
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
        if (!connected) return;
        mail.kept.add(address);
        final at = DateTime(2026, 12, 13, 9, 12);
        await BankMailboxStore(database).save(
          BankMailbox(address: address, uidValidity: mail.uidValidity, lastUid: 0, connectedAt: at, checkedAt: at),
        );
      },
    );
    return mail;
  }

  Finder page() => find.descendant(of: find.byType(TodayScreen), matching: find.byType(Scrollable)).first;

  testWidgets('pulled far enough, it checks the bank emails and says what came', (tester) async {
    final mail = await pump(tester);
    expect(mail.fetches, hasLength(1), reason: 'the check when Loopd starts');

    final gesture = await tester.startGesture(tester.getCenter(page()));
    await gesture.moveBy(const Offset(0, 40));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(find.text('Pull to check bank emails'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
    }
    expect(find.text('Let go to check'), findsOneWidget);
    expect(find.text('1 mailbox'), findsOneWidget);
    await gesture.up();
    await tester.pump();
    expect(find.text('Reading bank emails…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('No new bank emails'), findsOneWidget);
    expect(mail.fetches, hasLength(2), reason: 'the pull checked, with no 30 s wait');

    await tester.pump(LoopdPullToCheck.answerFor);
    await tester.pumpAndSettle();
    expect(find.text('No new bank emails'), findsNothing, reason: 'the page went back up');
  });

  testWidgets('a short pull checks nothing', (tester) async {
    final mail = await pump(tester);
    await tester.drag(page(), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(mail.fetches, hasLength(1));
    expect(find.text('Reading bank emails…'), findsNothing);
  });

  testWidgets('with no Gmail connected, the pull says where to set it up and checks nothing', (tester) async {
    final mail = await pump(tester, connected: false);
    final gesture = await tester.startGesture(tester.getCenter(page()));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
    }
    expect(find.text('Gmail isn’t connected'), findsOneWidget);
    expect(find.text('Set it up in More › Bank emails'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(mail.fetches, isEmpty);
  });
}
