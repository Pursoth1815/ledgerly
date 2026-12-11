@Tags(['golden'])
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/vault_files.dart';
import 'package:loopd/core/security/device_auth.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/app_lock/app_lock.dart';
import 'package:loopd/features/vault/presentation/document_sheet.dart';
import 'package:loopd/features/vault/presentation/providers/vault_providers.dart'
    show vaultClockProvider, vaultDocumentsProvider;
import 'package:loopd/features/vault/presentation/vault_category_sheet.dart';
import 'package:loopd/features/vault/vault.dart';

import '../../support/fake_device_auth.dart';
import '../../support/fake_vault_files.dart';
import '../../support/golden_fonts.dart';

/// Visual tests for the Document Vault (round 33: 10b, 10e, V1 to V3 and V5
/// to V7, and Share), in both themes (Mac only). Every name and date is made up, as in
/// the mockups; today is 11 Dec 2026.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 11, 10);
  const passportFile = VaultFile(id: 'f1', kind: VaultFileKind.pdf, pages: 2, bytes: 1400000);

  /// A made-up page: grey lines and a photo block. It says nothing.
  Future<Uint8List> fakePage() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(600, 800);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFBFAF7));
    final blue = Paint()..color = const Color(0xFF1E3A8A);
    final grey = Paint()..color = const Color(0xFFC8CDD8);
    canvas.drawRect(const Rect.fromLTWH(48, 52, 260, 34), blue);
    canvas.drawRect(const Rect.fromLTWH(48, 124, 190, 232), Paint()..color = const Color(0xFFD9DEE8));
    for (var line = 0; line < 5; line++) {
      canvas.drawRect(Rect.fromLTWH(270, 130 + line * 40.0, line.isEven ? 260 : 190, 16), grey);
    }
    for (var line = 0; line < 6; line++) {
      canvas.drawRect(Rect.fromLTWH(48, 420 + line * 46.0, line.isEven ? 500 : 360, 16), grey);
    }
    final image = await recorder.endRecording().toImage(size.width.round(), size.height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  /// Adds a document as if on [added].
  Future<String> add(
    AppDatabase db,
    DateTime added,
    String name,
    String category, {
    VaultFile file = passportFile,
    DateTime? expires,
  }) => VaultEngine(
    db,
    clock: () => added,
  ).addDocument(file, DocumentInput(name: name, categoryId: category, expiresOn: expires));

  /// The full Vault of the mockups: 10b's Recent list, and Identity's four
  /// documents (V3).
  Future<void> seedFull(AppDatabase db) async {
    VaultFile photo(String id) => VaultFile(id: id, kind: VaultFileKind.image, pages: 1, bytes: 210000);
    await add(
      db,
      DateTime(2026, 10, 1),
      'Office ID card',
      'vault-identity',
      file: photo('f5'),
      expires: DateTime(2026, 12, 1),
    );
    await add(db, DateTime(2026, 10, 5), 'Driving licence', 'vault-identity', expires: DateTime(2026, 12, 30));
    await add(db, DateTime(2026, 10, 12), 'Health insurance card', 'vault-insurance', file: photo('f3'));
    await add(db, DateTime(2026, 10, 28), 'Rent agreement 2026', 'vault-finance');
    await add(db, DateTime(2026, 11, 2), 'PAN card', 'vault-identity', file: photo('f4'));
    await add(db, DateTime(2026, 11, 20), 'Bike insurance policy', 'vault-vehicle', expires: DateTime(2026, 12, 27));
    await add(
      db,
      DateTime(2026, 12, 11),
      'Passport',
      'vault-identity',
      file: passportFile,
      expires: DateTime(2031, 3, 14),
    );
  }

  Future<AppDatabase> pump(
    WidgetTester tester,
    Widget home,
    Brightness brightness, {
    bool seed = true,
    bool unlocks = true,
    List<Uint8List> pages = const [],
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    await VaultEngine(database).ensureDefaults();
    if (seed) await seedFull(database);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final files = FakeVaultFiles()
      ..picked = passportFile
      ..pickedName = 'passport-scan.pdf'
      ..pages = pages;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(const AppConfig(distribution: Distribution.personal)),
          appDatabaseProvider.overrideWithValue(database),
          initialAppLockProvider.overrideWithValue(const AppLockSettings()),
          deviceAuthProvider.overrideWithValue(FakeDeviceAuth()..passes = unlocks),
          vaultFilesProvider.overrideWithValue(files),
          vaultClockProvider.overrideWithValue(() => now),
          appLockClockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: home),
      ),
    );
    await tester.pumpAndSettle();
    return database;
  }

  /// A page with a button that opens [open], as a sheet over it.
  Widget opener(Future<void> Function(BuildContext context) open) => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(onPressed: () => open(context), child: const Text('open')),
      ),
    ),
  );

  Future<void> tapOpen(WidgetTester tester) async {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets('10b, the Vault, $name', (tester) async {
      await pump(tester, const VaultScreen(), brightness);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_$name.png'));
    });

    testWidgets('V1, the Vault locked, $name', (tester) async {
      await pump(tester, const VaultScreen(), brightness, unlocks: false);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_locked_$name.png'));
    });

    testWidgets('V2, the empty Vault, $name', (tester) async {
      await pump(tester, const VaultScreen(), brightness, seed: false);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_empty_$name.png'));
    });

    testWidgets('V3, a category, $name', (tester) async {
      await pump(tester, const VaultCategoryScreen(categoryId: 'vault-identity'), brightness);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_category_$name.png'));
    });

    testWidgets('V4, add a document, $name', (tester) async {
      await pump(tester, opener(showAddDocumentSheet), brightness);
      await tapOpen(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_add_$name.png'));
    });

    testWidgets('V5, a new document’s details, $name', (tester) async {
      await pump(
        tester,
        opener((context) => showAddDocumentSheet(context, categoryId: 'vault-identity', start: VaultSource.file)),
        brightness,
      );
      await tapOpen(tester);
      await tester.enterText(find.byKey(DocumentSheet.nameKey), 'Passport');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_add_details_$name.png'));
    });

    testWidgets('V6, document details, $name', (tester) async {
      late AppDatabase db;
      db = await pump(
        tester,
        opener((context) async {
          final passport = (await VaultEngine(db).documents()).firstWhere((d) => d.name == 'Passport');
          if (context.mounted) await showDocumentDetailsSheet(context, passport);
        }),
        brightness,
      );
      await tester.runAsync(() => tester.tap(find.text('open')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_edit_$name.png'));
    });

    testWidgets('V7, a document open, $name', (tester) async {
      final page = (await tester.runAsync(fakePage))!;
      await pump(tester, const _ByName('Passport'), brightness, pages: [page, page]);
      // Decode the page off the fake clock.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_document_$name.png'));
    });

    testWidgets('Share a readable copy (asked once), $name', (tester) async {
      final page = (await tester.runAsync(fakePage))!;
      await pump(tester, const _ByName('Passport'), brightness, pages: [page, page]);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      // The question is read from the database first.
      await tester.runAsync(() => tester.tap(find.byKey(DocumentScreen.shareKey)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_share_$name.png'));
    });

    testWidgets('10e, a new Vault category, $name', (tester) async {
      await pump(tester, opener(showVaultCategorySheet), brightness);
      await tapOpen(tester);
      await tester.enterText(find.byType(TextField), 'Property');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/vault_category_new_$name.png'));
    });
  }
}

/// Opens the document called [name], once the Vault's list is loaded.
class _ByName extends ConsumerWidget {
  const _ByName(this.name);

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(vaultDocumentsProvider).value;
    final id = documents?.where((d) => d.name == name).firstOrNull?.id;
    return id == null ? const SizedBox.shrink() : DocumentScreen(documentId: id);
  }
}
