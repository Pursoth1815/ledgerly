import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/app/shell/more_page.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/settings/vault_lock_setting.dart';
import 'package:loopd/core/settings/vault_share_setting.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/design_system/components/loopd_category_form.dart';
import 'package:loopd/design_system/components/loopd_switch.dart';
import 'package:loopd/features/vault/presentation/document_sheet.dart';
import 'package:loopd/features/vault/presentation/new_document_screen.dart';
import 'package:loopd/features/vault/presentation/providers/vault_providers.dart' show documentNameFrom, reminderText;
import 'package:loopd/features/vault/presentation/share_sheet.dart';
import 'package:loopd/features/vault/presentation/vault_category_sheet.dart';
import 'package:loopd/features/vault/presentation/vault_lock_sheet.dart';
import 'package:loopd/features/vault/presentation/vault_parts.dart';
import 'package:loopd/features/vault/vault.dart';

import '../../support/fake_device_auth.dart';
import '../../support/fake_ticket_files.dart';
import '../../support/fake_vault_files.dart';
import '../../support/pump_loopd_app.dart';

/// The Document Vault (round 33: 10b, 10e, V1 to V7, and Share). Every name and date is
/// made up.
void main() {
  const pdf = VaultFile(id: 'aa11', kind: VaultFileKind.pdf, pages: 2, bytes: 1400000);
  const photo = VaultFile(id: 'bb22', kind: VaultFileKind.image, pages: 1, bytes: 210000);
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==',
  );

  late FakeDeviceAuth device;
  late FakeVaultFiles files;

  setUp(() {
    device = FakeDeviceAuth();
    files = FakeVaultFiles()
      ..picked = pdf
      ..photo = photo
      ..pages = [png, png];
  });

  /// The app with the Vault's seven categories, and whatever [seed] adds.
  Future<AppDatabase> pump(
    WidgetTester tester, {
    bool appLock = false,
    FakeTicketFiles? ticketFiles,
    Future<void> Function(VaultEngine vault)? seed,
    Future<void> Function(AppDatabase database)? settings,
  }) {
    // A phone's screen, 390 by 844.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    return pumpLoopdApp(
      tester,
      device: device,
      vaultFiles: files,
      files: ticketFiles,
      appLock: AppLockSettings(enabled: appLock),
      seed: (database) async {
        final vault = VaultEngine(database);
        await vault.ensureDefaults();
        await seed?.call(vault);
        await settings?.call(database);
      },
    );
  }

  Future<void> openMore(WidgetTester tester) async {
    await tester.tap(find.descendant(of: find.byType(LoopdTabBar), matching: find.text('More')));
    await tester.pumpAndSettle();
  }

  Future<void> openVault(WidgetTester tester) async {
    await openMore(tester);
    await tester.tap(find.descendant(of: find.byType(MorePage), matching: find.text('Vault')));
    await tester.pumpAndSettle();
  }

  /// The phone's back.
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> tapVaultLock(WidgetTester tester) async {
    final toggle = find.byWidgetPredicate((w) => w is LoopdSwitch && w.label == 'Vault lock');
    await tester.scrollUntilVisible(toggle, 200);
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
  }

  /// Scrolls the page until [finder] shows, then taps it.
  Future<void> tapShown(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('opening the Vault (V1)', () {
    testWidgets('asks for the fingerprint at once, then shows the categories', (tester) async {
      await pump(tester);
      await openVault(tester);
      expect(device.calls, ['check']);
      expect(find.text('Identity'), findsOneWidget);
      expect(find.text('Education'), findsOneWidget);
      expect(find.text('Encrypted on this phone'), findsOneWidget);
      // Screenshots are blocked while inside.
      expect(device.private, isTrue);
    });

    testWidgets('stays locked when the check fails, and Unlock asks again', (tester) async {
      device.passes = false;
      await pump(tester);
      await openVault(tester);
      expect(find.text('The Vault is locked'), findsOneWidget);
      expect(find.text('Identity'), findsNothing);
      device.passes = true;
      await tester.tap(find.byKey(VaultLockSheet.unlockKey));
      await tester.pumpAndSettle();
      expect(device.calls, ['check', 'check']);
      expect(find.text('Identity'), findsOneWidget);
    });

    testWidgets('asks once while moving inside, and again after leaving', (tester) async {
      await pump(
        tester,
        seed: (vault) => vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
      );
      await openVault(tester);
      await tester.tap(find.text('Identity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Passport'));
      await tester.pumpAndSettle();
      expect(device.calls, ['check']);
      await back(tester);
      await back(tester);
      await back(tester);
      // Back on More: locked again, and the window follows App lock (off).
      expect(device.private, isFalse);
      await tester.tap(find.descendant(of: find.byType(MorePage), matching: find.text('Vault')));
      await tester.pumpAndSettle();
      expect(device.calls, ['check', 'check']);
    });

    testWidgets('a phone with no screen lock opens it without asking', (tester) async {
      device.hasScreenLock = false;
      await pump(tester);
      await openVault(tester);
      expect(device.calls, isEmpty);
      expect(find.text('Identity'), findsOneWidget);
    });

    testWidgets('with App lock on and Vault lock off, it opens without asking', (tester) async {
      await pump(tester, appLock: true, settings: (db) => VaultLockSettingStore(db).save(on: false));
      // App lock asks first when Loopd opens.
      device.calls.clear();
      await openVault(tester);
      expect(device.calls, isEmpty);
      expect(find.text('Identity'), findsOneWidget);
    });
  });

  group('the Vault lock switch on More', () {
    testWidgets('stays on while App lock is off', (tester) async {
      final db = await pump(tester);
      await openMore(tester);
      await tapVaultLock(tester);
      expect(find.text('Turn on App lock first. Without it, the Vault always asks.'), findsOneWidget);
      expect(await VaultLockSettingStore(db).load(), isTrue);
    });

    testWidgets('turns off while App lock is on', (tester) async {
      final db = await pump(tester, appLock: true);
      await openMore(tester);
      await tapVaultLock(tester);
      expect(await VaultLockSettingStore(db).load(), isFalse);
    });
  });

  group('the Vault (10b, V2)', () {
    testWidgets('empty: More says so, and Choose a file adds the first document', (tester) async {
      final db = await pump(tester);
      await openMore(tester);
      expect(find.text('No documents yet'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(MorePage), matching: find.text('Vault')));
      await tester.pumpAndSettle();
      expect(find.text('Add your first document'), findsOneWidget);
      expect(find.text('None yet'), findsNWidgets(7));

      await tapShown(tester, find.byKey(VaultScreen.chooseFileKey));
      expect(files.calls, ['pick']);
      expect(find.text('PDF · 2 pages · 1.4 MB'), findsOneWidget);
      await tester.enterText(find.byKey(DocumentSheet.nameKey), 'Passport');
      await tester.pump();
      // No category yet: Save waits for one.
      await tester.tap(find.byKey(DocumentSheet.saveKey));
      await tester.pumpAndSettle();
      expect(await VaultEngine(db).documents(), isEmpty);
      await tester.tap(find.byKey(const ValueKey('vault-category-vault-identity')));
      await tester.pump();
      await tester.tap(find.byKey(DocumentSheet.saveKey));
      await tester.pumpAndSettle();

      final saved = (await VaultEngine(db).documents()).single;
      expect((saved.name, saved.categoryId, saved.file.id), ('Passport', 'vault-identity', 'aa11'));
      expect(find.text('Saved Passport to the Vault'), findsOneWidget);
      expect(find.text('1 document, encrypted on this phone'), findsOneWidget);
      expect(find.text('Passport'), findsOneWidget);
    });

    testWidgets('a picked file’s own name fills in the Name box', (tester) async {
      files.pickedName = 'passport-scan.pdf';
      await pump(tester);
      await openVault(tester);
      await tapShown(tester, find.byKey(VaultScreen.chooseFileKey));
      expect(find.text('passport-scan.pdf'), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(DocumentSheet.nameKey)).controller!.text, 'Passport scan');

      // A name typed over it stays when the file is changed.
      await tester.enterText(find.byKey(DocumentSheet.nameKey), 'My passport');
      await tester.tap(find.byKey(DocumentSheet.changeFileKey));
      await tester.pumpAndSettle();
      files.pickedName = 'old-passport.pdf';
      await tester.tap(find.byKey(DocumentSheet.chooseFileKey));
      await tester.pumpAndSettle();
      expect(find.text('old-passport.pdf'), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(DocumentSheet.nameKey)).controller!.text, 'My passport');
    });

    testWidgets('Take a photo from the empty Vault opens the camera', (tester) async {
      await pump(tester);
      await openVault(tester);
      await tapShown(tester, find.byKey(VaultScreen.takePhotoKey));
      expect(files.calls, ['photo']);
      expect(find.text('Photo · 210 KB'), findsOneWidget);
    });

    testWidgets('a file over 20 MB is refused with a plain message', (tester) async {
      files.failure = FileFailure.tooBig;
      await pump(tester);
      await openVault(tester);
      await tapShown(tester, find.byKey(VaultScreen.chooseFileKey));
      expect(find.text('That file is over 20 MB. Pick a smaller one.'), findsOneWidget);
      expect(find.byKey(DocumentSheet.chooseFileKey), findsOneWidget);
    });

    testWidgets('lists what expires soon, and More counts it', (tester) async {
      final now = DateTime.now();
      final soon = DateTime(now.year, now.month, now.day + 20);
      await pump(
        tester,
        seed: (vault) async {
          await vault.addDocument(
            pdf,
            DocumentInput(name: 'Bike insurance policy', categoryId: 'vault-insurance', expiresOn: soon),
          );
          await vault.addDocument(photo, const DocumentInput(name: 'PAN card', categoryId: 'vault-identity'));
        },
      );
      await openMore(tester);
      expect(find.text('2 documents · 1 expiring'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(MorePage), matching: find.text('Vault')));
      await tester.pumpAndSettle();
      expect(find.text('Expiring soon'), findsOneWidget);
      expect(find.text('20 days'), findsNWidgets(2));
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('PAN card'), findsOneWidget);
    });

    testWidgets('New category adds one and opens it', (tester) async {
      await pump(tester);
      await openVault(tester);
      await tester.scrollUntilVisible(find.byKey(VaultScreen.newCategoryKey), 200);
      await tester.tap(find.byKey(VaultScreen.newCategoryKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(LoopdCategoryForm.nameFieldKey), 'Property');
      await tester.pump();
      await tester.tap(find.text('Add category'));
      await tester.pumpAndSettle();
      expect(find.text('Property'), findsOneWidget);
      expect(find.byKey(VaultCategoryScreen.addKey), findsOneWidget);
      expect(find.textContaining('Add to Property'), findsOneWidget);
    });
  });

  group('a category (V3)', () {
    testWidgets('Add to Identity takes a photo already in Identity, then shows it', (tester) async {
      final db = await pump(tester);
      await openVault(tester);
      await tester.tap(find.text('Identity'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(VaultCategoryScreen.addKey));
      await tester.pumpAndSettle();
      // A small sheet asks only where the file comes from (owner, 12 Dec 2026).
      expect(find.text('Add a document'), findsNothing);
      await tester.tap(find.byKey(DocumentSheet.takePhotoKey));
      await tester.pumpAndSettle();
      // The new document's page: its name can be changed, Details and Share
      // wait until it is saved, and the expiry date sits in Share's place.
      expect(find.byType(NewDocumentScreen), findsOneWidget);
      expect(find.text('Details'), findsNothing);
      expect(find.text('Share'), findsNothing);
      expect(find.byKey(NewDocumentScreen.expiryKey), findsOneWidget);
      // The pencil puts the cursor in the name; a tap elsewhere takes it out.
      EditableTextState name() => tester.state<EditableTextState>(
        find.descendant(of: find.byKey(NewDocumentScreen.nameKey), matching: find.byType(EditableText)),
      );
      await tester.tap(find.byKey(NewDocumentScreen.editNameKey));
      await tester.pump();
      expect(name().widget.focusNode.hasFocus, isTrue);
      await tester.tapAt(tester.getCenter(find.byType(NewDocumentScreen)));
      await tester.pump();
      expect(name().widget.focusNode.hasFocus, isFalse);
      await tester.enterText(find.byKey(NewDocumentScreen.nameKey), 'PAN card');
      await tester.pump();
      await tester.tap(find.byKey(NewDocumentScreen.saveKey));
      await tester.pumpAndSettle();
      expect((await VaultEngine(db).documents()).single.categoryId, 'vault-identity');
      // Saved, it is the document as it shows from now on.
      expect(find.byType(NewDocumentScreen), findsNothing);
      expect(find.byType(DocumentScreen), findsOneWidget);
      expect(find.text('PAN card'), findsWidgets);
      expect(find.text('Details'), findsOneWidget);
    });

    testWidgets('swiping a document left deletes it, and Undo puts it back', (tester) async {
      late String id;
      final db = await pump(
        tester,
        seed: (vault) async =>
            id = await vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
      );
      await openVault(tester);
      await tester.tap(find.text('Identity'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Passport'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DocumentListRow.deleteKey(id)));
      await tester.pumpAndSettle();
      expect(await VaultEngine(db).documents(), isEmpty);
      expect(find.text('Deleted Passport'), findsOneWidget);
      expect(find.text('No documents yet'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await VaultEngine(db).documents()).single.id, id);
      expect(find.text('Passport'), findsOneWidget);
    });

    testWidgets('a document in Recent can be swiped away too', (tester) async {
      late String id;
      final db = await pump(
        tester,
        seed: (vault) async =>
            id = await vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
      );
      await openVault(tester);
      await tester.ensureVisible(find.text('Passport'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Passport'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DocumentListRow.deleteKey(id)));
      await tester.pumpAndSettle();
      expect(await VaultEngine(db).documents(), isEmpty);
      expect(find.text('Add your first document'), findsOneWidget);
    });

    testWidgets('shows Expired and the days left', (tester) async {
      final now = DateTime.now();
      await pump(
        tester,
        seed: (vault) async {
          await vault.addDocument(
            photo,
            DocumentInput(
              name: 'Office ID card',
              categoryId: 'vault-identity',
              expiresOn: DateTime(now.year, now.month, now.day - 3),
            ),
          );
          await vault.addDocument(
            pdf,
            DocumentInput(
              name: 'Driving licence',
              categoryId: 'vault-identity',
              expiresOn: DateTime(now.year, now.month, now.day + 19),
            ),
          );
        },
      );
      await openVault(tester);
      await tester.tap(find.text('Identity'));
      await tester.pumpAndSettle();
      expect(find.text('Expired'), findsOneWidget);
      expect(find.text('19 days'), findsOneWidget);
    });

    testWidgets('a default keeps its name; Edit changes only its looks', (tester) async {
      await pump(tester);
      await openVault(tester);
      await tester.tap(find.text('Identity'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(VaultCategoryScreen.editKey));
      await tester.pumpAndSettle();
      expect(find.byKey(LoopdCategoryForm.fixedNameKey), findsOneWidget);
      expect(find.byKey(VaultCategorySheet.deleteKey), findsNothing);
    });

    testWidgets('your own category is deleted only while empty', (tester) async {
      late String own;
      final db = await pump(
        tester,
        seed: (vault) async {
          own = await vault.addCategory(name: 'Property', colour: 7, icon: 'home');
          await vault.addDocument(pdf, DocumentInput(name: 'Sale deed', categoryId: own));
        },
      );
      await openVault(tester);
      await tester.scrollUntilVisible(find.text('Property'), 200);
      await tester.tap(find.text('Property'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(VaultCategoryScreen.editKey));
      await tester.pumpAndSettle();
      expect(find.text('Move or delete its documents first, then it can be deleted.'), findsOneWidget);
      await tester.tap(find.byKey(VaultCategorySheet.deleteKey), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect((await VaultEngine(db).categories()).map((k) => k.id), contains(own));
    });
  });

  group('a document (V6, V7)', () {
    Future<void> openPassport(WidgetTester tester) async {
      await openVault(tester);
      await tester.tap(find.text('Passport'));
      await tester.pumpAndSettle();
    }

    final expires = DateTime(DateTime.now().year + 4, 3, 14);

    testWidgets('opens its pages, with its expiry date', (tester) async {
      await pump(
        tester,
        seed: (vault) =>
            vault.addDocument(pdf, DocumentInput(name: 'Passport', categoryId: 'vault-identity', expiresOn: expires)),
      );
      await openPassport(tester);
      expect(files.opened, ['aa11']);
      expect(find.text('Identity · PDF · page 1 of 2'), findsOneWidget);
      expect(
        find.textContaining('Expires 14 Mar ${expires.year} · reminder on 28 Feb ${expires.year}'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Page 1 of 2'), findsOneWidget);
      await tester.fling(find.byKey(DocumentScreen.pagesKey), const Offset(-400, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Identity · PDF · page 2 of 2'), findsOneWidget);
    });

    testWidgets('Share asks once, then goes straight to the share sheet', (tester) async {
      await pump(
        tester,
        seed: (vault) => vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
      );
      await openPassport(tester);
      expect(find.text('Export a copy'), findsNothing);
      await tester.tap(find.byKey(DocumentScreen.shareKey));
      await tester.pumpAndSettle();
      expect(find.text('Share a readable copy?'), findsOneWidget);
      // Cancel shares nothing, and asks again next time.
      await tester.tap(find.byKey(ShareCopySheet.cancelKey));
      await tester.pumpAndSettle();
      expect(files.calls, isNot(contains('share')));

      await tester.tap(find.byKey(DocumentScreen.shareKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ShareCopySheet.shareKey));
      await tester.pumpAndSettle();
      expect(files.shares, ['Passport']);

      // Asked once: now straight to the share sheet.
      await tester.tap(find.byKey(DocumentScreen.shareKey));
      await tester.pumpAndSettle();
      expect(find.text('Share a readable copy?'), findsNothing);
      expect(files.shares, ['Passport', 'Passport']);
    });

    testWidgets('Share says when it could not open, and why a file cannot be shared', (tester) async {
      files.sheetOpens = false;
      await pump(
        tester,
        seed: (vault) => vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
        settings: (database) => VaultShareSettingStore(database).markAsked(),
      );
      await openPassport(tester);
      await tester.tap(find.byKey(DocumentScreen.shareKey));
      await tester.pump();
      expect(files.shares, ['Passport']);
      expect(find.text('Sharing could not open. Try again.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      files.shareFailure = FileFailure.missing;
      await tester.tap(find.byKey(DocumentScreen.shareKey));
      await tester.pump();
      expect(
        find.text('This file is not on this phone any more. Delete the document and add it again.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('a file no longer on the phone says so', (tester) async {
      files.openFailure = FileFailure.missing;
      await pump(
        tester,
        seed: (vault) => vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
      );
      await openPassport(tester);
      expect(
        find.text('This file is not on this phone any more. Delete the document and add it again.'),
        findsOneWidget,
      );
    });

    testWidgets('Details changes the name, category and expiry date', (tester) async {
      final db = await pump(
        tester,
        seed: (vault) =>
            vault.addDocument(pdf, DocumentInput(name: 'Passport', categoryId: 'vault-identity', expiresOn: expires)),
      );
      await openPassport(tester);
      await tester.tap(find.byKey(DocumentScreen.detailsKey));
      await tester.pumpAndSettle();
      expect(find.text('Document details'), findsOneWidget);
      expect(find.byKey(DocumentSheet.changeFileKey), findsNothing);
      await tester.enterText(find.byKey(DocumentSheet.nameKey), 'Old passport');
      await tester.tap(find.byKey(const ValueKey('vault-category-vault-other')));
      await tester.tap(find.byKey(DocumentSheet.clearExpiryKey));
      await tester.pump();
      await tester.tap(find.byKey(DocumentSheet.saveKey));
      await tester.pumpAndSettle();
      final saved = (await VaultEngine(db).documents()).single;
      expect((saved.name, saved.categoryId, saved.expiresOn), ('Old passport', 'vault-other', null));
      expect(find.text('Other · PDF · page 1 of 2'), findsOneWidget);
    });

    testWidgets('Delete leaves the page, and Undo puts it back', (tester) async {
      final db = await pump(
        tester,
        seed: (vault) => vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
      );
      await openPassport(tester);
      await tester.tap(find.byKey(DocumentScreen.detailsKey));
      await tester.pumpAndSettle();
      await tapShown(tester, find.byKey(DocumentSheet.deleteKey));
      expect(await VaultEngine(db).documents(), isEmpty);
      expect(find.text('Add your first document'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await VaultEngine(db).documents()).single.file.id, 'aa11');
    });
  });

  testWidgets('the start-up tidy keeps the Vault’s files with the tickets’', (tester) async {
    final tickets = FakeTicketFiles();
    await pump(
      tester,
      ticketFiles: tickets,
      seed: (vault) => vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'vault-identity')),
    );
    expect(tickets.kept.single, contains('aa11'));
  });

  test('a document’s name from its file’s name', () {
    expect(documentNameFrom('passport-scan.pdf'), 'Passport scan');
    expect(documentNameFrom('PAN_CARD.JPEG'), 'PAN CARD');
    expect(documentNameFrom('Rent agreement 2026.pdf'), 'Rent agreement 2026');
    expect(documentNameFrom('policy.v2.final.pdf'), 'Policy v2 final');
    expect(documentNameFrom('.pdf'), isNull);
    expect(documentNameFrom('${'a' * 80}.pdf')!.length, VaultRules.nameMax);
  });

  test('the reminder line under the expiry date', () {
    final now = DateTime(2026, 12, 11, 15);
    expect(reminderText(DateTime(2031, 3, 14), now), 'Reminder on 28 Feb 2031 at 9:00 am, 14 days before');
    expect(reminderText(DateTime(2026, 12, 20), now), 'Reminder tomorrow at 9:00 am');
    expect(reminderText(DateTime(2026, 12, 11), now), 'Expires today · no reminder');
    expect(reminderText(DateTime(2026, 12, 1), now), 'Already expired · no reminder');
  });
}
