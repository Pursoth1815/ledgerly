import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/features/app_lock/app_lock.dart';
import 'package:loopd/features/capture/capture.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/notes/notes.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/tasks/tasks.dart';

import '../support/fake_device_auth.dart';
import '../support/fake_share_api.dart';
import '../support/pump_loopd_app.dart';

/// Text shared from another app, or selected with "Save to Loopd", in the
/// whole app: Save to Loopd (8c) first. Made-up messages.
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

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(SaveToLoopdSheet), matching: find.text(label)));
    await settle(tester);
  }

  for (final distribution in Distribution.values) {
    testWidgets('a cold start asks what it is, with the payment found first, and saves nothing: '
        '${distribution.name}', (tester) async {
      final share = FakeShareApi()..text = spend;
      final database = await pumpLoopdApp(tester, share: share, distribution: distribution, seed: account);
      await settle(tester);
      expect(find.byType(SaveToLoopdSheet), findsOneWidget);
      expect(find.text('Shared from another app'), findsOneWidget);
      expect(find.text(spend), findsOneWidget);
      expect(find.textContaining('Payment found · ₹62'), findsOneWidget);
      final bank = tester.getTopLeft(find.text('Bank message')).dy;
      expect(bank, lessThan(tester.getTopLeft(find.text('Note')).dy), reason: 'Bank message comes first');
      await choose(tester, 'Bank message');
      expect(find.byType(PasteSheet), findsOneWidget);
      expect(find.text('Add to Review Inbox'), findsOneWidget);
      expect(await drafts(database), 0);
    });
  }

  testWidgets('coming back opens it once, and Add opens the Review Inbox', (tester) async {
    final share = FakeShareApi();
    final database = await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    expect(find.byType(SaveToLoopdSheet), findsNothing);
    share.text = spend;
    await comeBack(tester);
    await comeBack(tester);
    expect(find.byType(SaveToLoopdSheet), findsOneWidget);
    await choose(tester, 'Bank message');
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
    expect(find.byType(SaveToLoopdSheet), findsNothing);
    expect(share.text, spend);
    device.passes = true;
    await tester.tap(find.text('Unlock'));
    await settle(tester);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(SaveToLoopdSheet), findsOneWidget);
    expect(share.text, isNull);
  });

  testWidgets('Add expense in the icon menu opens the empty form once, and waits for App lock', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final share = FakeShareApi()..addExpense = true;
    final device = FakeDeviceAuth()..passes = false;
    await pumpLoopdApp(
      tester,
      share: share,
      device: device,
      appLock: const AppLockSettings(enabled: true),
      seed: account,
    );
    await settle(tester);
    expect(find.byType(ExpenseSheet), findsNothing);
    expect(share.addExpense, isTrue);
    device.passes = true;
    await tester.tap(find.text('Unlock'));
    await settle(tester);
    expect(find.byType(ExpenseSheet), findsOneWidget);
    expect(share.addExpense, isFalse);
  });

  testWidgets('Speak in the icon menu or the quick settings listens, and again when it was left open', (tester) async {
    final share = FakeShareApi();
    await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    for (var i = 0; i < 2; i++) {
      share.speak = true;
      await comeBack(tester);
      await comeBack(tester);
      expect(find.byType(VoiceScreen), findsOneWidget);
      expect(share.speak, isFalse);
    }
    await tester.tap(find.bySemanticsLabel('Close'));
    await settle(tester);
    expect(find.byType(VoiceScreen), findsNothing);
  });

  testWidgets('Add expense in the icon menu opens the form over an open Loopd', (tester) async {
    final share = FakeShareApi();
    await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    share.addExpense = true;
    await comeBack(tester);
    await comeBack(tester);
    expect(find.byType(ExpenseSheet), findsOneWidget);
  });

  testWidgets('Bank message with no payment: Add expense myself opens the form', (tester) async {
    final share = FakeShareApi()..text = 'See you at 5';
    await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    expect(find.text('Check it for a payment'), findsOneWidget);
    await choose(tester, 'Bank message');
    expect(find.text('No payment found'), findsOneWidget);
    await tester.tap(find.text('Add expense myself'));
    await settle(tester);
    expect(find.byType(PasteSheet), findsNothing);
    expect(find.byType(ExpenseSheet), findsOneWidget);
  });

  const list = 'Hall light fix\nBuy 2 bulbs, wire and tape';

  testWidgets('Note opens a new note with the text; closed as it is, nothing is kept', (tester) async {
    final share = FakeShareApi()..text = list;
    final database = await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    await choose(tester, 'Note');
    expect(find.byType(NoteSheet), findsOneWidget);
    expect(find.text(list), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await settle(tester);
    expect(find.byType(NoteSheet), findsNothing);
    expect(await NotesEngine(database).notes(), isEmpty);
  });

  testWidgets('Note, then Save note, keeps it', (tester) async {
    final share = FakeShareApi()..text = list;
    final database = await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    await choose(tester, 'Note');
    await tester.tap(find.text('Save note'));
    await settle(tester);
    final notes = await NotesEngine(database).notes();
    expect(notes.single.body, list);
  });

  testWidgets('selected text says so; Task takes the first line as the task, the rest as its details', (tester) async {
    final share = FakeShareApi()
      ..text = list
      ..selected = true;
    final database = await pumpLoopdApp(tester, share: share, seed: account);
    await settle(tester);
    expect(find.text('Text you selected in another app'), findsOneWidget);
    expect(find.text('“Hall light fix” as the task, the rest as its details'), findsOneWidget);
    await choose(tester, 'Task');
    expect(find.byType(TaskSheet), findsOneWidget);
    await tester.tap(find.byKey(TaskSheet.saveKey));
    await settle(tester);
    final task = (await TasksEngine(database).tasks()).single;
    expect(task.title, 'Hall light fix');
    expect(task.details, 'Buy 2 bulbs, wire and tape');
  });
}
