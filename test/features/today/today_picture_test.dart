@Tags(['golden'])
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/platform/vault_files.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/core/settings/profile_photo_setting.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/today/today.dart';

import '../../support/fake_vault_files.dart';
import '../../support/golden_fonts.dart';

/// Today's greeting with a profile picture (owner, 13 Dec 2026, option F of
/// round 37, `TodayProfileOptions.dc.html`). The picture is drawn here: a
/// made-up stand-in, never a real photo.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 10);
  // A new file id for each test: the avatar keeps each picture it opened, and
  // one opened in an earlier test never finishes in the next.
  var shown = 0;
  VaultFile photo() => VaultFile(id: 'profile-photo-${shown++}', kind: VaultFileKind.image, pages: 1, bytes: 2048);

  /// A warm circle with a lighter head, as a stand-in picture.
  Future<Uint8List> standIn(WidgetTester tester) async => (await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    const size = 240.0;
    Canvas(recorder)
      ..drawRect(
        const Rect.fromLTWH(0, 0, size, size),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF7B267), Color(0xFFF4845F), Color(0xFFC0577A)],
          ).createShader(const Rect.fromLTWH(0, 0, size, size)),
      )
      ..drawCircle(const Offset(size / 2, size * 0.4), size * 0.19, Paint()..color = const Color(0xFFFFE3CC))
      ..drawOval(
        Rect.fromLTWH(size * 0.12, size * 0.66, size * 0.76, size * 0.6),
        Paint()..color = const Color(0xFF3B2F4A),
      );
    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png!.buffer.asUint8List();
  }))!;

  Future<FakeVaultFiles> pump(
    WidgetTester tester, {
    required Brightness brightness,
    VaultFile? picture,
    FileFailure? openFailure,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => now);
    await ledger.ensureDefaults();
    await ProfilePhotoStore(database).save(picture);
    final files = FakeVaultFiles()
      ..pages = [await standIn(tester)]
      ..openFailure = openFailure;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          vaultFilesProvider.overrideWithValue(files),
          initialProfileNameProvider.overrideWithValue('Asha Kumar'),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: TodayScreen(onBackUp: (_) async {}, clock: () => now),
        ),
      ),
    );
    // The picture is opened from the file store outside the test's clock.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pumpAndSettle();
    return files;
  }

  for (final brightness in Brightness.values) {
    testWidgets('Today with a profile picture, ${brightness.name}', (tester) async {
      await pump(tester, brightness: brightness, picture: photo());
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_picture_${brightness.name}.png'));
    });
  }

  testWidgets('the picture opens Profile', (tester) async {
    await pump(tester, brightness: Brightness.dark, picture: photo());
    expect(find.byKey(TodayScreen.pictureKey), findsOneWidget);
    expect(find.bySemanticsLabel('Hi Asha'), findsOneWidget);
    await tester.tap(find.byKey(TodayScreen.pictureKey));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsOneWidget, reason: 'nothing is filled in yet');
  });

  testWidgets('with no picture, the greeting is one line, as before', (tester) async {
    await pump(tester, brightness: Brightness.dark);
    expect(find.byKey(TodayScreen.pictureKey), findsNothing);
    expect(find.bySemanticsLabel('Hi Asha'), findsOneWidget);
  });

  // Owner, 13 Dec 2026: after a start, the picture stayed the empty person.
  testWidgets('a picture that cannot be opened at first is tried again', (tester) async {
    final files = await pump(
      tester,
      brightness: Brightness.dark,
      picture: photo(),
      openFailure: FileFailure.unreadable,
    );
    files.openFailure = null;
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(TodayScreen.pictureKey), matching: find.byType(Image)), findsOneWidget);
    expect(files.opened, hasLength(2));
  });
}
