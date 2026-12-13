@Tags(['golden'])
library;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_defaults.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/today/presentation/bill_card.dart';
import 'package:loopd/features/today/today.dart';

import '../../support/golden_fonts.dart';

/// Today's card bill with its sleeve open (round 29, B1 to B4), in both
/// themes, and on a small phone with large text (Mac only). The mockup's
/// made-up cards and amounts.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Each state: the day, the card's bank, its expenses, and what was paid.
  final states = {
    'tomorrow': (DateTime(2026, 12, 17, 9), 'YES BANK', 'YESBNK', [11740], 0),
    'today': (DateTime(2026, 12, 18, 9), 'YES BANK', 'YESBNK', [11740], 0),
    'overdue': (DateTime(2026, 12, 20, 9), 'ICICI Bank', 'ICICIB', [2500], 0),
    'part_paid': (DateTime(2026, 12, 16, 9), 'YES BANK', 'YESBNK', [11740], 9600),
    'paid_more': (DateTime(2026, 12, 16, 9), 'YES BANK', 'YESBNK', [11740], 12050),
    // A card due 18 days after its billing date (round 39, D3).
    'billed': (DateTime(2026, 12, 20, 9), 'YES BANK', 'YESBNK', [11740], 0),
  };

  Future<void> pump(
    WidgetTester tester,
    String state,
    Brightness brightness, {
    Size size = const Size(1080, 2340),
    double textScale = 1,
    bool open = true,
    bool twoCards = false,
  }) async {
    final (now, bank, code, spends, paid) = states[state]!;
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => now);
    final inbox = CaptureInboxEngine(database, ledger, clock: () => now);
    await tester.runAsync(() async {
      await ledger.ensureDefaults();
      final card = await ledger.addAccount(
        kind: AccountKind.creditCard,
        name: code == 'ICICIB' ? 'Amazon Pay' : 'Kiwi',
        bankName: bank,
        bankCode: code,
        last4: code == 'ICICIB' ? '7781' : '4417',
        billDueDay: 18,
      );
      if (state == 'billed') {
        await ledger.saveAccountDetails(card, nickname: 'Kiwi', isDefault: false, billDueDay: 18, payDays: (days: 18));
      }
      if (twoCards) {
        final amber = await ledger.addAccount(
          kind: AccountKind.creditCard,
          name: 'Amber',
          bankName: 'RBL Bank',
          bankCode: 'RBLBNK',
          last4: '1200',
          billDueDay: 18,
        );
        await ledger.recordExpense(
          amountPaise: 250000,
          method: PaymentMethod.creditCard,
          fundingAccountId: amber,
          categoryId: miscCategoryId,
          occurredAt: DateTime(2026, 12, 3, 10),
          merchant: 'LAKE MESS',
        );
      }
      for (final rupees in spends) {
        await ledger.recordExpense(
          amountPaise: rupees * 100,
          method: PaymentMethod.creditCard,
          fundingAccountId: card,
          categoryId: miscCategoryId,
          occurredAt: DateTime(2026, 12, 1, 10),
          merchant: 'LAKE MESS',
        );
      }
      if (paid > 0) {
        await inbox.ingest([
          IncomingSms(
            address: 'AX-YESBNK-S',
            body: 'Payment of INR $paid.00 has been received on your YES BANK Credit Card X4417 on 15-12-2026.',
            receivedAt: DateTime(2026, 12, 15, 19),
          ),
        ]);
        await CardBills(ledger, inbox, clock: () => now).syncAdjustments();
      }
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(inbox),
          cardBillsProvider.overrideWithValue(CardBills(ledger, inbox, clock: () => now)),
          initialProfileNameProvider.overrideWithValue('Asha Kumar'),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: loopdTheme(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: TodayScreen(
            onBackUp: (_) async {},
            onViewBillExpenses: (context, {required accountId, required from, required last}) async {},
            onReviewBillAdjustment: (context, itemId) async {},
            clock: () => now,
          ),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
    if (open) {
      await tester.tap(find.byKey(BillCard.hintKey));
      await tester.pumpAndSettle();
    }
  }

  for (final brightness in Brightness.values) {
    for (final state in states.keys) {
      testWidgets('Today card bill, $state, ${brightness.name}', (tester) async {
        await pump(tester, state, brightness);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/today_bill_${state}_${brightness.name}.png'),
        );
      });
    }
  }

  testWidgets('B4 on a small phone with large text', (tester) async {
    await pump(tester, 'part_paid', Brightness.dark, size: const Size(720, 1520), textScale: 1.3);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_bill_small.png'));
  });

  for (final brightness in Brightness.values) {
    testWidgets('Two card bills on one day, one stack, ${brightness.name}', (tester) async {
      await pump(tester, 'tomorrow', brightness, open: false, twoCards: true);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/today_bill_stack_${brightness.name}.png'));
    });
  }
}
