@Tags(['golden'])
library;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/golden_fonts.dart';

/// "Is this the same payment?" in the Review Inbox (mockup 26e), and its two
/// answers. Everything is made up.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<(CaptureInboxEngine, LedgerEngine, List<String>)> pump(WidgetTester tester, Brightness brightness) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Primary',
      bankName: 'Federal Bank',
      bankCode: 'FEDBNK',
      last4: '2210',
    );
    final inbox = CaptureInboxEngine(database, ledger);
    await inbox.ingest([
      IncomingSms(
        address: 'VM-LAKEMF-S',
        body:
            'Dear Investor, Payment of Rs. 1749.91 towards your SIP installment in scheme Lake Fund SIP has been '
            'received and 8.421 units are allotted in Folio 1000001 at NAV of Rs.207.80.',
        receivedAt: DateTime(2026, 11, 11, 10),
      ),
    ]);
    await inbox.confirm((await inbox.view()).items.single.id);
    await inbox.ingest([
      IncomingSms(
        address: 'AD-FEDBNK-S',
        body: 'Rs 1750.00 debited from A/c XX2210 on 13-11-2026 via NACH mandate. Bal Rs 9000.00',
        receivedAt: DateTime(2026, 11, 13, 9),
      ),
    ]);
    final opened = <String>[];
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          home: ReviewInboxScreen(
            onReview: (context, id) async => opened.add(id),
            onLend: (context, id, {personId, received = false, borrowed = false, payBack = false}) async {},
            onReviewTicket: (context, ticket) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (inbox, ledger, opened);
  }

  for (final (name, brightness) in [('dark', Brightness.dark), ('light', Brightness.light)]) {
    testWidgets('Same payment? $name', (tester) async {
      await pump(tester, brightness);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/same_payment_$name.png'));
    });
  }

  testWidgets('Yes adds nothing, with Undo; No opens it to review', (tester) async {
    final (inbox, ledger, opened) = await pump(tester, Brightness.dark);
    Future<int> spent() async => (await ledger.spending(DateTime(2026, 11), DateTime(2026, 12))).totalPaise;
    await tester.tap(find.text('Yes, the same'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect((await inbox.view()).isEmpty, isTrue);
    expect(await spent(), 175000);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Yes, the same'), findsOneWidget);

    await tester.tap(find.text('No, another one'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
    expect(find.text('Yes, the same'), findsNothing);
    expect((await inbox.view()).items, hasLength(1));
  });
}
