import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/features/travel/travel.dart';

import '../support/fake_ticket_files.dart';
import '../support/pump_loopd_app.dart';

/// A ticket PDF or photo shared from another app, and the start sweep, in
/// the whole app. Everything is made up.
void main() {
  const pdf = TicketFile(id: 'f2', kind: TicketFileKind.pdf);

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> aTicketWithAFile(AppDatabase database) async {
    await TravelEngine(database).add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2030, 1, 9),
        departMinute: 600,
        file: const TicketFile(id: 'f1', kind: TicketFileKind.image),
      ),
    );
  }

  testWidgets('at start, every file but the ones trips use is swept', (tester) async {
    final files = FakeTicketFiles();
    await pumpLoopdApp(tester, files: files, seed: aTicketWithAFile);
    await settle(tester);
    expect(files.kept, [
      {'f1'},
    ]);
  });

  testWidgets('a shared PDF opens a new ticket with it attached, saved only on Save', (tester) async {
    final files = FakeTicketFiles()..shared = (file: pdf, failure: null);
    final database = await pumpLoopdApp(tester, files: files);
    await settle(tester);
    expect(find.byType(TripSheet), findsOneWidget);
    expect(find.text('Add trip'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ticket PDF · 1 page'),
      200,
      scrollable: find.descendant(of: find.byType(TripSheet), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('Kept encrypted on this phone'), findsOneWidget);
    expect(await database.select(database.trips).get(), isEmpty);
  });

  testWidgets('a shared file that cannot be kept says why', (tester) async {
    final files = FakeTicketFiles()..shared = (file: null, failure: FileFailure.unsupported);
    await pumpLoopdApp(tester, files: files);
    await tester.pumpAndSettle();
    expect(find.text('Pick a PDF or a photo of the ticket.'), findsOneWidget);
    expect(find.byType(TripSheet), findsNothing);
    await settle(tester);
  });
}
