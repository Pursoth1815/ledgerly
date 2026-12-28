import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/features/capture/capture.dart';
import 'package:loopd/features/tickets/tickets.dart';
import 'package:loopd/features/vault/presentation/document_sheet.dart';

import '../support/fake_ticket_files.dart';
import '../support/pump_loopd_app.dart';

/// A PDF or photo shared from another app (V9: Ticket or Document), and
/// the start sweep, in the whole app. Everything is made up.
void main() {
  const pdf = SharedStoredFile(id: 'f2', isPdf: true, pages: 1, bytes: 210000, name: 'e-ticket-24-dec.pdf');
  const photo = SharedStoredFile(id: 'f3', isPdf: false, pages: 1, bytes: 2300000);

  /// The app, as on a phone, with the Vault's categories.
  Future<AppDatabase> pump(WidgetTester tester, FakeTicketFiles files, {Future<void> Function(AppDatabase)? seed}) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    return pumpLoopdApp(
      tester,
      files: files,
      seed: (database) async {
        await VaultEngine(database).ensureDefaults();
        await seed?.call(database);
      },
    );
  }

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
    await pump(tester, files, seed: aTicketWithAFile);
    await settle(tester);
    expect(files.kept, [
      {'f1'},
    ]);
  });

  testWidgets('a shared PDF asks Ticket or Document, with its name and size', (tester) async {
    final files = FakeTicketFiles()..shared = (file: pdf, failure: null);
    await pump(tester, files);
    await settle(tester);
    expect(find.byType(SaveToLoopdSheet), findsOneWidget);
    expect(find.text('e-ticket-24-dec.pdf'), findsOneWidget);
    expect(find.text('PDF · 1 page · 210 KB'), findsOneWidget);
    expect(find.text('Ticket'), findsOneWidget);
    expect(find.text('Document'), findsOneWidget);
  });

  testWidgets('Ticket opens a new ticket with it attached, saved only on Save', (tester) async {
    final files = FakeTicketFiles()..shared = (file: pdf, failure: null);
    final database = await pump(tester, files);
    await settle(tester);
    await tester.tap(find.text('Ticket'));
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

  testWidgets('Document opens Add a document with it, named from the file, saved on Save', (tester) async {
    final files = FakeTicketFiles()..shared = (file: pdf, failure: null);
    final database = await pump(tester, files);
    await settle(tester);
    await tester.tap(find.text('Document'));
    await settle(tester);
    expect(find.byType(DocumentSheet), findsOneWidget);
    expect(find.text('E ticket 24 dec'), findsOneWidget);
    expect(await VaultEngine(database).documents(), isEmpty);
    await tester.tap(find.byKey(const ValueKey('vault-category-vault-other')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(DocumentSheet.saveKey));
    await tester.tap(find.byKey(DocumentSheet.saveKey));
    await tester.pumpAndSettle();
    final saved = (await VaultEngine(database).documents()).single;
    expect(saved.name, 'E ticket 24 dec');
    expect(saved.categoryId, 'vault-other');
    expect(saved.file.id, 'f2');
    expect(saved.file.bytes, 210000);
    await settle(tester);
  });

  testWidgets('a shared photo with no name, closed, saves nothing', (tester) async {
    final files = FakeTicketFiles()..shared = (file: photo, failure: null);
    final database = await pump(tester, files);
    await settle(tester);
    expect(find.text('Shared photo'), findsOneWidget);
    expect(find.text('Photo · 2.3 MB'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await settle(tester);
    expect(find.byType(SaveToLoopdSheet), findsNothing);
    expect(find.byType(TripSheet), findsNothing);
    expect(await database.select(database.trips).get(), isEmpty);
    expect(await VaultEngine(database).documents(), isEmpty);
  });

  testWidgets('a shared file that cannot be kept says why', (tester) async {
    final files = FakeTicketFiles()..shared = (file: null, failure: FileFailure.unsupported);
    await pump(tester, files);
    await tester.pumpAndSettle();
    expect(find.text('Pick a PDF or a photo of the ticket.'), findsOneWidget);
    expect(find.byType(TripSheet), findsNothing);
    await settle(tester);
  });
}
