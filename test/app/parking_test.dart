import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/parking_setting.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/features/parking/presentation/found_slider.dart';
import 'package:loopd/features/parking/presentation/parking_text.dart';

import '../support/fake_place_finder.dart';
import '../support/fake_ticket_files.dart';
import '../support/fake_usage_platform.dart';
import '../support/fake_vault_files.dart';
import '../support/find_toast.dart';
import '../support/pump_loopd_app.dart';

/// Where did I park (Phase 13, part 1, mockups 33 to 33d) in the whole app.
/// The place is made up.
void main() {
  const place = (latitude: 10.5, longitude: 20.5, metres: 7.4);
  const photo = VaultFile(id: 'spot-photo', kind: VaultFileKind.image, pages: 1, bytes: 900);

  late FakePlaceFinder finder;
  late FakeVaultFiles files;
  setUp(() {
    finder = FakePlaceFinder();
    files = FakeVaultFiles();
  });

  Future<AppDatabase> pump(WidgetTester tester, {ParkedSpot? parked, FakeTicketFiles? stored}) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    return pumpLoopdApp(
      tester,
      places: finder,
      vaultFiles: files,
      files: stored,
      seed: (database) => ParkingStore(database).save(parked),
    );
  }

  Future<void> tapParkedHere(WidgetTester tester, {bool settle = true}) async {
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parked here'));
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> slide(WidgetTester tester, double by) async {
    await tester.drag(find.byKey(FoundSlider.carKey), Offset(by, 0));
    await tester.pumpAndSettle();
  }

  testWidgets('one tap saves the place, and Today shows it', (tester) async {
    final database = await pump(tester);
    expect(find.byType(FoundSlider), findsNothing);
    await tapParkedHere(tester);
    expect(find.text('Place saved'), findsOneWidget);
    expect(find.textContaining('within 8 m'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(FoundSlider), findsOneWidget);
    expect(find.text('Just now'), findsOneWidget);
    final saved = await ParkingStore(database).load();
    expect(saved!.place, place);
    expect(saved.photo, isNull);

    await tester.tap(find.text('Open in Maps'));
    await tester.pumpAndSettle();
    expect(finder.opened, [(10.5, 20.5)]);
  });

  testWidgets('closing the sheet while it looks still saves the place', (tester) async {
    finder.hold = Completer<void>();
    final database = await pump(tester);
    await tapParkedHere(tester);
    expect(find.text('Finding your place…'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    finder.hold!.complete();
    await tester.pumpAndSettle();
    expect((await ParkingStore(database).load())!.place, place);
    expect(find.byType(FoundSlider), findsOneWidget);
  });

  testWidgets('a place not found after the sheet is closed says so', (tester) async {
    finder
      ..status = PlaceStatus.notFound
      ..hold = Completer<void>();
    final database = await pump(tester);
    await tapParkedHere(tester);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    finder.hold!.complete();
    await tester.pumpAndSettle();
    expect(findToast("Place not saved · Your place can't be found here"), findsOneWidget);
    expect(await ParkingStore(database).load(), isNull);
  });

  testWidgets('in a basement a photo does it, with no Open in Maps', (tester) async {
    finder.status = PlaceStatus.notFound;
    files.photo = photo;
    final database = await pump(tester);
    await tapParkedHere(tester);
    expect(find.text("Your place can't be found here"), findsOneWidget);
    expect(await ParkingStore(database).load(), isNull);
    await tester.tap(find.text('Take a photo'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Photo saved'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(FoundSlider), findsOneWidget);
    expect(find.text('Open in Maps'), findsNothing);
    final saved = await ParkingStore(database).load();
    expect(saved!.place, isNull);
    expect(saved.photo!.id, 'spot-photo');
  });

  /// Away in Android's settings and back.
  Future<void> leaveAndReturn(WidgetTester tester) async {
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
    await tester.pumpAndSettle();
  }

  testWidgets('with location off it opens the settings, and saves the place on coming back', (tester) async {
    finder.status = PlaceStatus.off;
    final database = await pump(tester);
    await tapParkedHere(tester);
    expect(find.text('Location is off on this phone'), findsOneWidget);
    await tester.tap(find.text('Turn on location'));
    await tester.pumpAndSettle();
    expect(finder.openedSettings, 1);
    // Back without turning it on: it still asks.
    await leaveAndReturn(tester);
    expect(find.text('Turn on location'), findsOneWidget);
    finder.status = PlaceStatus.found;
    await leaveAndReturn(tester);
    expect(find.text('Place saved'), findsOneWidget);
    expect((await ParkingStore(database).load())!.place, place);
  });

  testWidgets('Try again saves the place once it is found', (tester) async {
    finder.status = PlaceStatus.notFound;
    await pump(tester);
    await tapParkedHere(tester);
    // Only Try again looks again here.
    await leaveAndReturn(tester);
    expect(finder.finds, 1);
    finder.status = PlaceStatus.found;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Place saved'), findsOneWidget);
  });

  testWidgets('Allow location asks again, then opens the settings', (tester) async {
    finder.status = PlaceStatus.denied;
    final usage = FakeUsagePlatform(access: false);
    await pumpLoopdApp(tester, places: finder, usage: usage);
    await tapParkedHere(tester);
    expect(find.text("Loopd can't see your place"), findsOneWidget);
    await tester.tap(find.text('Allow location'));
    await tester.pumpAndSettle();
    expect(finder.finds, 2);
    expect(usage.openedAppInfo, 1);
    finder.status = PlaceStatus.found;
    await leaveAndReturn(tester);
    expect(find.text('Place saved'), findsOneWidget);
  });

  testWidgets('while parked, the tile opens that spot and replaces nothing', (tester) async {
    final at = DateTime.now().subtract(const Duration(minutes: 110));
    final database = await pump(
      tester,
      parked: ParkedSpot(at: at, place: place),
    );
    files.photo = photo;
    expect(find.text('1 h 50 min'), findsOneWidget);
    await tapParkedHere(tester);
    expect(finder.finds, 0);
    await tester.tap(find.text('Add a photo'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final saved = await ParkingStore(database).load();
    expect(saved!.at.millisecondsSinceEpoch, at.millisecondsSinceEpoch);
    expect(saved.place, place);
    expect(saved.photo!.id, 'spot-photo');
  });

  testWidgets('sliding the car across finds it, and Undo brings it back', (tester) async {
    final database = await pump(
      tester,
      parked: ParkedSpot(at: DateTime.now(), place: place, photo: photo),
    );
    await slide(tester, 90);
    expect(await ParkingStore(database).load(), isNotNull, reason: 'let go early');
    await slide(tester, 400);
    expect(await ParkingStore(database).load(), isNull);
    expect(find.byType(FoundSlider), findsNothing);
    expect(findToast('Found it · Place and photo deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await ParkingStore(database).load())!.photo!.id, 'spot-photo');
    expect(find.byType(FoundSlider), findsOneWidget);
  });

  testWidgets('a screen reader gets a plain Found it button', (tester) async {
    final semantics = tester.ensureSemantics();
    final database = await pump(
      tester,
      parked: ParkedSpot(at: DateTime.now(), place: place),
    );
    tester.semantics.performAction(find.semantics.byLabel('Found it'), SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(await ParkingStore(database).load(), isNull);
    semantics.dispose();
  });

  testWidgets('the start-up tidy keeps the photo while parked', (tester) async {
    final stored = FakeTicketFiles();
    await pump(
      tester,
      parked: ParkedSpot(at: DateTime.now(), photo: photo),
      stored: stored,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(stored.kept.single, {'spot-photo'});
  });

  testWidgets('no maps app says so', (tester) async {
    finder.hasMaps = false;
    await pump(
      tester,
      parked: ParkedSpot(at: DateTime.now(), place: place),
    );
    await tester.tap(find.text('Open in Maps'));
    await tester.pumpAndSettle();
    expect(findToast('There is no maps app on this phone'), findsOneWidget);
  });

  testWidgets('without Android there is no tile', (tester) async {
    finder.isAvailable = false;
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('Add anything'));
    await tester.pumpAndSettle();
    expect(find.text('Parked here'), findsNothing);
  });

  test('how long ago, and when', () {
    final now = DateTime(2026, 12, 30, 20, 30);
    for (final (at, ago, parked, saved) in [
      (DateTime(2026, 12, 30, 20, 30), 'Just now', 'Parked at 8:30 pm', 'Today, 8:30 pm'),
      // The phone's clock went back.
      (DateTime(2026, 12, 30, 20, 40), 'Just now', 'Parked at 8:40 pm', 'Today, 8:40 pm'),
      (DateTime(2026, 12, 30, 20, 5), '25 min', 'Parked at 8:05 pm', 'Today, 8:05 pm'),
      (DateTime(2026, 12, 30, 18, 40), '1 h 50 min', 'Parked at 6:40 pm', 'Today, 6:40 pm'),
      (DateTime(2026, 12, 30, 0, 30), '20 h', 'Parked at 12:30 am', 'Today, 12:30 am'),
      (DateTime(2026, 12, 29, 19, 30), '1 day', 'Parked yesterday at 7:30 pm', 'Yesterday, 7:30 pm'),
      (DateTime(2026, 12, 27, 9), '3 days', 'Parked on 27 Dec at 9:00 am', '27 Dec, 9:00 am'),
    ]) {
      expect(parkedForText(at, now), ago);
      expect(parkedAtText(at, now), parked);
      expect(savedAtText(at, now), saved);
    }
  });
}
