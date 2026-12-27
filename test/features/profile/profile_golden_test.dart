@Tags(['golden'])
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/shared_text.dart';
import 'package:loopd/core/platform/vault_files.dart';
import 'package:loopd/core/security/device_auth.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/settings/profile_answers_setting.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/profile/presentation/choose_resume_sheet.dart';
import 'package:loopd/features/profile/presentation/profile_edit_sheet.dart';
import 'package:loopd/features/profile/profile.dart';

import '../../support/fake_device_auth.dart';
import '../../support/fake_share_api.dart';
import '../../support/fake_vault_files.dart';
import '../../support/golden_fonts.dart';

/// Visual tests for Profile (round 57, 28 to 28e), in both themes (Mac only).
/// Every name, number and link is made up, as in the mockups.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Opens [open] over a plain page, with the mockups' answers and Vault.
  Future<void> pump(
    WidgetTester tester,
    Brightness brightness,
    Future<void> Function(BuildContext context, String resumeId) open, {
    bool deleted = false,
    double textScale = 1,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    await VaultEngine(database).ensureDefaults();
    Future<String> add(DateTime day, String name, String category) =>
        VaultEngine(database, clock: () => day).addDocument(
          VaultFile(id: name, kind: VaultFileKind.pdf, pages: 1, bytes: 1000),
          DocumentInput(name: name, categoryId: category),
        );
    await add(DateTime(2026, 12, 9), 'Old resume', 'vault-other');
    await add(DateTime(2026, 12, 11, 9), 'Bike insurance', 'vault-insurance');
    await add(DateTime(2026, 12, 11, 10), 'Degree certificate', 'vault-education');
    final resume = await add(DateTime(2026, 12, 12), 'Asha Kumar resume', 'vault-education');
    if (deleted) await VaultEngine(database).deleteDocument(resume);
    await ProfileAnswersStore(database).save(
      ProfileAnswers(
        linkedIn: 'https://linkedin.com/in/ashakumar',
        gitHub: 'https://github.com/ashakumar',
        email: 'asha@example.com',
        phone: '98765 00000',
        intro: 'Product designer who likes small, clear apps. I work across research, screens and testing.',
        resumeId: resume,
      ),
    );
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          initialAppLockProvider.overrideWithValue(const AppLockSettings()),
          initialProfileNameProvider.overrideWithValue('Asha Kumar'),
          deviceAuthProvider.overrideWithValue(FakeDeviceAuth()),
          shareApiProvider.overrideWithValue(FakeShareApi()),
          vaultFilesProvider.overrideWithValue(FakeVaultFiles()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(onPressed: () => open(context, resume), child: const Text('open')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> matches(String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/profile_$name.png'));

  for (final brightness in Brightness.values) {
    final theme = brightness.name;

    testWidgets('28, Profile with Phone just copied, $theme', (tester) async {
      await pump(tester, brightness, (context, _) => showProfileSheet(context));
      await tester.tap(find.bySemanticsLabel('Copy Phone'));
      // The first frame only starts the clock.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await matches('copying_$theme');
      await tester.pump(const Duration(milliseconds: 500));
      await matches('list_$theme');
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });

    testWidgets('28b, the resume was deleted, $theme', (tester) async {
      await pump(tester, brightness, (context, _) => showProfileSheet(context), deleted: true);
      await matches('gone_$theme');
    });

    testWidgets('28c, Edit profile, $theme', (tester) async {
      await pump(tester, brightness, (context, _) => showProfileEditSheet(context));
      await matches('edit_$theme');
    });

    testWidgets('28d, Add your links?, $theme', (tester) async {
      await pump(tester, brightness, (context, _) => showAddLinksSheet(context));
      await matches('ask_$theme');
    });

    testWidgets('28e, Choose resume, $theme', (tester) async {
      await pump(tester, brightness, (context, resume) => chooseResume(context, current: resume));
      await matches('pick_$theme');
    });
  }

  testWidgets('28, with text at 200%', (tester) async {
    await pump(tester, Brightness.dark, (context, _) => showProfileSheet(context), textScale: 2);
    await matches('list_large');
  });
}
