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
import 'package:loopd/core/platform/place_finder.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/platform/vault_files.dart';
import 'package:loopd/core/settings/parking_setting.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/capture/capture.dart';
import 'package:loopd/features/parking/parking.dart';
import 'package:loopd/features/parking/presentation/found_slider.dart';

import '../../support/fake_place_finder.dart';
import '../../support/fake_vault_files.dart';
import '../../support/golden_fonts.dart';

/// Where did I park (mockups 33 to 33d) in both themes (Mac only). The place
/// and the photo are made up.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 30, 20, 30);
  final at = DateTime(2026, 12, 30, 18, 40);
  const place = (latitude: 10.5, longitude: 20.5, metres: 7.4);
  const photo = VaultFile(id: 'spot-photo', kind: VaultFileKind.image, pages: 1, bytes: 900);

  /// A pillar in a car park.
  Future<Uint8List> pillar() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawColor(const Color(0xFF39404F), BlendMode.src)
      ..drawRect(const Rect.fromLTWH(140, 20, 70, 148), Paint()..color = const Color(0xFFD8DCE6))
      ..drawRect(const Rect.fromLTWH(140, 118, 70, 18), Paint()..color = const Color(0xFFF5C542));
    final image = await recorder.endRecording().toImage(350, 190);
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }

  Future<void> pump(
    WidgetTester tester,
    Brightness brightness, {
    required Widget child,
    ParkedSpot? parked,
    PlaceStatus status = PlaceStatus.found,
    double height = 844,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final files = FakeVaultFiles();
    await tester.runAsync(() async {
      await ParkingStore(database).save(parked);
      files.pages = [await pillar()];
    });
    tester.view.physicalSize = Size(780, height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          vaultFilesProvider.overrideWithValue(files),
          placeFinderProvider.overrideWithValue(FakePlaceFinder()..status = status),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  }

  /// Opens [open]'s sheet over an empty page.
  Widget opener(void Function(BuildContext context) open) => Builder(
    builder: (context) => Center(
      child: TextButton(onPressed: () => open(context), child: const Text('open')),
    ),
  );

  Future<void> expectPicture(WidgetTester tester, String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

  for (final brightness in Brightness.values) {
    final theme = brightness.name;

    testWidgets('33 the + sheet, $theme', (tester) async {
      await pump(
        tester,
        brightness,
        child: opener(
          (context) => showCaptureSheet(context, onPaste: () {}, shortcuts: {CaptureShortcut.parked: () {}}),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectPicture(tester, 'parking_tile_$theme');
    });

    // The time in it is today's, so the spot is saved for the picture.
    testWidgets('33b place saved, $theme', (tester) async {
      final today = DateTime.now();
      await pump(
        tester,
        brightness,
        parked: ParkedSpot(at: DateTime(today.year, today.month, today.day, 18, 40), place: place),
        child: opener(showParkedSheet),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectPicture(tester, 'parking_saved_$theme');
    });

    testWidgets('33c no place, $theme', (tester) async {
      await pump(tester, brightness, status: PlaceStatus.notFound, child: opener(showParkedSheet));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectPicture(tester, 'parking_no_place_$theme');
    });

    for (final (name, spot) in [
      ('both', ParkedSpot(at: at, place: place, photo: photo)),
      ('place', ParkedSpot(at: at, place: place)),
      ('photo', ParkedSpot(at: at, photo: photo)),
    ]) {
      testWidgets('33d the card, $name, $theme', (tester) async {
        await pump(
          tester,
          brightness,
          height: 400,
          parked: spot,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Align(
              alignment: Alignment.topCenter,
              child: ParkedCard(clock: () => now),
            ),
          ),
        );
        if (spot.photo != null) {
          await tester.runAsync(
            () => precacheImage(tester.widget<Image>(find.byType(Image)).image, tester.element(find.byType(Image))),
          );
          await tester.pumpAndSettle();
        }
        await expectPicture(tester, 'parking_card_${name}_$theme');
        if (name != 'place') return;
        final slide = await tester.startGesture(tester.getCenter(find.byKey(FoundSlider.carKey)));
        await slide.moveBy(const Offset(30, 0));
        await slide.moveBy(const Offset(110, 0));
        await tester.pump();
        await expectPicture(tester, 'parking_card_sliding_$theme');
        await slide.up();
        await tester.pumpAndSettle();
      });
    }
  }
}
