import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/shows/show_types.dart';
import 'package:loopd/core/shows/shows_engine.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/core/vault/vault_types.dart';
import 'package:loopd/features/tickets/tickets.dart';
import 'package:loopd/features/vault/vault.dart';

import '../support/fake_device_auth.dart';
import '../support/fake_journey_platform.dart';
import '../support/pump_loopd_app.dart';
import '../support/show_email.dart';

/// The app's side of the journey notifications (ADR 0008, mockups T7 and
/// T8), in the whole app. Everything is made up.
void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  late String ticketId;

  /// A ticket still to come, with its PDF.
  Future<void> aTicket(AppDatabase database) async {
    ticketId = await TravelEngine(database).add(
      TripInput(
        kind: TripKind.train,
        planned: false,
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2030, 1, 9),
        departMinute: 23 * 60 + 30,
        number: '12653',
        file: const TicketFile(id: 'f1', kind: TicketFileKind.pdf),
      ),
    );
  }

  testWidgets('every saved ticket is sent to Kotlin at the start', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(tester, journeys: journeys, seed: aTicket);
    await settle(tester);
    expect(journeys.synced.last.map((notice) => notice.tripId), [ticketId]);
    expect(journeys.synced.last.single.kicker, 'TRAIN 12653');
  });

  testWidgets('with a ticket to come, notifications are asked, then Allow alarms, once', (tester) async {
    final journeys = FakeJourneyPlatform(needsPermission: true, exact: false);
    await pumpLoopdApp(tester, journeys: journeys, seed: aTicket);
    await settle(tester);
    expect(journeys.permissionAsks, 1);
    expect(find.byType(AllowAlarmsSheet), findsOneWidget);
    expect(find.text('Ring on time'), findsOneWidget);
    expect(journeys.asked, isTrue);

    await tester.tap(find.byKey(AllowAlarmsSheet.notNowKey));
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);
    expect(journeys.settingsOpened, 0);

    // Coming back to Loopd asks nothing again.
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
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);
    expect(journeys.permissionAsks, 1);
  });

  testWidgets('Open Android settings opens Alarms & reminders', (tester) async {
    final journeys = FakeJourneyPlatform(exact: false);
    await pumpLoopdApp(tester, journeys: journeys, seed: aTicket);
    await settle(tester);
    await tester.tap(find.byKey(AllowAlarmsSheet.openKey));
    await settle(tester);
    expect(journeys.settingsOpened, 1);
  });

  testWidgets('nothing is asked with no ticket, once asked, or when alarms are allowed', (tester) async {
    final none = FakeJourneyPlatform(needsPermission: true, exact: false);
    await pumpLoopdApp(tester, journeys: none);
    await settle(tester);
    expect(none.permissionAsks, 0);
    expect(find.byType(AllowAlarmsSheet), findsNothing);

    final asked = FakeJourneyPlatform(exact: false, asked: true);
    await pumpLoopdApp(tester, journeys: asked, seed: aTicket);
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);

    final allowed = FakeJourneyPlatform();
    await pumpLoopdApp(tester, journeys: allowed, seed: aTicket);
    await settle(tester);
    expect(find.byType(AllowAlarmsSheet), findsNothing);
    expect(allowed.asked, isFalse);
  });

  group('a show (29p)', () {
    late String showId;
    Future<void> aShow(AppDatabase database, ShowStatus status) async {
      final shows = ShowsEngine(database);
      await shows.ingest(showEmailOn(DateTime(2030, 1, 9)), receivedAt: DateTime.now());
      showId = (await shows.pending()).single.id;
      await shows.setStatus(showId, status);
    }

    testWidgets('asks for notifications, and its notification opens its ticket over Tickets', (tester) async {
      final journeys = FakeJourneyPlatform(needsPermission: true);
      await pumpLoopdApp(tester, journeys: journeys, seed: (database) => aShow(database, ShowStatus.saved));
      await settle(tester);
      expect(journeys.permissionAsks, 1);
      expect(journeys.synced.last.single.kicker, 'BOOKMYSHOW');

      journeys.opened = 'show:$showId';
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.byType(ShowTicketView), findsOneWidget);
      expect(find.byType(TicketsScreen), findsOneWidget);
    });

    testWidgets('deleted since, its notification opens the Tickets list only', (tester) async {
      final journeys = FakeJourneyPlatform();
      await pumpLoopdApp(
        tester,
        journeys: journeys,
        seed: (database) async {
          await aShow(database, ShowStatus.deleted);
          journeys.opened = 'show:$showId';
        },
      );
      await settle(tester);
      expect(find.byType(TicketsScreen), findsOneWidget);
      expect(find.byType(ShowTicketView), findsNothing);
    });
  });

  testWidgets('a tap on the notification opens the ticket', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aTicket(database);
        journeys.opened = 'trip:$ticketId';
      },
    );
    await settle(tester);
    expect(find.byType(TicketPage), findsOneWidget);
    expect(find.byType(ShowTicketPage), findsNothing);
  });

  testWidgets('Show ticket opens the ticket PDF over its page', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aTicket(database);
        journeys.opened = 'show:$ticketId';
      },
    );
    await settle(tester);
    expect(find.byType(ShowTicketPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(ShowTicketPage))).pop();
    await settle(tester);
    expect(find.byType(TicketPage), findsOneWidget);
  });

  late String plannedId;

  /// A planned train to book, with no ticket yet.
  Future<void> aPlannedTrip(AppDatabase database) async {
    plannedId = await TravelEngine(database)
        .add(TripInput(kind: TripKind.train, planned: true, from: 'MS', to: 'MDU', date: DateTime(2030, 1, 9)));
  }

  testWidgets('every planned trip is sent to Kotlin for its Book by reminder', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(tester, journeys: journeys, seed: aPlannedTrip);
    await settle(tester);
    expect(journeys.bookBySynced.last.map((notice) => notice.tripId), [plannedId]);
    expect(journeys.bookBySynced.last.single.headline, 'Book today');
  });

  testWidgets('with only a planned trip, notifications are asked too', (tester) async {
    final journeys = FakeJourneyPlatform(needsPermission: true);
    await pumpLoopdApp(tester, journeys: journeys, seed: aPlannedTrip);
    await settle(tester);
    expect(journeys.permissionAsks, 1);
  });

  testWidgets('a tap on the Book by reminder opens the planned trip', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aPlannedTrip(database);
        journeys.opened = 'trip:$plannedId';
      },
    );
    await settle(tester);
    expect(find.byType(PlannedTripPage), findsOneWidget);
    expect(find.byType(TripSheet), findsNothing);
  });

  testWidgets('I booked it opens the sheet to add the ticket, over the planned trip', (tester) async {
    final journeys = FakeJourneyPlatform();
    await pumpLoopdApp(
      tester,
      journeys: journeys,
      seed: (database) async {
        await aPlannedTrip(database);
        journeys.opened = 'book:$plannedId';
      },
    );
    await settle(tester);
    expect(find.byType(PlannedTripPage), findsOneWidget);
    expect(find.byType(TripSheet), findsOneWidget);
    expect(find.text('Save ticket'), findsOneWidget);
  });

  testWidgets('a deleted ticket opens the Tickets list', (tester) async {
    final journeys = FakeJourneyPlatform()..opened = 'show:gone';
    await pumpLoopdApp(tester, journeys: journeys);
    await settle(tester);
    expect(find.byType(TicketsScreen), findsOneWidget);
    expect(find.byType(TicketPage), findsNothing);
  });

  group('a Vault document expiry reminder (V10)', () {
    late String documentId;
    final expires = DateTime(DateTime.now().year + 1, 3, 14);

    Future<void> aDocument(AppDatabase database) async {
      final vault = VaultEngine(database);
      await vault.ensureDefaults();
      documentId = await vault.addDocument(
        const VaultFile(id: 'd1', kind: VaultFileKind.image, pages: 1, bytes: 1200),
        DocumentInput(name: 'Bike insurance policy', categoryId: 'vault-insurance', expiresOn: expires),
      );
      await vault.addDocument(
        const VaultFile(id: 'd2', kind: VaultFileKind.image, pages: 1, bytes: 1200),
        const DocumentInput(name: 'PAN card', categoryId: 'vault-identity'),
      );
    }

    testWidgets('each document with an expiry date is sent to Kotlin', (tester) async {
      final journeys = FakeJourneyPlatform();
      await pumpLoopdApp(tester, journeys: journeys, seed: aDocument);
      await settle(tester);
      final notice = journeys.documentsSynced.last.single;
      expect(notice.documentId, documentId);
      expect(notice.name, 'Bike insurance policy');
      expect(notice.expires, '${expires.year}-03-14');
      // Two weeks before: the last day of February.
      expect(notice.date, '${expires.year}-02-${DateTime(expires.year, 3, 0).day}');
      expect(notice.minute, 9 * 60);
      expect(notice.expiresText, '14 Mar');
    });

    testWidgets('with only an expiry date to come, notifications are asked', (tester) async {
      final journeys = FakeJourneyPlatform(needsPermission: true);
      await pumpLoopdApp(tester, journeys: journeys, seed: aDocument);
      await settle(tester);
      expect(journeys.permissionAsks, 1);
    });

    testWidgets('a tap opens the document, after the Vault lock', (tester) async {
      final journeys = FakeJourneyPlatform();
      final device = FakeDeviceAuth();
      await pumpLoopdApp(
        tester,
        journeys: journeys,
        device: device,
        seed: (database) async {
          await aDocument(database);
          journeys.opened = 'document:$documentId';
        },
      );
      await settle(tester);
      expect(find.byType(DocumentScreen), findsOneWidget);
      expect(find.text('Bike insurance policy'), findsOneWidget);
      expect(device.calls, ['check']);
    });

    testWidgets('a deleted document opens the Vault', (tester) async {
      final journeys = FakeJourneyPlatform()..opened = 'document:gone';
      await pumpLoopdApp(tester, journeys: journeys, seed: (database) => VaultEngine(database).ensureDefaults());
      await settle(tester);
      expect(find.byType(VaultScreen), findsOneWidget);
      expect(find.byType(DocumentScreen), findsNothing);
    });
  });
}
