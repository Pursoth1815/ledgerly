import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/features/app_lock/app_lock.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/review/review.dart';

import '../support/fake_device_auth.dart';
import '../support/fake_share_api.dart';
import '../support/pump_loopd_app.dart';

/// Text shared from another app, in the whole app. Made-up messages.
void main() {
  const spend = 'Rs 62.00 debited from Federal Bank A/c XX2210 to VPA malabarcorn@okaxis. UPI Ref No 633400000001';

  Future<void> account(AppDatabase database) async {
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.bank, name: 'Federal', bankCode: 'FEDBNK', last4: '2210');
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> comeBack(WidgetTester tester) async {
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
    await settle(tester);
  }

  Future<int> drafts(AppDatabase database) async => (await database.select(database.captureDrafts).get()).length;

  for (final distribution in Distribution.values) {
    testWidgets('a cold start opens the sheet filled in, and saves nothing: ${distribution.name}', (tester) async {
      final share = FakeShareApi()..text = spend;
      final database = await pumpLoopdApp(tester, share: share, distribution: distribution, seed: account);
      await settle(tester);
      expect(find.byType(PasteSheet), findsOneWidget);
      expect(find.text(spend), findsOneWidget);
      expect(find.text('Add to Review Inbox'), findsOneWidget);
      expect(await drafts(database), 0);
    });
  }

  testWidgets('coming back opens it once, and Add opens the Review Inbox', (tester) async {
    final share = FakeShareApi();
    final database = await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    expect(find.byType(PasteSheet), findsNothing);
    share.text = spend;
    await comeBack(tester);
    await comeBack(tester);
    expect(find.byType(PasteSheet), findsOneWidget);
    await tester.tap(find.text('Add to Review Inbox'));
    await settle(tester);
    expect(find.byType(PasteSheet), findsNothing);
    expect(find.byType(ReviewInboxScreen), findsOneWidget);
    expect(await drafts(database), 1);
  });

  testWidgets('while Loopd is locked the text waits, and is not taken', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final share = FakeShareApi()..text = spend;
    final device = FakeDeviceAuth()..passes = false;
    await pumpLoopdApp(
      tester,
      share: share,
      device: device,
      appLock: const AppLockSettings(enabled: true),
      seed: account,
    );
    await settle(tester);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byType(PasteSheet), findsNothing);
    expect(share.text, spend);
    device.passes = true;
    await tester.tap(find.text('Unlock'));
    await settle(tester);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(PasteSheet), findsOneWidget);
    expect(share.text, isNull);
  });

  testWidgets('Add expense myself opens the form', (tester) async {
    final share = FakeShareApi()..text = 'See you at 5';
    await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    expect(find.text('No payment found'), findsOneWidget);
    await tester.tap(find.text('Add expense myself'));
    await settle(tester);
    expect(find.byType(PasteSheet), findsNothing);
    expect(find.byType(ExpenseSheet), findsOneWidget);
  });
}
