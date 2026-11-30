import 'dart:async';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

/// Holds back reading one text until a test lets it go.
class SlowInbox extends CaptureInboxEngine {
  SlowInbox(super.db, super.ledger, {super.clock});

  String? slowText;
  final held = Completer<void>();

  @override
  Future<PastedMessage> readPasted(String text) async {
    if (text == slowText) await held.future;
    return super.readPasted(text);
  }
}

/// The paste sheet (S15 to S17). Made-up messages.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 15, 11);
  const spend =
      'INR 175.00 spent on YES BANK Card X4417 @UPI_CHAI KINGS 14-11-2026 10:39:21 am. Avl Lmt INR 1,23,456.00';

  late AppDatabase database;
  late SlowInbox inbox;
  late int clipboardReads;
  PasteResult? result;

  Future<void> pump(WidgetTester tester, {String text = '', String? copied, double textScale = 1}) async {
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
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
    inbox = SlowInbox(database, ledger, clock: () => now);
    clipboardReads = 0;
    result = null;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.getData') return null;
      clipboardReads++;
      return copied == null ? null : {'text': copied};
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
        ],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => result = await showPasteSheet(context, text: text),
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
  }

  Future<int> drafts() async => (await database.select(database.captureDrafts).get()).length;

  testWidgets('the clipboard is read only when Paste is tapped', (tester) async {
    await pump(tester, copied: spend);
    expect(clipboardReads, 0);
    expect(find.text('Add to Review Inbox'), findsNothing);
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(clipboardReads, 1);
    expect(find.text('CHAI KINGS'), findsOneWidget);
    expect(find.text('₹175'), findsOneWidget);
    expect(find.textContaining('From your message'), findsOneWidget);
    expect(await drafts(), 0);
  });

  testWidgets('Paste with nothing copied says so', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Paste'));
    await tester.pump();
    expect(find.text('Nothing to paste. Copy a message first.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('Add keeps it once; closing keeps nothing', (tester) async {
    await pump(tester, text: spend);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect((result, await drafts()), (null, 0));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to Review Inbox'));
    await tester.tap(find.text('Add to Review Inbox'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect((result, await drafts()), (PasteResult.added, 1));
  });

  testWidgets('Clear empties it, and editing reads it again', (tester) async {
    await pump(tester, text: spend);
    await tester.enterText(find.byType(TextField), 'See you at 5');
    await tester.pumpAndSettle();
    expect(find.text('No payment found'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Paste'), findsOneWidget);
    expect(find.text('No payment found'), findsNothing);
  });

  testWidgets('it arrives by SMS while the sheet is open: not added twice', (tester) async {
    await pump(tester, text: spend);
    await inbox.ingest([IncomingSms(address: 'AX-YESBNK-S', body: spend, receivedAt: now)]);
    await tester.pumpAndSettle();
    expect(find.text('Already in Loopd'), findsOneWidget);
    expect(find.text('Add to Review Inbox'), findsNothing);
    expect(await drafts(), 1);
  });

  testWidgets('text changed and changed back never shows the other text’s result', (tester) async {
    await pump(tester, text: spend);
    inbox.slowText = 'See you at 5';
    await tester.enterText(find.byType(TextField), 'See you at 5');
    await tester.pump();
    await tester.enterText(find.byType(TextField), spend);
    await tester.pump();
    inbox.held.complete();
    await tester.pumpAndSettle();
    expect(find.text('No payment found'), findsNothing);
    expect(find.text('CHAI KINGS'), findsOneWidget);
  });

  testWidgets('an unclear one asks in Review, and shows no account', (tester) async {
    await pump(tester, text: 'Rs 899.00 paid to LAKE BOOKS on 12-11-26. Ref 112233445566');
    expect(find.text('UPI or card? The message doesn’t say'), findsOneWidget);
    expect(find.text('You choose in Review.'), findsOneWidget);
    expect(find.text('Add to Review Inbox'), findsOneWidget);
  });

  testWidgets('money in says it is not spending', (tester) async {
    await pump(tester, text: 'Rs 500.00 credited to HDFC Bank A/c XX8124 on 12-11-2026 from ASHA KUMAR.');
    expect(find.text('From ASHA KUMAR'), findsOneWidget);
    expect(find.textContaining('This is not spending.'), findsOneWidget);
  });

  testWidgets('a small screen with large text and the keyboard still fits', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final text in ['', spend, 'See you at 5']) {
      await pump(tester, text: text, textScale: 1.5);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: text);
      tester.view.resetViewInsets();
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
