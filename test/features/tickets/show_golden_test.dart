@Tags(['golden'])
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/shows/show_types.dart';
import 'package:loopd/design_system/components/loopd_card_stack.dart';
import 'package:loopd/design_system/components/loopd_throw.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/presentation/review_deck.dart';
import 'package:loopd/features/review/presentation/review_parts.dart';
import 'package:loopd/features/review/presentation/waiting.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../../support/fake_ticket_files.dart';
import '../../support/golden_fonts.dart';

/// Visual tests for show tickets (mockups 29 to 29c, round 58; Mac only).
/// Everything is made up.
void main() {
  setUpAll(loadGoldenFonts);
  final now = DateTime(2026, 12, 28, 10);

  ShowTicket show({String title = 'Moonlit Harbour', String? picture, bool long = false, bool district = false}) =>
      ShowTicket(
        id: title,
        app: district ? ShowApp.district : ShowApp.bookMyShow,
        language: district ? 'Tamil' : null,
        format: district ? '2D' : null,
        bookingId: long ? 'LOOP0000000000' : 'LOOPDEX',
        title: title,
        certificate: 'UA13+',
        venue: long ? 'Galaxy Cinemas Grand Lakeside Theatre: Harbour Road' : 'Galaxy Cinemas, Lakeside Mall',
        screen: long ? 'SCREEN 4 LASER' : 'SCREEN 4',
        city: 'Chennai',
        day: DateTime(2027, 1, 2),
        startMinute: 19 * 60 + 30,
        seatClass: 'GOLD',
        seats: long ? const ['F7', 'F8', 'F9', 'F10', 'F11'] : const ['F7', 'F8'],
        tickets: long ? 5 : 2,
        qrText: district
            ? null
            : long
            ? 'LOOP0000000000|0001|MADE UP|SCREEN 4|F7,F8,F9'
            : 'LOOPDEX',
        totalPaise: long ? 1234567 : 44660,
        pictureId: picture,
      );

  /// A made-up movie picture: a moon over the sea.
  Future<Uint8List> fakePicture() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 240, 360), Paint()..color = const Color(0xFF26335F));
    canvas.drawCircle(const Offset(150, 110), 44, Paint()..color = const Color(0xFFFCE9C4));
    canvas.drawRect(const Rect.fromLTWH(0, 240, 240, 120), Paint()..color = const Color(0xFF0B1230));
    final image = await recorder.endRecording().toImage(240, 360);
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Brightness brightness = Brightness.dark,
    bool small = false,
  }) async {
    final files = FakeTicketFiles()..pages = [(await tester.runAsync(fakePicture))!];
    tester.view.physicalSize = Size(small ? 640 : 780, 1500);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ticketFilesProvider.overrideWithValue(files)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: small ? 1.5 : 1,
            maxScaleFactor: small ? 1.5 : 1,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(child: child),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final image in find.byType(Image).evaluate().toList()) {
      await tester.runAsync(() => precacheImage((image.widget as Image).image, image));
    }
    await tester.pumpAndSettle();
  }

  Widget both(ShowTicket ticket) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ShowTicketView(show: ticket, clock: () => now),
      const SizedBox(height: 16),
      ShowPass(show: ticket, now: now),
    ],
  );

  Future<void> matches(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

  for (final brightness in Brightness.values) {
    testWidgets('29, the ticket and its card, ${brightness.name}', (tester) async {
      await pump(tester, both(show(picture: 'p1')), brightness: brightness);
      await matches('movie_ticket_${brightness.name}');
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('29j, two shows in the Review Inbox, ${brightness.name}', (tester) async {
      await pump(
        tester,
        ReviewDeck(
          minHeight: 440,
          cards: [
            for (final ticket in [show(picture: 'p1'), show(title: 'Paper Boats', district: true)])
              DeckCard(
                id: ticket.id,
                label: waitingLabel(ticket),
                paper: waitingPaper(ticket, loopdTheme(brightness).extension<LoopdColors>()!),
                left: (label: 'Delete', run: () async => true),
                right: (label: 'Save', run: () async => true),
                child: ShowTicketView(show: ticket, clock: () => now),
              ),
          ],
        ),
        brightness: brightness,
      );
      await matches('movie_ticket_review_${brightness.name}');
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets("29f, Today's fan and a payment's full card, ${brightness.name}", (tester) async {
      final item = InboxItem(
        id: 'p',
        kind: InboxKind.spend,
        amountPaise: 48200,
        occurredAt: DateTime(2026, 12, 28, 9, 12),
        receivedAt: DateTime(2026, 12, 28, 9, 12),
        transactionId: 't',
        method: PaymentMethod.creditCard,
        channel: 'upi_qr',
        payee: 'CHAI KINGS',
        accountId: 'kiwi',
      );
      const account = LedgerAccount(
        id: 'kiwi',
        kind: AccountKind.creditCard,
        nickname: 'Kiwi',
        bankName: 'YES BANK',
        last4: '4417',
        isDefault: false,
      );
      final (red, purple) = (show(picture: 'p1'), show(title: 'Paper Boats', district: true));
      final colours = loopdTheme(brightness).extension<LoopdColors>()!;
      const gap = SizedBox(height: 30);
      await pump(
        tester,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoopdCardStack(
              behind: [
                for (final one in [item, red]) waitingPaper(one, colours),
              ],
              onOpen: () {},
              openLabel: 'Open',
              top: ShowPass(show: purple, now: now),
            ),
            gap,
            LoopdCardStack(
              behind: [
                for (final one in [red, purple]) waitingPaper(one, colours),
              ],
              onOpen: () {},
              openLabel: 'Open',
              top: InboxItemCard(item: item, account: account, brief: true),
            ),
            gap,
            InboxItemCard(item: item, account: account),
          ],
        ),
        brightness: brightness,
      );
      await matches('today_fan_${brightness.name}');
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('29l and 29m, sliding a card, ${brightness.name}', (tester) async {
      final colours = loopdTheme(brightness).extension<LoopdColors>()!;
      Future<bool> done() async => true;
      await pump(
        tester,
        ReviewDeck(
          minHeight: 440,
          cards: [
            for (final one in [show(title: 'Paper Boats', district: true), show(picture: 'p1')])
              DeckCard(
                id: one.title,
                label: one.title,
                paper: waitingPaper(one, colours),
                left: (label: 'Delete', run: done),
                right: (label: 'Save', run: done),
                child: ShowTicketView(show: one, clock: () => now),
              ),
          ],
        ),
        brightness: brightness,
      );
      await matches('deck_still_${brightness.name}');
      final finger = await tester.startGesture(tester.getCenter(find.byType(LoopdThrow)));
      await finger.moveBy(Offset(brightness == Brightness.dark ? 30 : -30, 0));
      await finger.moveBy(Offset(brightness == Brightness.dark ? 90 : -90, 0));
      await tester.pump();
      await matches('deck_slide_${brightness.name}');
      await finger.up();
      await tester.pumpAndSettle();
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('29e, District with no picture, ${brightness.name}', (tester) async {
      await pump(tester, both(show(district: true)), brightness: brightness);
      await matches('movie_ticket_district_${brightness.name}');
    });
  }

  testWidgets('29e, District with a picture, dark', (tester) async {
    await pump(tester, both(show(district: true, picture: 'p1')));
    await matches('movie_ticket_district_picture_dark');
  });

  testWidgets('29e, BookMyShow with no picture, dark', (tester) async {
    await pump(tester, both(show()));
    await matches('movie_ticket_no_picture_dark');
  });

  testWidgets('29e, no picture on a small phone with large text', (tester) async {
    await pump(
      tester,
      both(show(title: 'The Moonlit Harbour and the Lighthouse Keeper', long: true, district: true)),
      small: true,
    );
    await matches('movie_ticket_no_picture_small_large_text');
  });

  testWidgets('29, a long booking on a small phone with large text', (tester) async {
    await pump(
      tester,
      both(show(title: 'The Moonlit Harbour and the Lighthouse Keeper', long: true, picture: 'p1')),
      small: true,
    );
    await matches('movie_ticket_small_large_text');
  });
}
