import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/security/device_auth.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/settings/notice_setting.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';
import 'package:loopd/features/app_lock/app_lock.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/review/review.dart';

import '../support/fake_device_auth.dart';
import '../support/fake_notice_api.dart';
import '../support/pump_loopd_app.dart';

/// What a notification does to the whole app (ADR 0008). Made-up messages.
void main() {
  late String id;

  Future<CaptureInboxEngine> waiting(AppDatabase database, List<String> bodies) async {
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.bank, name: 'Federal', bankCode: 'FEDBNK', last4: '2210');
    final inbox = CaptureInboxEngine(database, ledger);
    await inbox.ingest([
      for (final body in bodies) IncomingSms(address: 'AD-FEDBNK-S', body: body, receivedAt: DateTime.now()),
    ]);
    id = (await inbox.pending()).first.id;
    return inbox;
  }

  Future<void> payment(AppDatabase database) =>
      waiting(database, ['Rs 62.00 debited from your A/c XX2210 to VPA malabarcorn@okaxis. UPI Ref No 633400000001']);
  Future<void> bill(AppDatabase database) =>
      waiting(database, ['Rs 8,240.00 debited from your A/c XX2210 via UPI to Kiwi Credit on 14-11-2026.']);

  /// The permission question counts as Loopd's own errand for half a second.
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

  testWidgets('a cold start opens what Review was about', (tester) async {
    final api = FakeNoticeApi();
    await pumpLoopdApp(
      tester,
      notices: api,
      seed: (database) async {
        await payment(database);
        api.opened = id;
      },
    );
    await settle(tester);
    expect(find.byType(ExpenseSheet), findsOneWidget);
  });

  testWidgets('coming back opens it too, only once', (tester) async {
    final api = FakeNoticeApi();
    await pumpLoopdApp(tester, notices: api, seed: payment);
    await settle(tester);
    expect(find.byType(ExpenseSheet), findsNothing);
    api.opened = id;
    await comeBack(tester);
    expect(find.byType(ExpenseSheet), findsOneWidget);
    await comeBack(tester);
    expect(find.byType(ExpenseSheet), findsOneWidget);
  });

  testWidgets('a question opens its own sheet', (tester) async {
    final api = FakeNoticeApi();
    await pumpLoopdApp(
      tester,
      notices: api,
      seed: (database) async {
        await bill(database);
        api.opened = id;
      },
    );
    await settle(tester);
    expect(find.text('Which card did you pay?'), findsOneWidget);
    expect(find.byType(ExpenseSheet), findsNothing);
  });

  testWidgets('the group opens the Review Inbox, once', (tester) async {
    final api = FakeNoticeApi()..opened = 'inbox';
    await pumpLoopdApp(tester, notices: api, seed: payment);
    await settle(tester);
    expect(find.byType(ReviewInboxScreen), findsOneWidget);
    api.opened = 'inbox';
    await comeBack(tester);
    expect(find.byType(ReviewInboxScreen, skipOffstage: false), findsOneWidget);
  });

  testWidgets('one already dealt with says so', (tester) async {
    final api = FakeNoticeApi()..opened = 'gone';
    await pumpLoopdApp(tester, notices: api);
    await tester.pumpAndSettle();
    expect(find.text('This one was already dealt with'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('with App lock on, nothing opens until it is unlocked', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final api = FakeNoticeApi()..fresh();
    final device = FakeDeviceAuth()..passes = false;
    await pumpLoopdApp(
      tester,
      notices: api,
      device: device,
      appLock: const AppLockSettings(enabled: true),
      seed: (database) async {
        await payment(database);
        await SmsCaptureSettingStore(database).setEnabled(enabled: true);
        api.opened = id;
      },
    );
    await settle(tester);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byType(ExpenseSheet), findsNothing);
    expect(api.asked, 0);
    device.passes = true;
    await tester.tap(find.text('Unlock'));
    await settle(tester);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(ExpenseSheet), findsOneWidget);
    // What was opened comes first; setup waits until it is closed.
    expect(api.asked, 0);
    Navigator.of(tester.element(find.byType(ExpenseSheet))).pop();
    await settle(tester);
    expect(api.asked, 1);
  });

  group('setting up', () {
    Future<void> smsOn(AppDatabase database) => SmsCaptureSettingStore(database).setEnabled(enabled: true);

    testWidgets('nothing is asked until SMS detection is on', (tester) async {
      final api = FakeNoticeApi()..fresh();
      await pumpLoopdApp(tester, notices: api);
      await settle(tester);
      expect(api.asked, 0);
      expect(find.byType(LockScreenSheet), findsNothing);
    });

    testWidgets('it asks for permission, then explains the lock screen, once', (tester) async {
      final api = FakeNoticeApi()..fresh();
      await pumpLoopdApp(tester, notices: api, seed: smsOn);
      await settle(tester);
      expect(api.asked, 1);
      expect(find.text('Show on the lock screen?'), findsOneWidget);
      await tester.tap(find.text('Open settings'));
      await settle(tester);
      expect(api.settingsOpened, 1);
      expect(api.explained, isTrue);
      await comeBack(tester);
      expect(api.asked, 1);
      expect(find.byType(LockScreenSheet), findsNothing);
    });

    testWidgets('already allowed: nothing is asked or explained (owner, 30 Nov 2026)', (tester) async {
      final api = FakeNoticeApi()..explained = false;
      await pumpLoopdApp(tester, notices: api, seed: smsOn);
      await settle(tester);
      await comeBack(tester);
      expect(api.asked, 0);
      expect(find.byType(LockScreenSheet), findsNothing);
    });

    testWidgets('Not now is an answer', (tester) async {
      final api = FakeNoticeApi()..fresh();
      await pumpLoopdApp(tester, notices: api, seed: smsOn);
      await settle(tester);
      await tester.tap(find.text('Not now'));
      await settle(tester);
      expect(api.settingsOpened, 0);
      expect(api.explained, isTrue);
      await comeBack(tester);
      expect(find.byType(LockScreenSheet), findsNothing);
    });

    testWidgets('not allowed: the lock screen is not mentioned', (tester) async {
      final api = FakeNoticeApi()
        ..fresh()
        ..answer = false;
      await pumpLoopdApp(tester, notices: api, seed: smsOn);
      await settle(tester);
      await comeBack(tester);
      expect(api.asked, 1);
      expect(find.byType(LockScreenSheet), findsNothing);
    });

    testWidgets('an interrupted question is not asked in a loop', (tester) async {
      final api = FakeNoticeApi()
        ..fresh()
        ..answer = null;
      await pumpLoopdApp(tester, notices: api, seed: smsOn);
      await settle(tester);
      await comeBack(tester);
      expect(api.asked, 1);
    });

    testWidgets('it waits for an open sheet to close', (tester) async {
      final api = FakeNoticeApi()
        ..allowedHere = true
        ..explained = false;
      await pumpLoopdApp(
        tester,
        notices: api,
        seed: (database) async {
          await payment(database);
          await smsOn(database);
          api.opened = id;
        },
      );
      await settle(tester);
      expect(find.byType(ExpenseSheet), findsOneWidget);
      expect(find.byType(LockScreenSheet), findsNothing);
      Navigator.of(tester.element(find.byType(ExpenseSheet))).pop();
      await settle(tester);
      expect(find.byType(LockScreenSheet), findsOneWidget);
    });

    testWidgets('a notification tapped while it is open still opens', (tester) async {
      final api = FakeNoticeApi()
        ..allowedHere = true
        ..explained = false;
      await pumpLoopdApp(
        tester,
        notices: api,
        seed: (database) async {
          await payment(database);
          await smsOn(database);
        },
      );
      await settle(tester);
      expect(find.byType(LockScreenSheet), findsOneWidget);
      api.opened = id;
      await comeBack(tester);
      expect(find.byType(ExpenseSheet), findsOneWidget);
    });

    testWidgets('App lock sees the owner leave at once, except while Android asks', (tester) async {
      final api = FakeNoticeApi()..fresh();
      var duringQuestion = false;
      api.whileAsking = () => duringQuestion = OutsideActivity.active;
      await pumpLoopdApp(tester, notices: api, seed: smsOn);
      await settle(tester);
      expect(duringQuestion, isTrue);
      await tester.tap(find.text('Not now'));
      await settle(tester);
      // Back in Loopd with nothing to ask: leaving straight away counts.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(OutsideActivity.active, isFalse);
    });
  });

  group('clearing them (30 Nov 2026 bug)', () {
    // For a payment that really waits: one that does not is always removed.
    void showOne(FakeNoticeApi api) => api.showing[id] = PaymentNotice(
      id: id,
      version: 'v',
      tone: NoticeTone.review,
      title: 'made up',
      text: '',
      status: '',
      at: 0,
    );

    testWidgets('opening Loopd clears them, and so does coming back', (tester) async {
      final api = FakeNoticeApi();
      final database = await pumpLoopdApp(
        tester,
        notices: api,
        seed: (database) async {
          await payment(database);
          showOne(api);
        },
      );
      await settle(tester);
      expect(api.showing, isEmpty);
      showOne(api);
      await comeBack(tester);
      expect(api.showing, isEmpty);
      // The payment itself still waits.
      expect(await CaptureInboxEngine(database, LedgerEngine(database)).pending(), hasLength(1));
      expect(find.text('Waiting for confirmation'), findsOneWidget);
    });

    testWidgets('locked, nothing is cleared or counted as seen until it is unlocked', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final api = FakeNoticeApi();
      final device = FakeDeviceAuth()..passes = false;
      final database = await pumpLoopdApp(
        tester,
        notices: api,
        device: device,
        appLock: const AppLockSettings(enabled: true),
        seed: (database) async {
          await payment(database);
          showOne(api);
        },
      );
      await comeBack(tester);
      expect(find.byType(LockScreen), findsOneWidget);
      expect(api.showing, hasLength(1));
      expect(await NoticeSettingStore(database).seenUntil(), isNull);
      device.passes = true;
      await tester.tap(find.text('Unlock'));
      await settle(tester);
      expect(api.showing, isEmpty);
      expect(await NoticeSettingStore(database).seenUntil(), isNotNull);
    });
  });

  testWidgets('dealt with in Loopd, its notification goes away', (tester) async {
    final api = FakeNoticeApi();
    final database = await pumpLoopdApp(tester, notices: api, seed: payment);
    api.showing[id] = PaymentNotice(
      id: id,
      version: 'old',
      tone: NoticeTone.review,
      title: 'old',
      text: '',
      status: '',
      at: 0,
    );
    await CaptureInboxEngine(database, LedgerEngine(database)).deleteItem(id);
    await settle(tester);
    expect(api.showing, isEmpty);
  });

  testWidgets('the store build does none of this', (tester) async {
    final api = FakeNoticeApi()..opened = 'inbox';
    await pumpLoopdApp(tester, notices: api, distribution: Distribution.store);
    await settle(tester);
    expect(api.opened, 'inbox');
    expect(find.byType(ReviewInboxScreen), findsNothing);
  });
}
