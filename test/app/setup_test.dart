import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/app/shell/setup_sheet.dart';
import 'package:loopd/app/shell/setup_state.dart';
import 'package:loopd/core/platform/platform_api.g.dart' show SmsAccess;
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/settings/setup_setting.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/components/loopd_switch.dart';
import 'package:loopd/features/app_lock/app_lock.dart';
import 'package:loopd/features/backup/backup.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/tickets/tickets.dart';
import 'package:loopd/features/wellbeing/wellbeing.dart';

import '../support/fake_backup_platform.dart';
import '../support/fake_device_auth.dart';
import '../support/fake_journey_platform.dart';
import '../support/fake_mail_api.dart';
import '../support/fake_sms_api.dart';
import '../support/fake_usage_platform.dart';
import '../support/pump_loopd_app.dart';

/// Set up Loopd (Phase 14, part 3, mockups 31b to 31e), in the whole app.
void main() {
  FakeJourneyPlatform freshPhone() => FakeJourneyPlatform(exact: false, needsPermission: true)
    ..allowed = false
    ..overOthers = false
    ..unrestricted = false;

  LoopdButton button(WidgetTester tester) => tester.widget<LoopdButton>(find.byKey(SetupSheet.buttonKey));
  bool switched(WidgetTester tester, SetupItem item) =>
      tester.widget<LoopdSwitch>(find.byKey(SetupSheet.switchKey(item))).value;
  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Away to Android's settings, [there], and back.
  Future<void> visit(WidgetTester tester, void Function() there) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    there();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  Future<void> openFromMore(WidgetTester tester) async {
    await press(tester, find.bySemanticsLabel('More'));
    await tester.scrollUntilVisible(find.text('Set up Loopd'), 200);
    await press(tester, find.text('Set up Loopd'));
  }

  testWidgets('the first time every switch is on, and one button asks for each in order', (tester) async {
    final journeys = freshPhone();
    final usage = FakeUsagePlatform(access: false);
    final sms = FakeSmsApi(answers: [SmsAccess.granted]);
    final database = await pumpLoopdApp(
      tester,
      setup: SetupReason.firstOpen,
      askLinks: true,
      journeys: journeys,
      usage: usage,
      sms: sms,
      mail: FakeMailApi(),
      backup: FakeBackupPlatform(),
    );
    expect(find.byType(SetupSheet), findsOneWidget);
    expect(find.text('0 of 8 ready'), findsOneWidget);
    for (final item in SetupItem.values) {
      expect(switched(tester, item), isTrue, reason: item.name);
    }
    // Nothing is asked until the button.
    expect(journeys.permissionAsks, 0);
    expect(journeys.opens, isEmpty);
    expect(button(tester).label, 'Turn on all 8');

    await press(tester, find.byKey(SetupSheet.buttonKey));
    // Bank SMS: its own sheet.
    await press(tester, find.byKey(SmsSetupSheet.allowKey));
    await press(tester, find.text('Only new messages'));
    await press(tester, find.byKey(SmsSetupSheet.bringInKey));
    // Notifications: Android's question. Then the alarms page.
    expect(journeys.permissionAsks, 1);
    expect(journeys.opens, ['alarms']);
    await visit(tester, () => journeys.exact = true);
    expect(journeys.opens, ['alarms', 'over_others']);
    await visit(tester, () => journeys.overOthers = true);
    expect(journeys.opens, ['alarms', 'over_others', 'battery']);
    // The battery is refused.
    await visit(tester, () {});
    // Gmail and the backup are left; Screen time is allowed.
    expect(find.byType(BankEmailSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BankEmailSheet))).pop();
    await tester.pumpAndSettle();
    await press(tester, find.byKey(UsageAccessSheet.openKey));
    await visit(tester, () => usage.access = true);
    expect(find.byType(BackupSetupSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(BackupSetupSheet))).pop();
    await tester.pumpAndSettle();

    // Now the switches show what the phone allowed.
    expect(find.text('5 of 8 ready'), findsOneWidget);
    expect(SetupItem.values.where((item) => switched(tester, item)), [
      SetupItem.sms,
      SetupItem.notifications,
      SetupItem.alarms,
      SetupItem.fullScreen,
      SetupItem.screenTime,
    ]);
    expect(button(tester).label, 'Done');
    expect(await SetupStore(database).load(), isNull, reason: 'never written by this test');
    expect(await SmsCaptureSettingStore(database).isEnabled(), isTrue);

    await press(tester, find.byKey(SetupSheet.buttonKey));
    expect(find.byType(SetupSheet), findsNothing);
    // Allow alarms (T7) is not asked again.
    expect(find.byType(AllowAlarmsSheet), findsNothing);
    expect(journeys.asked, isTrue);
  });

  testWidgets('what is switched off is not asked; with none left, Skip for now', (tester) async {
    final journeys = freshPhone();
    final database = await pumpLoopdApp(
      tester,
      distribution: Distribution.store,
      setup: SetupReason.firstOpen,
      journeys: journeys,
      seed: (database) => SetupStore(database).save(SetupReason.firstOpen),
    );
    // The store build has no SMS and no Gmail.
    expect(find.text('Bank SMS'), findsNothing);
    expect(find.text('Gmail alerts'), findsNothing);
    expect(button(tester).label, 'Turn on all 6');
    for (final item in [
      SetupItem.notifications,
      SetupItem.fullScreen,
      SetupItem.battery,
      SetupItem.screenTime,
      SetupItem.backup,
    ]) {
      await press(tester, find.byKey(SetupSheet.switchKey(item)));
    }
    expect(button(tester).label, 'Turn on 1');
    await press(tester, find.byKey(SetupSheet.switchKey(SetupItem.alarms)));
    expect(button(tester).label, 'Skip for now');
    expect(await SetupStore(database).load(), SetupReason.firstOpen, reason: 'kept while it is open');

    await press(tester, find.byKey(SetupSheet.buttonKey));
    expect(find.byType(SetupSheet), findsNothing);
    expect(journeys.permissionAsks, 0);
    expect(journeys.opens, isEmpty);
    expect(await SetupStore(database).load(), isNull);
  });

  testWidgets('after a restore, what is ready stays and the rest is asked', (tester) async {
    await pumpLoopdApp(
      tester,
      setup: SetupReason.restored,
      journeys: FakeJourneyPlatform()..unrestricted = false,
      sms: FakeSmsApi()..access = SmsAccess.granted,
      mail: FakeMailApi(),
      seed: (database) => SmsCaptureSettingStore(database).setEnabled(enabled: true),
    );
    expect(find.text('Your data is back. This phone needs your OK again.'), findsOneWidget);
    expect(find.text('4 of 8 ready'), findsOneWidget);
    expect(find.text('Needs its app password'), findsOneWidget);
    expect(find.text('Needs a folder again'), findsOneWidget);
    expect(button(tester).label, 'Turn on 4');
  });

  testWidgets('while Loopd is locked it waits', (tester) async {
    // The lock screen's rising icons never stop.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final device = FakeDeviceAuth()..passes = false;
    await pumpLoopdApp(
      tester,
      setup: SetupReason.restored,
      device: device,
      appLock: const AppLockSettings(enabled: true),
    );
    expect(find.byType(SetupSheet), findsNothing);
    device.passes = true;
    await press(tester, find.text('Unlock'));
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(SetupSheet), findsOneWidget);
  });

  testWidgets('a phone already set up is asked nothing; More says what is off', (tester) async {
    final journeys = FakeJourneyPlatform()..unrestricted = false;
    final backup = FakeBackupPlatform();
    final database = await pumpLoopdApp(
      tester,
      distribution: Distribution.store,
      journeys: journeys,
      usage: FakeUsagePlatform(),
      backup: backup,
      seed: (database) => database.customStatement(
        "INSERT INTO backup_configs (id, folder_uri, folder_name, set_up_at) VALUES (1, 'content://f', 'Phone', 1)",
      ),
    );
    backup.keyMade = true;
    expect(find.byType(SetupSheet), findsNothing);
    await openFromMore(tester);
    expect(button(tester).label, 'Done');
    expect(switched(tester, SetupItem.battery), isFalse);
    expect(switched(tester, SetupItem.backup), isFalse);

    // Each switch does its own step at once.
    await press(tester, find.byKey(SetupSheet.switchKey(SetupItem.backup)));
    expect(backup.weeklyScheduled, isTrue);
    expect(switched(tester, SetupItem.backup), isTrue);
    await tester.ensureVisible(find.byKey(SetupSheet.switchKey(SetupItem.battery)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SetupSheet.switchKey(SetupItem.battery)));
    await tester.pump();
    await visit(tester, () => journeys.unrestricted = true);
    expect(find.text('Loopd is ready'), findsOneWidget);
    expect(find.text('All ready'), findsOneWidget);

    await press(tester, find.byKey(SetupSheet.switchKey(SetupItem.backup)));
    expect(backup.weeklyScheduled, isFalse);
    await press(tester, find.byKey(SetupSheet.buttonKey));
    expect(find.text('1 off'), findsOneWidget);
    expect(await SetupStore(database).load(), isNull);
  });

  testWidgets('it fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpLoopdApp(tester, setup: SetupReason.firstOpen, journeys: freshPhone());
    expect(tester.takeException(), isNull);
    expect(find.byKey(SetupSheet.buttonKey).hitTestable(), findsOneWidget);
  });
}
