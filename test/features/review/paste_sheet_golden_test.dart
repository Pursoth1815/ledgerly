@Tags(['golden'])
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/capture_inbox/ticket_inbox.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for the paste sheet's six modes, in both themes (Mac only).
/// The messages are the mockup's made-up ones.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 11);
  const already = 'Rs 62.00 debited from your A/c XX2210 to VPA malabarcorn@okaxis on 13-11-2026 10:29. - Federal Bank';
  const modes = {
    'empty': '',
    'found': 'INR 175.00 spent on YES BANK Card X4417 @UPI_CHAI KINGS 14-11-2026 10:39:21 am. Avl Lmt INR 1,23,456.00',
    'unclear': 'Rs 899.00 paid to LAKE BOOKS on 12-11-26. Ref 112233445566',
    'already': already,
    'none': '482913 is your OTP for a payment of Rs 499.00. Do not share it with anyone.',
    // A bus booking (owner, 9 Dec 2026).
    'ticket':
        'TNSTC Corporation:SETC, PNR NO.:T00000009, Passenger Name: Asha K From:CHENNAI KILAMBAKKAM KCBT To '
        'TRICHY, Trip Code:2245KCBTRILB, Journey Date:24/11/2026, Time:22:45, Seat No.:5LB .Class:NON AC LOWER '
        'BERTH SEATER, Boarding at:CHENNAI KALAIGNAR CBT.',
  };

  for (final brightness in Brightness.values) {
    for (final MapEntry(key: mode, value: text) in modes.entries) {
      testWidgets('Paste a bank message, $mode, ${brightness.name}', (tester) async {
        final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
        addTearDown(database.close);
        final ledger = LedgerEngine(database, clock: () => now);
        await ledger.ensureDefaults();
        await ledger.addAccount(
          kind: AccountKind.creditCard,
          name: 'Kiwi',
          bankName: 'YES BANK',
          bankCode: 'YESBNK',
          last4: '4417',
        );
        final inbox = CaptureInboxEngine(database, ledger, clock: () => now);
        await inbox.ingest([IncomingSms(address: 'VM-FEDBNK-S', body: already, receivedAt: now)]);
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(database),
              ledgerEngineProvider.overrideWithValue(ledger),
              captureInboxEngineProvider.overrideWithValue(inbox),
              ticketInboxProvider.overrideWithValue(
                TicketInbox(database, TravelEngine(database, clock: () => now), clock: () => now),
              ),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: loopdTheme(brightness),
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showPasteSheet(context, text: text, clock: () => now),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
        });
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/paste_${mode}_${brightness.name}.png'));
      });
    }
  }
}
