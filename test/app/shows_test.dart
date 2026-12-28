import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/shows/show_types.dart';
import 'package:loopd/core/shows/shows_engine.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/features/review/presentation/review_deck.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../support/fake_mail_api.dart';
import '../support/fake_share_api.dart';
import '../support/fake_ticket_files.dart';
import '../support/pump_loopd_app.dart';
import '../support/review_deck.dart';
import '../support/show_email.dart';

/// Show tickets in the whole app (Phase 12, part 3, round 58). Everything is
/// made up.
void main() {
  final today = DateTime.now();
  DateTime inDays(int days) => DateTime(today.year, today.month, today.day + days);
  late FakeShareApi share;
  late FakeTicketFiles files;
  late ShowsEngine shows;

  setUp(() {
    share = FakeShareApi();
    files = FakeTicketFiles();
  });

  void tallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
  }

  /// One show for each of [days] from now: saved, or still waiting.
  Future<void> pump(WidgetTester tester, List<int> days, {bool saved = true, bool train = false}) async {
    tallPhone(tester);
    await pumpLoopdApp(
      tester,
      share: share,
      files: files,
      mail: FakeMailApi(),
      seed: (database) async {
        // A show in the past was booked before it: the engine's clock is then.
        final early = ShowsEngine(database, clock: () => inDays(-30));
        for (final day in days) {
          await early.ingest(
            showEmailOn(inDays(day), bookingId: 'LOOPD${day + 50}', title: 'Show $day'),
            receivedAt: inDays(-30),
          );
        }
        shows = ShowsEngine(database);
        if (saved) {
          for (final show in await shows.pending()) {
            await shows.setPicture(show.id, 'p${show.bookingId}');
            await shows.setStatus(show.id, ShowStatus.saved);
          }
        }
        if (train) {
          await TravelEngine(database).add(
            TripInput(kind: TripKind.train, planned: false, from: 'MS', to: 'TPJ', date: inDays(2), departMinute: 600),
          );
        }
      },
    );
  }

  Future<void> openTickets(WidgetTester tester) async {
    await tester.tap(find.text('Tickets').last);
    await tester.pumpAndSettle();
  }

  testWidgets('a found show is saved from the inbox, with Undo', (tester) async {
    await pump(tester, [3], saved: false);
    expect(find.text('Waiting for confirmation'), findsOneWidget);
    await tester.tap(find.byType(ShowPass));
    await tester.pumpAndSettle();
    expect(find.byType(ShowTicketView), findsOneWidget);
    await tester.slideRight();
    expect(find.text('Saved Show 3 to Tickets'), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byType(ShowTicketView), findsOneWidget);
    expect(await tester.runAsync(shows.pending), hasLength(1));
  });

  testWidgets('the handle under the card moves the card with it', (tester) async {
    await pump(tester, [3], saved: false);
    await tester.tap(find.byType(ShowPass));
    await tester.pumpAndSettle();
    Future<void> dragHandle(double way) async {
      await tester.ensureVisible(find.byKey(ReviewDeck.leftKey));
      await tester.dragFrom(tester.getTopRight(find.byKey(ReviewDeck.leftKey)) + const Offset(30, 29), Offset(way, 0));
      await tester.pumpAndSettle();
    }

    await dragHandle(60);
    expect(find.byType(ShowTicketView), findsOneWidget, reason: 'let go too soon, it comes back');
    await dragHandle(-200);
    expect(find.text('All caught up'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await dragHandle(200);
    expect(find.text('Saved Show 3 to Tickets'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets("Today shows only today's show, and Open app opens BookMyShow", (tester) async {
    await pump(tester, [0, 1]);
    expect(find.text('SHOW 0'), findsOneWidget);
    expect(find.text('SHOW 1'), findsNothing);
    await tester.ensureVisible(find.text('Open app'));
    await tester.tap(find.text('Open app'));
    await tester.pumpAndSettle();
    expect(share.openedApps, [('com.bt.bms', 'https://in.bookmyshow.com/profile/purchase-history')]);
    expect(find.text('BookMyShow could not be opened'), findsNothing);

    share.canOpen = false;
    await tester.tap(find.text('Open app'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('BookMyShow could not be opened'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets("Open app opens the booking's own page when its email told it", (tester) async {
    const page = 'https://in.bookmyshow.com/profile/purchase-history?data=MADEUP&bookingID=LOOPDEX';
    tallPhone(tester);
    await pumpLoopdApp(
      tester,
      share: share,
      files: files,
      mail: FakeMailApi(),
      seed: (database) async {
        shows = ShowsEngine(database);
        await shows.ingest(showEmailOn(inDays(0), ticketLink: page.replaceAll('&', '&amp;')), receivedAt: today);
        await shows.setStatus((await shows.pending()).single.id, ShowStatus.saved);
      },
    );
    await tester.ensureVisible(find.text('Open app'));
    await tester.tap(find.text('Open app'));
    await tester.pumpAndSettle();
    expect(share.openedApps, [('com.bt.bms', page)]);
  });

  testWidgets('a District ticket opens District, and shows its ID when its QR is not known', (tester) async {
    tallPhone(tester);
    await pumpLoopdApp(
      tester,
      share: share,
      files: files,
      mail: FakeMailApi(),
      seed: (database) async {
        shows = ShowsEngine(database);
        await shows.ingest(districtEmailOn(inDays(0)), receivedAt: today);
        await shows.setStatus((await shows.pending()).single.id, ShowStatus.saved);
      },
    );
    expect(find.text('PAPER BOATS'), findsOneWidget);
    for (final text in ['District', 'UA13+', 'Tamil', '2D', 'Booking ID', 'LOOPDX2']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.ensureVisible(find.text('Open app'));
    await tester.tap(find.text('Open app'));
    await tester.pumpAndSettle();
    expect(share.openedApps, [('com.application.zomato.district', 'https://www.district.in/')]);
  });

  testWidgets('Travel keeps shows with the trips, in time order, and filters them', (tester) async {
    await pump(tester, [5, 1, -1], train: true);
    await openTickets(tester);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('SHOW 1'), lessThan(top('MS → TPJ')));
    expect(top('MS → TPJ'), lessThan(top('SHOW 5')));
    expect(top('Earlier'), lessThan(top('Show -1')), reason: 'over since midnight');

    await tester.tap(find.text('Shows'));
    await tester.pumpAndSettle();
    expect(find.text('MS → TPJ'), findsNothing);
    expect(find.text('SHOW 1'), findsOneWidget);
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    expect(find.text('SHOW 1'), findsNothing);
    expect(find.text('MS → TPJ'), findsOneWidget);
  });

  testWidgets('a tap opens the full ticket; a swipe deletes it, with Undo', (tester) async {
    await pump(tester, [4]);
    await openTickets(tester);
    await tester.tap(find.byType(ShowPass));
    await tester.pumpAndSettle();
    expect(find.byType(ShowTicketView), findsOneWidget);
    expect(find.text('ID: LOOPD54'), findsOneWidget);
    expect(find.text('₹446.60'), findsOneWidget);
    expect(find.text('Open app'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ShowPass), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(find.byType(ShowPass), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byType(ShowPass), findsOneWidget);
  });

  testWidgets('the start keeps the pictures the shows use', (tester) async {
    await pump(tester, [4]);
    expect(files.kept.single, contains('pLOOPD54'));
  });
}
