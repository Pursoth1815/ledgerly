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
import 'package:loopd/core/platform/journey_platform.dart';
import 'package:loopd/core/platform/screen_brightness.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/shows/show_types.dart';
import 'package:loopd/core/shows/shows_engine.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../../support/fake_journey_platform.dart';
import '../../support/fake_ticket_files.dart';
import '../../support/golden_fonts.dart';
import '../../support/show_email.dart';
import 'ticket_page_test.dart' show FakeScreenBrightness;

/// Visual tests for Travel (mockups 6, 6b, 6c and T1 to T7), in both themes (Mac only),
/// and on a small phone with large text. Everything is made up, as in the
/// mockups.
void main() {
  setUpAll(loadGoldenFonts);

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 10);

  late TravelEngine travel;
  late String plannedId;
  late String trainId;
  late String busId;
  late FakeTicketFiles files;

  /// Show ticket reads its page in the background: wait until the page is
  /// on screen and drawn, however busy the machine is, before the picture.
  Future<void> waitForPage(WidgetTester tester) async {
    final page = find.byType(Image);
    for (var i = 0; i < 100 && page.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(page, findsOneWidget, reason: 'the ticket page never came');
    // The page's own image, at the width it is drawn.
    await tester.runAsync(() => precacheImage(tester.widget<Image>(page).image, tester.element(page)));
    await tester.pumpAndSettle();
  }

  /// A made-up ticket page: grey lines and a block that only looks like a
  /// code. It says nothing.
  Future<Uint8List> fakePage() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(600, 800);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
    final dark = Paint()..color = const Color(0xFF2D2D2D);
    final grey = Paint()..color = const Color(0xFFCFCFCF);
    canvas.drawRect(const Rect.fromLTWH(40, 48, 300, 22), dark);
    canvas.drawRect(const Rect.fromLTWH(40, 86, 200, 16), grey);
    for (var i = 0; i < 7; i++) {
      for (var j = 0; j < 7; j++) {
        if ((i * 7 + j * 3 + i * j) % 3 == 0) {
          canvas.drawRect(Rect.fromLTWH(400 + i * 22.0, 40 + j * 22.0, 22, 22), dark);
        }
      }
    }
    for (var line = 0; line < 12; line++) {
      canvas.drawRect(Rect.fromLTWH(40, 6 * 40 + line * 40.0, line.isEven ? 13 * 40 : 9.5 * 40, 14), grey);
    }
    final image = await recorder.endRecording().toImage(size.width.round(), size.height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  Future<void> pump(
    WidgetTester tester,
    Widget Function() home, {
    Brightness brightness = Brightness.dark,
    bool small = false,
    bool trainFile = false,
    bool sms = false,
    bool shows = false,
  }) async {
    files = FakeTicketFiles();
    if (trainFile) files.pages = [(await tester.runAsync(fakePage))!];
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    travel = TravelEngine(database, clock: () => now);
    trainId = await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60 + 30,
        number: '12653',
        travelClass: 'SL',
        coach: 'S7',
        seat: '80',
        berth: 'UB',
        reference: '4100000001',
        file: trainFile ? const TicketFile(id: 'f1', kind: TicketFileKind.pdf) : null,
      ),
    );
    busId = await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Trichy',
        to: 'Chennai',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60 + 30,
        number: '700A',
        operator: 'TNSTC',
        seat: '14',
      ),
    );
    if (sms) {
      // Made up: the chart SMS for the train and the travel-day SMS for the bus.
      await travel.addExtras(trainId, const TicketExtras(chartPrepared: true, boardingFrom: 'MSB'));
      await travel.addExtras(
        busId,
        const TicketExtras(vehicle: 'TN00N0000', conductorPhone: '9000000001', platform: '4'),
      );
    }
    plannedId = await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: true,
        from: 'MAS',
        to: 'CBE',
        date: DateTime(2026, 11, 27),
        quota: TripQuota.tatkal,
        tatkalClass: TatkalClass.nonAc,
      ),
    );
    await travel.add(
      TripInput(
        kind: TripKind.bus,
        planned: false,
        from: 'Chennai',
        to: 'Trichy',
        date: DateTime(2026, 11, 9),
        departMinute: 22 * 60,
        number: '700A',
        operator: 'TNSTC',
      ),
    );
    await travel.add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MAS',
        to: 'SBC',
        date: DateTime(2026, 11, 8),
        departMinute: 6 * 60,
        number: '12675',
        travelClass: '3E',
        coach: 'M2',
        seat: '40',
      ),
    );
    if (shows) {
      final booked = ShowsEngine(database, clock: () => DateTime(2026, 11, 1));
      for (final (day, id, title) in [(20, 'LOOPDEX', 'Moonlit Harbour (UA13+)'), (7, 'LOOPDX2', 'Paper Boats (U)')]) {
        await booked.ingest(
          showEmailOn(DateTime(2026, 11, day), bookingId: id, title: title),
          receivedAt: now,
        );
      }
      for (final show in await booked.pending()) {
        await booked.setStatus(show.id, ShowStatus.saved);
      }
    }
    if (small) {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    } else {
      tester.view.physicalSize = const Size(1100, 2340);
      tester.view.devicePixelRatio = 2.75;
    }
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          travelEngineProvider.overrideWithValue(travel),
          screenBrightnessProvider.overrideWithValue(FakeScreenBrightness()),
          ticketFilesProvider.overrideWithValue(files),
          journeyPlatformProvider.overrideWithValue(FakeJourneyPlatform()),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: home()),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
  }

  Widget list() => TicketsScreen(clock: () => now);
  Widget planned() => PlannedTripPage(tripId: plannedId, clock: () => now);
  Widget train() => TicketPage(tripId: trainId, clock: () => now);
  Widget bus() => TicketPage(tripId: busId, clock: () => now);
  Widget show() => ShowTicketPage(tripId: trainId, clock: () => now);
  Widget week() => Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [TripsWeekCard(clock: () => now)],
    ),
  );

  BuildContext page(WidgetTester tester) => tester.element(find.byType(Scaffold).first);

  Future<void> showSheet(WidgetTester tester, {Trip? trip}) async {
    showTripSheet(page(tester), trip: trip, clock: () => now).ignore();
    await tester.pumpAndSettle();
  }

  /// A ticket PDF shared into Loopd, with [text] as Android's reader gives
  /// it (T10 to T12). Made up, in the IRCTC and SETC layouts.
  Future<void> showPdf(WidgetTester tester, String text) async {
    files.texts['f9'] = text;
    showTripSheet(
      page(tester),
      file: const TicketFile(id: 'f9', kind: TicketFileKind.pdf),
      clock: () => now,
    ).ignore();
    await tester.pumpAndSettle();
  }

  String irctc(String pnr) =>
      '''
Electronic Reservation Slip (ERS)-Normal User
Booked from To
CHENNAI EGMORE (MS) CHENNAI EGMORE (MS) TIRUCHCHIRAPALI (TPJ)
Start Date* 26-Nov-2026 Departure* 23:30 26-Nov-2026 Arrival* 05:10 27-Nov-2026
PNR Train No./Name Class
$pnr 12653/ROCKFORT EXP SLEEPER CLASS (SL)
Passenger Details
# Name Age Gender Booking Status Current Status
1. ASHA KUMAR 34 F CNF/S7/80/UPPER CNF/S7/80/UPPER
''';

  const setc = '''
E-Ticket/Reservation Voucher
Corporation : SETC PNR Number : T00000000
Date of Journey : 28/11/2026 Route No : 852UD
Service Start Time : 21:30:00 Hrs.
Passenger Start Point : TRICHY Passenger End Point : CHENNAI
Passenger Pickup Point : CENTRAL BUS STAND BAY 4 Passenger Pickup Time : 28/11/2026 22:00
Seat No/s : 5LB
''';

  for (final brightness in Brightness.values) {
    final name = brightness.name;
    Future<void> matches(String screen) =>
        expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${screen}_$name.png'));

    testWidgets('1, Trips this week, $name', (tester) async {
      await pump(tester, week, brightness: brightness);
      await matches('trips_week');
    });

    testWidgets('1, Trips this week after the SMS, $name', (tester) async {
      await pump(tester, week, brightness: brightness, sms: true);
      await matches('trips_week_sms');
    });

    testWidgets('6, Travel, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await matches('tickets');
    });

    testWidgets('29b, Travel with shows, $name', (tester) async {
      await pump(tester, list, brightness: brightness, shows: true);
      await matches('tickets_shows');
    });

    testWidgets('29b, only shows, $name', (tester) async {
      await pump(tester, list, brightness: brightness, shows: true);
      await tester.tap(find.text('Shows'));
      await tester.pumpAndSettle();
      await matches('tickets_shows_only');
    });

    testWidgets('29k, an earlier trip on its way out, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      final finger = await tester.startGesture(tester.getCenter(find.text('Chennai → Trichy')));
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(const Offset(-120, 0));
      await tester.pump();
      await matches('tickets_thrown');
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('T1, Add trip, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showSheet(tester);
      await tester.enterText(find.byKey(TripSheet.fromKey), 'MS');
      await tester.enterText(find.byKey(TripSheet.toKey), 'TPJ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await matches('trip_sheet');
    });

    testWidgets('T2, Plan a trip, Tatkal Non-AC, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showSheet(tester, trip: await tester.runAsync<Trip?>(() => travel.trip(plannedId)));
      await matches('trip_sheet_planned');
    });

    testWidgets('T3, a planned trip, $name', (tester) async {
      await pump(tester, planned, brightness: brightness);
      await matches('planned_trip');
    });

    testWidgets('6b, a train ticket, with its arrival time, $name', (tester) async {
      await pump(tester, train, brightness: brightness);
      await matches('ticket_train');
      await tester.runAsync(() => travel.setArrival(trainId, 5 * 60 + 10));
      await tester.pumpAndSettle();
      await matches('ticket_train_arrival');
    });

    testWidgets('6b, a train ticket on the lock screen, $name', (tester) async {
      await pump(tester, train, brightness: brightness);
      await tester.scrollUntilVisible(find.text('The ticket stays on the lock screen until you press Done.'), 200);
      await tester.pumpAndSettle();
      await matches('ticket_train_reminders');
    });

    testWidgets('T7, Allow alarms, $name', (tester) async {
      await pump(tester, train, brightness: brightness);
      showAllowAlarmsSheet(page(tester)).ignore();
      await tester.pumpAndSettle();
      await matches('alarm_sheet');
    });

    testWidgets('6c, a bus ticket, before and after its travel-day SMS, $name', (tester) async {
      await pump(tester, bus, brightness: brightness);
      await matches('ticket_bus');
      // Made up: the bus number, platform and conductor's phone.
      await tester.runAsync(
        () => travel.addExtras(
          busId,
          const TicketExtras(vehicle: 'TN00N0000', conductorPhone: '9000000001', platform: '4'),
        ),
      );
      await tester.pumpAndSettle();
      await matches('ticket_bus_sms');
    });

    testWidgets('6b, a train ticket after its chart SMS, $name', (tester) async {
      await pump(tester, train, brightness: brightness);
      await tester.runAsync(
        () => travel.addExtras(trainId, const TicketExtras(chartPrepared: true, boardingFrom: 'MSB')),
      );
      await tester.pumpAndSettle();
      await matches('ticket_train_sms');
    });

    testWidgets('T1, a ticket with its PDF attached, $name', (tester) async {
      await pump(tester, list, brightness: brightness, trainFile: true);
      await showSheet(tester, trip: await tester.runAsync<Trip?>(() => travel.trip(trainId)));
      await tester.scrollUntilVisible(
        find.text('Kept encrypted on this phone'),
        200,
        scrollable: find.descendant(of: find.byType(TripSheet), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await matches('trip_sheet_file');
    });

    testWidgets('T10, a train ticket filled in from its PDF, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showPdf(tester, irctc('4100000002'));
      await matches('trip_sheet_pdf');
    });

    testWidgets('T10, a bus ticket filled in from its PDF, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showPdf(tester, setc);
      await matches('trip_sheet_pdf_bus');
    });

    testWidgets('T11, a PDF for a ticket already saved, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showPdf(tester, irctc('4100000001'));
      await matches('trip_sheet_pdf_saved');
    });

    testWidgets('T12, a PDF it could not read, $name', (tester) async {
      await pump(tester, list, brightness: brightness);
      await showPdf(tester, '');
      await matches('trip_sheet_pdf_unread');
    });

    testWidgets('6b, a train ticket with its PDF, $name', (tester) async {
      await pump(tester, train, brightness: brightness, trainFile: true);
      await matches('ticket_train_file');
    });

    testWidgets('T6, Show ticket, the ticket PDF, $name', (tester) async {
      await pump(tester, show, brightness: brightness, trainFile: true);
      await waitForPage(tester);
      await matches('show_ticket');
    });
  }

  testWidgets('6 and T2 on a small phone with large text', (tester) async {
    await pump(tester, list, small: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/tickets_small.png'));
    await showSheet(tester, trip: await tester.runAsync<Trip?>(() => travel.trip(plannedId)));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/trip_sheet_planned_small.png'));
  });

  testWidgets('6c after its travel-day SMS on a small phone with large text', (tester) async {
    await pump(tester, bus, small: true);
    await tester.runAsync(
      () => travel.addExtras(
        busId,
        const TicketExtras(vehicle: 'TN00N0000', conductorPhone: '9000000001', platform: '4'),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/ticket_bus_sms_small.png'));
  });

  testWidgets('1, Trips this week on a small phone with large text', (tester) async {
    await pump(tester, week, small: true, sms: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/trips_week_small.png'));
  });

  testWidgets('6b and T6 on a small phone with large text', (tester) async {
    await pump(tester, train, small: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/ticket_train_small.png'));
    await pump(tester, show, small: true, trainFile: true);
    await waitForPage(tester);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/show_ticket_small.png'));
  });
}
