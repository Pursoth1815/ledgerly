@Tags(['golden'])
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/features/accounts/presentation/account_details_sheet.dart';
import 'package:loopd/features/accounts/presentation/family_sheet.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/family_seed.dart';
import '../../support/golden_fonts.dart';

/// Round 66, screens 30 to 30g, in both themes (Mac only). The data is made
/// up, as in the mockups.
void main() {
  setUpAll(loadGoldenFonts);
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final screen = ReviewInboxScreen(
    onReview: (context, id) async {},
    onLend: (context, id, {personId, received = false, borrowed = false, payBack = false}) async {},
    onReviewTicket: (context, ticket) async {},
  );
  Future<void> matches(String name, Brightness brightness) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_${brightness.name}.png'));

  for (final brightness in Brightness.values) {
    final name = brightness.name;

    for (final family in [false, true]) {
      testWidgets('Transaction details, ${family ? 'on (30a)' : 'off (30)'}, $name', (tester) async {
        final world = await FamilyWorld.pump(tester, brightness: brightness, familyCard: family);
        final item = await world.detected();
        await FamilyWorld.open(
          tester,
          (context) =>
              showExpenseSheet(context, reviewItemId: item.id, onLent: (_, _) async {}, clock: () => FamilyWorld.now),
        );
        await matches('not_mine_${family ? 'on' : 'off'}', brightness);
      });
    }

    testWidgets('Card details (30b), $name', (tester) async {
      final world = await FamilyWorld.pump(tester, brightness: brightness);
      final account = (await world.ledger.getAccount(world.home))!;
      await FamilyWorld.open(
        tester,
        (context) => showAccountDetailsSheet(context, account, clock: () => FamilyWorld.now),
      );
      await matches('card_family', brightness);
    });

    testWidgets('Change saved payments too? (30g), $name', (tester) async {
      final world = await FamilyWorld.pump(
        tester,
        brightness: brightness,
        seed: (w) async {
          await w.spend(18000, DateTime(2026, 12, 10), 'Green Basket', on: w.home);
          await w.spend(250, DateTime(2026, 12, 11), 'Lake Mess', on: w.home);
        },
      );
      await FamilyWorld.open(tester, (context) => askSavedPayments(context, world.home));
      await matches('family_saved', brightness);
    });

    testWidgets('Review Inbox, a family payment (30c), $name', (tester) async {
      await FamilyWorld.pump(tester, brightness: brightness, screen: screen, seed: (w) => w.detected());
      await matches('inbox_family', brightness);
    });

    testWidgets('Review Inbox, a refund (30e), $name', (tester) async {
      await FamilyWorld.pump(
        tester,
        brightness: brightness,
        screen: screen,
        seed: (w) async {
          await w.purchases();
          await w.refund();
        },
      );
      await matches('inbox_refund', brightness);
    });

    testWidgets('Add refund (30f), $name', (tester) async {
      final world = await FamilyWorld.pump(tester, brightness: brightness, seed: (w) => w.purchases());
      final item = await world.refund();
      await FamilyWorld.open(tester, (context) => showRefundPickSheet(context, item));
      await matches('refund_pick', brightness);
    });

    testWidgets('Money with a family payment (30d), $name', (tester) async {
      await FamilyWorld.pump(
        tester,
        brightness: brightness,
        screen: MoneyScreen(
          onOpenAccounts: (_) async {},
          lending: const SizedBox.shrink(),
          clock: () => FamilyWorld.now,
        ),
        seed: (w) async {
          await w.spend(420, DateTime(2026, 12, 28, 8), 'Lake Mess', category: 'category-food');
          await w.spend(3400, DateTime(2026, 12, 28, 7), 'Green Basket', on: w.home, notMine: true);
          await w.inbox.confirmRefund((await w.refund()).id);
        },
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -620));
      await tester.pumpAndSettle();
      await matches('money_family', brightness);
    });
  }
}
