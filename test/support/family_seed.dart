import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bank_emails.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/loopd_theme.dart';

/// Round 66's screens over an in-memory database: Home card, used for family
/// when [familyCard] is set, and Kiwi. Every name and digit is made up.
class FamilyWorld {
  FamilyWorld._(this.ledger, this.inbox, this.home, this.kiwi);

  static final now = DateTime(2026, 12, 28, 9);

  final LedgerEngine ledger;
  final CaptureInboxEngine inbox;
  final String home;
  final String kiwi;

  static Future<FamilyWorld> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.dark,
    bool familyCard = true,
    Widget screen = const Scaffold(),
    Future<void> Function(FamilyWorld world)? seed,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database, clock: () => now);
    await ledger.ensureDefaults();
    Future<String> card(String name, String bank, String code, String last4) => ledger.addAccount(
      kind: AccountKind.creditCard,
      name: name,
      bankName: bank,
      bankCode: code,
      last4: last4,
      billDueDay: 18,
    );
    final home = await card('Home card', 'RBL Bank', 'RBLBNK', '6642');
    final kiwi = await card('Kiwi', 'YES BANK', 'YESBNK', '4417');
    if (familyCard) {
      await ledger.saveAccountDetails(home, nickname: 'Home card', isDefault: false, billDueDay: 18, forFamily: true);
    }
    final world = FamilyWorld._(ledger, CaptureInboxEngine(database, ledger, clock: () => now), home, kiwi);
    await seed?.call(world);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          ledgerEngineProvider.overrideWithValue(ledger),
          captureInboxEngineProvider.overrideWithValue(world.inbox),
          bankEmailsAvailableProvider.overrideWithValue(false),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: screen),
      ),
    );
    await tester.pumpAndSettle();
    return world;
  }

  /// Opens a sheet over the screen.
  static Future<void> open(WidgetTester tester, Future<void> Function(BuildContext context) show) async {
    unawaited(show(tester.element(find.byType(Scaffold).first)));
    await tester.pumpAndSettle();
  }

  Future<String> spend(
    int rupees,
    DateTime at,
    String shop, {
    String? on,
    String category = 'category-groceries',
    bool notMine = false,
  }) => ledger.recordExpense(
    amountPaise: rupees * 100,
    method: PaymentMethod.creditCard,
    fundingAccountId: on ?? kiwi,
    categoryId: category,
    occurredAt: at,
    merchant: shop,
    notMine: notMine,
  );

  /// What 30f offers: one of the refund's amount, and [more] others.
  Future<void> purchases({int more = 5}) async {
    await spend(640, DateTime(2026, 12, 18, 9), 'Lake Travels', category: 'category-travel');
    for (final (i, (shop, rupees, category)) in const [
      ('Green Basket', 1120, 'category-groceries'),
      ('City Fuels', 1300, 'category-fuel'),
      ('Lake Mess', 720, 'category-food'),
      ('Hill Books', 990, 'category-shopping'),
      ('Tea Point', 650, 'category-snacks'),
    ].take(more).indexed) {
      await spend(rupees, DateTime(2026, 12, 14 - i, 10), shop, category: category);
    }
  }

  /// The bank's own message about money back onto Kiwi.
  Future<InboxItem> refund({int rupees = 640}) async {
    await inbox.ingest([
      IncomingSms(
        address: 'AX-YESBNK-S',
        body:
            'An amount of INR $rupees.00 received on your YES BANK Credit Card ending 4417 from UPI RF 633400000002 '
            'on 27-12-26. Current Total Amount Due is INR 1540.00 and Min Amount Due INR 250 due on 05-01-27. '
            '- YES BANK LTD',
        receivedAt: DateTime(2026, 12, 27, 17, 10),
      ),
    ]);
    return (await inbox.view()).items.firstWhere((item) => item.isCardRefund);
  }

  /// A payment on Home card, detected.
  Future<InboxItem> detected() async {
    await inbox.ingest([
      IncomingSms(
        address: 'VM-RBLBNK-S',
        body:
            'INR 3400.00 spent at GREEN BASKET on RBL Bank credit card (6642) on 18-12-2026. '
            'Avl limit- INR 90000.00. Not you? Call 18000000000',
        receivedAt: DateTime(2026, 12, 18, 17, 20),
      ),
    ]);
    return (await inbox.view()).items.single;
  }

  Future<int> spent() async => (await ledger.spending(DateTime(2026, 12), DateTime(2027))).totalPaise;
  Future<int> bill(String card) async =>
      (await ledger.spending(DateTime(2026, 12, 18), DateTime(2027, 1, 18))).only(card).paidPaise;
}
