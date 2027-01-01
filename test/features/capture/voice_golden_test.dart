@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/platform/voice.dart';
import 'package:loopd/design_system/components/loopd_voice_art.dart';
import 'package:loopd/design_system/loopd_theme.dart';

import '../../support/golden_fonts.dart';
import '../../support/pump_loopd_app.dart';

/// Visual tests for the floating bar and the listening screen (canvas 42;
/// Mac only, see dart_test.yaml). Everything is made up.
void main() {
  setUpAll(loadGoldenFonts);

  Future<void> shot(WidgetTester tester, String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

  /// Shaders load outside fake time.
  Future<void> drawn(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
  }

  Future<void> app(
    WidgetTester tester,
    Future<List<String>> Function() listen, {
    ThemeMode theme = ThemeMode.dark,
    bool waiting = false,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel('dev.flutter.pigeon.loopd.VoiceApi.listen', VoiceApi.pigeonChannelCodec),
      (_) async => [await listen()],
    );
    await pumpLoopdApp(
      tester,
      seed: (database) async {
        final ledger = LedgerEngine(database);
        await ledger.ensureDefaults();
        await ledger.addAccount(
          kind: AccountKind.bank,
          name: 'Federal Primary',
          bankName: 'Federal Bank',
          last4: '208',
          makeDefault: true,
        );
        if (!waiting) return;
        await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
        await CaptureInboxEngine(database, ledger).ingest([
          for (final (shop, day) in const [('STAR BAKERY', 14), ('KUMAR STORES', 13)])
            IncomingSms(
              address: 'AX-YESBNK-S',
              body: 'INR 250.00 spent on YES BANK Card X4417 @UPI_$shop $day-11-2026 10:39:21 am.',
              receivedAt: DateTime(2026, 11, day, 10, 40),
            ),
        ]);
      },
    );
    await drawn(tester);
  }

  Future<void> speak(WidgetTester tester) async {
    await tester.tap(find.byKey(LoopdTabBar.micKey));
    await tester.pumpAndSettle();
    await drawn(tester);
  }

  for (final brightness in Brightness.values) {
    testWidgets('The bar, whole and folded, ${brightness.name}', (tester) async {
      tester.view.physicalSize = const Size(1080, 700);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: Scaffold(
            body: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final fold in const [0.0, 1.0])
                  LoopdTabBar(currentIndex: 1, onSelected: (_) {}, onSpeak: (_) {}, fold: AlwaysStoppedAnimation(fold)),
              ],
            ),
          ),
        ),
      );
      await drawn(tester);
      await shot(tester, 'bar_${brightness.name}');
    });
  }

  testWidgets('Listening', (tester) async {
    final heard = Completer<List<String>>();
    await app(tester, () => heard.future);
    await speak(tester);
    Voice.instance.onWords('yesterday 500 rupees for petrol');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, 'voice_listening');
    Voice.instance.onWords('');
    heard.complete(const []);
    await tester.pumpAndSettle();
    await shot(tester, 'voice_nothing');
  });

  testWidgets('Understood, and two amounts', (tester) async {
    final answers = [
      ['spent 500 on petrol yesterday'],
      ['lent 5000 to Arun for bike repair', 'lent 52 to Arun for bike repair'],
    ];
    await app(tester, () async => answers.removeAt(0));
    await speak(tester);
    await shot(tester, 'voice_understood');
    await tester.tap(find.bySemanticsLabel('Say it again'));
    await tester.pumpAndSettle();
    await shot(tester, 'voice_two_amounts');
  });

  testWidgets('A Tatkal ticket to book, its form and its page', (tester) async {
    await app(tester, () async => ['tatkal ticket podanum naalaiku']);
    await speak(tester);
    await shot(tester, 'voice_trip');
    await tester.tap(find.bySemanticsLabel('Edit'));
    await tester.pumpAndSettle();
    await shot(tester, 'voice_trip_form');
    await tester.tap(find.bySemanticsLabel('Save planned trip'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('Tickets'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await shot(tester, 'voice_trip_tickets');
    await tester.tap(find.textContaining('Book your train'));
    await tester.pumpAndSettle();
    await shot(tester, 'voice_trip_page');
  });

  testWidgets('Review by voice: two matches, and none', (tester) async {
    final answers = [
      ['250 ரூபாய் accept பண்ணு'],
      ['accept the card bill'],
    ];
    await app(tester, () async => answers.removeAt(0), waiting: true);
    await speak(tester);
    await shot(tester, 'voice_which_card');
    await tester.tap(find.bySemanticsLabel('Say it again'));
    await tester.pumpAndSettle();
    await shot(tester, 'voice_no_card');
  });

  testWidgets('The orb and the light, louder', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final lights = [
      for (final (level, tint, open) in const [
        (0.55, LoopdVoiceArt.cool, 1.0),
        (1.0, LoopdVoiceArt.cool, 1.0),
        (0.1, Color(0xFF34D399), 1.0),
        (0.2, LoopdVoiceArt.cool, 0.6),
      ])
        ValueNotifier<VoiceLight>((time: 4, level: level, open: open, tint: tint)),
    ];
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ColoredBox(
          color: const Color(0xFF05060A),
          child: Row(
            children: [
              for (final light in lights)
                Expanded(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: VoiceLightPainter(light: light, from: const Rect.fromLTWH(40, 700, 70, 70), line: 0.754),
                  ),
                ),
              const SizedBox.square(
                dimension: 140,
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: LoopdVoiceOrb(time: AlwaysStoppedAnimation(4)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await drawn(tester);
    await shot(tester, 'voice_light');
  });
}
