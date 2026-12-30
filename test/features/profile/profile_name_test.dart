import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/app/shell/setup_sheet.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/core/settings/setup_setting.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/components/loopd_logo.dart';
import 'package:loopd/design_system/components/loopd_sheet.dart';
import 'package:loopd/features/app_lock/app_lock.dart';
import 'package:loopd/features/backup/backup.dart';
import 'package:loopd/features/profile/presentation/name_form.dart';
import 'package:loopd/features/profile/presentation/profile_edit_sheet.dart';
import 'package:loopd/features/profile/profile.dart';

import '../../support/fake_device_auth.dart';
import '../../support/pump_loopd_app.dart';

/// The owner's name: asked on the first open, shown on Today, changed in
/// More. Every name is made up.
void main() {
  // The rising icons never stop, so nothing here can wait for them to settle.
  Future<void> still(WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  LoopdButton button(WidgetTester tester, String label) =>
      tester.widget<LoopdButton>(find.widgetWithText(LoopdButton, label));

  testWidgets('the first open asks for a real name, then Today says hi', (tester) async {
    await still(tester);
    final database = await pumpLoopdApp(tester, name: null);
    expect(find.text('What’s your name?'), findsOneWidget);
    expect(find.textContaining('Use your real name, as your bank writes it'), findsOneWidget);
    // A sheet at the bottom, with the logo and the app's name above it.
    final sheet = tester.getRect(find.byType(LoopdSheet));
    final screen = tester.getSize(find.byType(NameScreen));
    expect(sheet.bottom, screen.height);
    expect(tester.getRect(find.byType(LoopdLogo)).center.dx, screen.width / 2);
    expect(tester.getRect(find.text('Loopd')).bottom, lessThan(sheet.top));
    expect(find.byType(LoopdTabBar), findsNothing);
    expect(find.textContaining('locked'), findsNothing);
    expect(button(tester, 'Continue').onTap, isNull);

    await tester.enterText(find.byKey(NameForm.fieldKey), '  Asha   Kumar ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(NameScreen), findsNothing);
    // Set up Loopd comes next, once.
    expect(find.byType(SetupSheet), findsOneWidget);
    expect(await SetupStore(database).load(), SetupReason.firstOpen);
    Navigator.of(tester.element(find.byType(SetupSheet))).pop();
    await tester.pumpAndSettle();
    expect(await SetupStore(database).load(), isNull);
    expect(find.bySemanticsLabel('Hi Asha'), findsOneWidget);
    expect(await ProfileNameStore(database).load(), 'Asha Kumar');
  });

  testWidgets('Restore a backup opens the restore sheet, and back closes it', (tester) async {
    await still(tester);
    await pumpLoopdApp(tester, name: null);
    await tester.tap(find.byKey(NameScreen.restoreKey));
    await tester.pumpAndSettle();
    expect(find.byType(RestoreSheet), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(RestoreSheet), findsNothing);
    expect(find.byType(NameScreen), findsOneWidget);
  });

  testWidgets('a name that bank SMS could never have is not accepted', (tester) async {
    await still(tester);
    await pumpLoopdApp(tester, name: null);
    for (final name in ['A', 'ஆஷா', '1234']) {
      await tester.enterText(find.byKey(NameForm.fieldKey), name);
      await tester.pumpAndSettle();
      expect(button(tester, 'Continue').onTap, isNull, reason: name);
    }
    expect(find.text('Use English letters, as in your bank SMS.'), findsOneWidget);
  });

  testWidgets('the field can be selected in, above the app\'s navigator', (tester) async {
    await still(tester);
    await pumpLoopdApp(tester, name: null);
    await tester.enterText(find.byKey(NameForm.fieldKey), 'Asha');
    await tester.longPress(find.byKey(NameForm.fieldKey));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('it is not asked again', (tester) async {
    await pumpLoopdApp(tester);
    expect(find.byType(NameScreen), findsNothing);
    expect(find.bySemanticsLabel('Hi Asha'), findsOneWidget);
  });

  testWidgets('a locked Loopd shows the lock over it', (tester) async {
    await still(tester);
    await pumpLoopdApp(
      tester,
      name: null,
      device: FakeDeviceAuth()..passes = false,
      appLock: const AppLockSettings(enabled: true),
    );
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byKey(NameForm.fieldKey).hitTestable(), findsNothing);
  });

  testWidgets('More › Profile changes it, and Today follows', (tester) async {
    final database = await pumpLoopdApp(tester);
    Finder tab(String name) => find.descendant(of: find.byType(LoopdTabBar), matching: find.text(name));
    await tester.tap(tab('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byKey(ProfileEditSheet.photoKey), findsOneWidget);
    await tester.enterText(find.byKey(NameForm.fieldKey), 'Meera Nair');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await ProfileNameStore(database).load(), 'Meera Nair');
    await tester.tap(tab('Today'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Hi Meera'), findsOneWidget);
  });

  testWidgets('the screen fits a small phone with large text and the keyboard', (tester) async {
    await still(tester);
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.view.viewInsets = const FakeViewPadding(bottom: 560);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpLoopdApp(tester, name: null);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Continue').hitTestable(), findsOneWidget);
  });
}
