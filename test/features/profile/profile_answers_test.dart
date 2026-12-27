import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/settings/profile_answers_setting.dart';
import 'package:loopd/core/settings/profile_photo_setting.dart';
import 'package:loopd/core/settings/vault_lock_setting.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/features/profile/presentation/name_form.dart';
import 'package:loopd/features/profile/presentation/profile_edit_sheet.dart';
import 'package:loopd/features/profile/presentation/profile_parts.dart';
import 'package:loopd/features/profile/presentation/profile_sheet.dart';
import 'package:loopd/features/today/today.dart';
import 'package:loopd/features/vault/presentation/share_sheet.dart';
import 'package:loopd/features/vault/presentation/vault_lock_sheet.dart';

import '../../support/fake_device_auth.dart';
import '../../support/fake_share_api.dart';
import '../../support/fake_vault_files.dart';
import '../../support/find_toast.dart';
import '../../support/pump_loopd_app.dart';

/// Profile's links, job answers and resume (Phase 12, part 2, 28 to 28e).
/// Every name, number and link is made up.
void main() {
  const linkedIn = 'https://linkedin.com/in/ashakumar';
  const gitHub = 'https://github.com/ashakumar';
  const filled = ProfileAnswers(linkedIn: linkedIn, gitHub: gitHub, email: 'asha@example.com', phone: '98765 00000');
  const pdf = VaultFile(id: 'f1', kind: VaultFileKind.pdf, pages: 1, bytes: 1000);

  late FakeShareApi share;
  late FakeDeviceAuth device;
  late FakeVaultFiles files;
  late AppDatabase database;

  setUp(() {
    share = FakeShareApi();
    device = FakeDeviceAuth();
    files = FakeVaultFiles();
  });

  /// The app with [answers] saved, and a resume in the Vault when [resume].
  Future<void> pump(
    WidgetTester tester, {
    ProfileAnswers? answers,
    bool resume = false,
    bool askLinks = false,
    AppLockSettings appLock = const AppLockSettings(),
    Future<void> Function(AppDatabase database)? settings,
  }) async {
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    // The Vault's rising icons never stop.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    database = await pumpLoopdApp(
      tester,
      share: share,
      device: device,
      vaultFiles: files,
      askLinks: askLinks,
      appLock: appLock,
      seed: (db) async {
        final vault = VaultEngine(db, clock: () => DateTime(2026, 12, 12, 10));
        await vault.ensureDefaults();
        final id = resume
            ? await vault.addDocument(pdf, const DocumentInput(name: 'Asha resume', categoryId: 'vault-education'))
            : null;
        if (answers != null) await ProfileAnswersStore(db).save(answers.withResume(id));
        await settings?.call(db);
      },
    );
  }

  Future<void> openProfile(WidgetTester tester) async {
    await tester.tap(find.descendant(of: find.byType(LoopdTabBar), matching: find.text('More')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }

  Future<ProfileAnswers> saved() => ProfileAnswersStore(database).load();

  test('a link starts with https://, however it was typed', () {
    expect(tidyLink(' linkedin.com/in/asha '), 'https://linkedin.com/in/asha');
    expect(tidyLink('http://github.com/asha'), 'https://github.com/asha');
    expect(tidyLink('HTTPS://github.com/Asha'), 'https://github.com/Asha');
    expect(tidyLink('https://asha.github.io'), 'https://asha.github.io');
    for (final typed in ['', 'asha', 'asha kumar.com', 'asha@example.com', 'https://', 'https://https://a.com']) {
      expect(tidyLink(typed), isNull, reason: typed);
    }
  });

  testWidgets('with nothing filled in, Profile opens Edit; what is saved is then in the list', (tester) async {
    await pump(tester);
    await openProfile(tester);
    expect(find.text('Edit profile'), findsOneWidget);
    await tester.enterText(find.byKey(ProfileField.linkedInKey), 'linkedin.com/in/ashakumar');
    await tester.enterText(find.byKey(ProfileEditSheet.phoneKey), '98765 00000');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await saved()).linkedIn, linkedIn);
    expect(share.links, (linkedIn, null), reason: 'the icon menu follows at once');

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsNothing);
    expect(find.text('linkedin.com/in/ashakumar'), findsOneWidget);
    expect(find.text('98765 00000'), findsOneWidget);
    for (final empty in ['GitHub', 'Email', 'Short intro', 'Resume']) {
      expect(find.text(empty), findsNothing, reason: '$empty is not filled in');
    }
  });

  testWidgets('Copy gives exactly the answer, then a tick for a moment, and logs nothing of it', (tester) async {
    final logged = <String>[];
    final listening = Logger.root.onRecord.listen((record) => logged.add(record.message));
    addTearDown(listening.cancel);
    await pump(tester, answers: filled);
    await openProfile(tester);
    await tester.tap(find.bySemanticsLabel('Copy LinkedIn'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Copy Phone'));
    await tester.pump();
    expect(share.copied, [linkedIn, '98765 00000']);
    expect(share.private, ['98765 00000'], reason: 'a public link may show in the preview');
    expect(find.bySemanticsLabel('Phone copied'), findsOneWidget);
    expect(find.bySemanticsLabel('Copy LinkedIn'), findsOneWidget, reason: 'one tick at a time');
    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.bySemanticsLabel('Copy Phone'), findsOneWidget);
    expect(logged.where((line) => line.contains('98765') || line.contains('ashakumar')), isEmpty);
  });

  testWidgets('the sheet is as tall as what is filled in, and scrolls on a small phone', (tester) async {
    await pump(tester, answers: const ProfileAnswers(linkedIn: linkedIn));
    await openProfile(tester);
    final short = tester.getSize(find.byType(ProfileSheet)).height;
    await tester.pumpWidget(const SizedBox.shrink());
    await pump(tester, answers: filled);
    await openProfile(tester);
    expect(tester.getSize(find.byType(ProfileSheet)).height, greaterThan(short + 100));

    tester.view.physicalSize = const Size(1080, 1300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('98765 00000'));
    await tester.pumpAndSettle();
    expect(find.text('98765 00000').hitTestable(), findsOneWidget);
  });

  testWidgets('when copying fails it says so, with no tick', (tester) async {
    share.copyFails = true;
    await pump(tester, answers: filled);
    await openProfile(tester);
    await tapLabel(tester, 'Copy Email');
    expect(findToast('Could not copy. Try again.'), findsOneWidget);
    expect(find.bySemanticsLabel('Email copied'), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a link that is not whole is refused, and nothing is saved', (tester) async {
    await pump(tester, answers: filled);
    await openProfile(tester);
    await tapLabel(tester, 'Edit profile');
    await tester.enterText(find.byKey(ProfileField.gitHubKey), 'ashakumar');
    await tester.enterText(find.byKey(NameForm.fieldKey), 'Meera Nair');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Paste the whole GitHub link, such as github.com/yourname.'), findsOneWidget);
    expect((await saved()).gitHub, gitHub);
    expect(find.text('Edit profile'), findsOneWidget);
  });

  testWidgets('a deleted link leaves the list and the icon menu; clearing all closes the list', (tester) async {
    await pump(
      tester,
      answers: const ProfileAnswers(linkedIn: linkedIn, gitHub: gitHub),
    );
    expect(share.links, (linkedIn, gitHub), reason: 'set at each start, as after a restore');
    await openProfile(tester);
    await tapLabel(tester, 'Edit profile');
    await tester.enterText(find.byKey(ProfileField.gitHubKey), '');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(share.links, (linkedIn, null));
    expect(find.text('LinkedIn'), findsOneWidget);
    expect(find.text('GitHub'), findsNothing);

    await tapLabel(tester, 'Edit profile');
    await tester.enterText(find.byKey(ProfileField.linkedInKey), '');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(share.links, (null, null));
    expect(find.bySemanticsLabel('Edit profile'), findsNothing, reason: 'back on More');
  });

  group('Add your links?', () {
    testWidgets('asks once; Skip is an answer', (tester) async {
      await pump(tester, askLinks: true);
      expect(find.text('Add your links?'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Add your links?'), findsNothing);
      expect(await ProfileAnswersStore(database).linksAsked(), isTrue);
      expect((await saved()).isEmpty, isTrue);
    });

    testWidgets('Save keeps the links and puts them in the icon menu', (tester) async {
      await pump(tester, askLinks: true);
      await tester.enterText(find.byKey(ProfileField.gitHubKey), 'github.com/ashakumar');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await saved()).gitHub, gitHub);
      expect(share.links, (null, gitHub));
      expect(find.text('Add your links?'), findsNothing);
    });

    testWidgets('does not ask when a link is already there', (tester) async {
      await pump(tester, askLinks: true, answers: filled);
      expect(find.text('Add your links?'), findsNothing);
    });

    testWidgets('waits until Loopd is unlocked', (tester) async {
      device.passes = false;
      await pump(tester, askLinks: true, appLock: const AppLockSettings(enabled: true));
      expect(find.text('Add your links?'), findsNothing);
      device.passes = true;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Add your links?'), findsOneWidget);
    });
  });

  group('The resume', () {
    testWidgets('Share asks for the Vault lock first, and locks again after', (tester) async {
      await pump(tester, answers: filled, resume: true);
      await openProfile(tester);
      expect(find.text('Asha resume'), findsOneWidget);
      expect(find.text('Added 12 Dec 2026'), findsOneWidget);
      expect(device.calls, isEmpty, reason: 'the name and date need no unlocking');

      device.passes = false;
      await tapLabel(tester, 'Share resume');
      expect(find.byType(VaultLockSheet), findsOneWidget);
      expect(find.byType(ShareCopySheet), findsNothing);
      device.passes = true;
      await tester.tap(find.byKey(VaultLockSheet.unlockKey));
      await tester.pumpAndSettle();
      expect(device.private, isTrue, reason: 'no screenshots, as in the Vault');
      await tester.tap(find.descendant(of: find.byType(ShareCopySheet), matching: find.text('Share')));
      await tester.pumpAndSettle();
      expect(files.shares, ['Asha resume']);
      expect(device.private, isFalse);

      final checks = device.calls.length;
      await tapLabel(tester, 'Share resume');
      expect(device.calls.length, checks + 1, reason: 'locked again');
    });

    testWidgets('from the picture on Today, with Vault lock off and App lock on, Share asks nothing', (tester) async {
      await pump(
        tester,
        answers: filled,
        resume: true,
        appLock: const AppLockSettings(enabled: true),
        settings: (db) async {
          await VaultLockSettingStore(db).save(on: false);
          await ProfilePhotoStore(db).save(const VaultFile(id: 'p1', kind: VaultFileKind.image, pages: 1, bytes: 1));
        },
      );
      final checks = device.calls.length;
      await tester.tap(find.byKey(TodayScreen.pictureKey));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Share resume');
      expect(find.byType(ShareCopySheet), findsOneWidget);
      expect(device.calls.length, checks);
    });

    testWidgets('a tap on its name opens it in the Vault, behind the lock', (tester) async {
      await pump(tester, answers: filled, resume: true);
      await openProfile(tester);
      await tapLabel(tester, 'Open Asha resume, added 12 Dec 2026');
      expect(device.calls, ['check']);
      expect(find.text('Job answers'), findsNothing);
      expect(files.opened, contains('f1'));
    });

    testWidgets('chosen in Edit from the Vault, and taken out of Profile again', (tester) async {
      await pump(tester, answers: const ProfileAnswers(email: 'asha@example.com'), resume: true);
      await openProfile(tester);
      await tapLabel(tester, 'Edit profile');
      await tapLabel(tester, 'Resume, from the Vault: Asha resume. Change');
      expect(device.calls, ['check']);
      expect(find.text('Education · added 12 Dec 2026'), findsOneWidget);
      await tester.tap(find.text('No resume in Profile'));
      await tester.pumpAndSettle();
      expect((await saved()).resumeId, isNotNull, reason: 'only Save saves it');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await saved()).resumeId, isNull);
      expect(find.text('Resume'), findsNothing);
      expect(await VaultEngine(database).fileIds(), {'f1'}, reason: 'it stays in the Vault');

      await tapLabel(tester, 'Edit profile');
      await tapLabel(tester, 'Resume, from the Vault: None. Choose');
      await tester.tap(find.text('Asha resume'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Asha resume'), findsOneWidget);
    });

    testWidgets('the names in Choose resume go when the Vault locks', (tester) async {
      await pump(tester, answers: filled, resume: true);
      await openProfile(tester);
      await tapLabel(tester, 'Edit profile');
      await tapLabel(tester, 'Resume, from the Vault: Asha resume. Change');
      expect(find.text('Choose resume'), findsOneWidget);
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text('Choose resume'), findsNothing);
      expect(find.text('Edit profile'), findsOneWidget, reason: 'what was typed is kept');
    });

    testWidgets('follows a new name; deleted, the row says Choose resume; Undo brings it back', (tester) async {
      await pump(tester, answers: filled, resume: true);
      await openProfile(tester);
      final vault = VaultEngine(database);
      final id = (await saved()).resumeId!;
      await vault.editDocument(id, const DocumentInput(name: 'Asha CV', categoryId: 'vault-education'));
      await tester.pumpAndSettle();
      expect(find.text('Asha CV'), findsOneWidget);
      final gone = await vault.deleteDocument(id);
      await tester.pumpAndSettle();
      expect(find.text('Choose resume'), findsOneWidget);
      expect(find.text('Share'), findsNothing);
      await vault.restoreDocument(gone);
      await tester.pumpAndSettle();
      expect(find.text('Asha CV'), findsOneWidget);
    });

    testWidgets('an empty Vault says to add it there first', (tester) async {
      await pump(tester);
      await openProfile(tester);
      await tapLabel(tester, 'Resume, from the Vault: None. Choose');
      expect(find.textContaining('The Vault has no documents yet.'), findsOneWidget);
      expect(find.text('No resume in Profile'), findsNothing);
    });
  });
}
