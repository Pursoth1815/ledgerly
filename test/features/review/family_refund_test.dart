import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/components/loopd_switch.dart';
import 'package:loopd/features/accounts/presentation/account_details_sheet.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/review/review.dart';

import '../../support/family_seed.dart';
import '../../support/find_toast.dart';
import '../../support/review_deck.dart';

/// "Not my spending", Used for family and Add refund, as the owner uses them
/// (round 66, screens 30 to 30g).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Widget inboxScreen(FamilyWorld Function() world) => ReviewInboxScreen(
    onReview: (context, id) async {
      final item = (await world().inbox.getItem(id))!;
      if (context.mounted) await showRefundPickSheet(context, item);
    },
    onLend: (context, id, {personId, received = false, borrowed = false, payBack = false}) async {},
    onReviewTicket: (context, ticket) async {},
  );
  LoopdButton button(WidgetTester tester, String label) =>
      tester.widget<LoopdButton>(find.byWidgetPredicate((w) => w is LoopdButton && w.label.startsWith(label)));
  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  bool notMine(WidgetTester tester) => tester
      .widget<LoopdSwitch>(find.descendant(of: find.byKey(ExpenseSheet.notMineKey), matching: find.byType(LoopdSwitch)))
      .value;
  Future<void> flip(WidgetTester tester) async {
    await tester.tap(find.descendant(of: find.byKey(ExpenseSheet.notMineKey), matching: find.byType(LoopdSwitch)));
    await tester.pumpAndSettle();
  }

  group('the expense form', () {
    testWidgets('starts on for a card used for family, without Lent or Split, and saves so', (tester) async {
      final world = await FamilyWorld.pump(tester);
      final item = await world.detected();
      await FamilyWorld.open(
        tester,
        (context) =>
            showExpenseSheet(context, reviewItemId: item.id, onLent: (_, _) async {}, clock: () => FamilyWorld.now),
      );
      expect(notMine(tester), isTrue);
      expect(find.text('Only in Home card’s bill'), findsOneWidget);
      expect(find.text('Home card is used for family'), findsOneWidget);
      expect(find.byKey(ExpenseSheet.lentKey), findsNothing);
      expect(find.byKey(ExpenseSheet.splitKey), findsNothing);

      // Off, it can be lent or split again; on, never.
      await flip(tester);
      expect(find.byKey(ExpenseSheet.lentKey), findsOneWidget);
      expect(find.byKey(ExpenseSheet.splitKey), findsOneWidget);
      expect(find.text('Only in Home card’s bill'), findsNothing);
      await flip(tester);

      await tester.scrollUntilVisible(
        find.text('Groceries'),
        200,
        scrollable: find.descendant(of: find.byKey(ExpenseSheet.formKey), matching: find.byType(Scrollable)).first,
      );
      await tapText(tester, 'Groceries');
      await tester.tap(find.byWidgetPredicate((w) => w is LoopdButton && w.label.startsWith('Save')));
      await tester.pumpAndSettle();
      expect(await world.spent(), 0);
      expect(await world.bill(world.home), 340000);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('a new one follows the card picked, until the switch is touched', (tester) async {
      await FamilyWorld.pump(tester);
      // Tall enough for the whole form.
      tester.view.physicalSize = const Size(1080, 4400);
      await FamilyWorld.open(
        tester,
        (context) => showExpenseSheet(
          context,
          draft: const ExpenseDraft(amountPaise: 90000, method: PaymentMethod.creditCard),
          clock: () => FamilyWorld.now,
        ),
      );
      expect(notMine(tester), isFalse);
      await tapText(tester, 'Home card');
      expect(notMine(tester), isTrue);
      await tapText(tester, 'Kiwi');
      expect(notMine(tester), isFalse);
      await flip(tester);
      expect(notMine(tester), isTrue);
      expect(find.text('Only in Kiwi’s bill'), findsOneWidget);
      await tapText(tester, 'Cash');
      expect(find.text('Not counted in your spending'), findsOneWidget);
    });

    testWidgets('a saved one opens as it was saved', (tester) async {
      late String id;
      final world = await FamilyWorld.pump(
        tester,
        seed: (world) async => id = await world.spend(500, DateTime(2026, 12, 20), 'Green Basket', on: world.home),
      );
      await FamilyWorld.open(
        tester,
        (context) => showExpenseSheet(context, expenseId: id, clock: () => FamilyWorld.now),
      );
      expect(notMine(tester), isFalse, reason: 'the card is for family, this payment was not');
      await flip(tester);
      await tester.tap(find.byWidgetPredicate((w) => w is LoopdButton && w.label.startsWith('Save')));
      await tester.pumpAndSettle();
      expect((await world.ledger.getExpense(id))!.notMine, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });

  group('used for family', () {
    Future<FamilyWorld> details(WidgetTester tester) async {
      final world = await FamilyWorld.pump(
        tester,
        familyCard: false,
        seed: (world) async {
          await world.spend(1000, DateTime(2026, 12, 20), 'Green Basket', on: world.home);
          await world.spend(250, DateTime(2026, 12, 21), 'Lake Mess', on: world.home);
        },
      );
      final account = (await world.ledger.getAccount(world.home))!;
      await FamilyWorld.open(
        tester,
        (context) => showAccountDetailsSheet(context, account, clock: () => FamilyWorld.now),
      );
      await tester.ensureVisible(find.text('Used for family'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(LoopdSwitch).last);
      await tester.pumpAndSettle();
      await tapText(tester, 'Save changes');
      return world;
    }

    testWidgets('switching it on asks about the saved ones; all of them, with Undo', (tester) async {
      final world = await details(tester);
      expect(find.text('Change saved payments too?'), findsOneWidget);
      expect(find.text('2 saved payments'), findsOneWidget);
      expect(find.text('₹1,250'), findsOneWidget);
      await tapText(tester, 'Change all 2');
      expect(find.text('Changed 2 payments'), findsOneWidget);
      expect(await world.spent(), 0);
      expect(await world.bill(world.home), 125000);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await world.spent(), 125000);
      expect((await world.ledger.getAccount(world.home))!.forFamily, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('only new payments leaves them', (tester) async {
      final world = await details(tester);
      await tapText(tester, 'Only new payments');
      expect(find.text('Saved changes'), findsOneWidget);
      expect(await world.spent(), 125000);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });

  group('the Review Inbox', () {
    testWidgets('a payment on a family card says Family before it is saved', (tester) async {
      late FamilyWorld world;
      world = await FamilyWorld.pump(tester, screen: inboxScreen(() => world), seed: (w) => w.detected());
      expect(find.text('Family'), findsOneWidget);
      await tester.slideRight();
      expect(await world.spent(), 0);
      expect(await world.bill(world.home), 340000);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('a refund with one purchase of its amount is added with a slide, with Undo', (tester) async {
      late FamilyWorld world;
      world = await FamilyWorld.pump(
        tester,
        screen: inboxScreen(() => world),
        seed: (w) async {
          await w.purchases();
          await w.refund();
        },
      );
      final before = await world.spent();
      expect(find.text('Refund for'), findsOneWidget);
      expect(find.text('Lake Travels · ₹640'), findsOneWidget);
      await tester.tapRight('Add refund');
      expect(await world.spent(), before - 64000);
      await tester.pumpAndSettle();
      expect(findToast('Refund of ₹640 · Lake Travels'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await world.spent(), before);
      expect(find.text('Refund for'), findsOneWidget);
    });

    testWidgets('one with no such purchase asks: Show more, then a pick, and Save', (tester) async {
      late FamilyWorld world;
      world = await FamilyWorld.pump(
        tester,
        screen: inboxScreen(() => world),
        seed: (w) async {
          await w.purchases();
          await w.refund(rupees: 645);
        },
      );
      expect(find.text('Refund for'), findsNothing);
      await tester.tapRight('Review');
      expect(find.text('Came back to Kiwi ••4417 · 27 Dec'), findsOneWidget);
      expect(find.text('Comes off the bill made on 18 Jan'), findsOneWidget);
      expect(button(tester, 'Save refund').onTap, isNull, reason: 'nothing is chosen');
      expect(find.text('Tea Point'), findsNothing);
      await tapText(tester, 'Show more');
      expect(find.text('Show more'), findsNothing);
      await tapText(tester, 'Tea Point');
      final before = await world.spent();
      await tapText(tester, 'Save refund ₹645');
      expect(await world.spent(), before - 64500);
      expect((await world.inbox.view()).isEmpty, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('not in Loopd takes it off the bill only; Dismiss saves nothing', (tester) async {
      late FamilyWorld world;
      world = await FamilyWorld.pump(
        tester,
        screen: inboxScreen(() => world),
        seed: (w) async {
          await w.spend(2000, DateTime(2026, 12, 20), 'Hill Books');
          await w.refund(rupees: 2500);
        },
      );
      await tester.tapRight('Review');
      expect(find.text('Hill Books'), findsNothing, reason: 'less than the refund');
      await tapText(tester, 'Not in Loopd');
      await tapText(tester, 'Save refund ₹2,500');
      expect(find.text('₹2,500 off Kiwi’s bill'), findsOneWidget);
      expect(await world.spent(), 200000);
      expect(await world.bill(world.kiwi), 0);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await world.bill(world.kiwi), 200000);

      await tester.tapRight('Review');
      await tapText(tester, 'Dismiss');
      expect((await world.inbox.view()).isEmpty, isTrue);
      expect(await world.bill(world.kiwi), 200000);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('one not in Loopd opens from Money, and can be deleted with Undo', (tester) async {
    final world = await FamilyWorld.pump(tester, seed: (w) async => w.inbox.confirmRefund((await w.refund()).id));
    await world.spend(2000, DateTime(2026, 12, 20), 'Hill Books');
    await FamilyWorld.open(
      tester,
      (context) => showAccountExpensesSheet(context, accountId: world.kiwi, clock: () => FamilyWorld.now),
    );
    expect(find.text('Back to Kiwi · not in Loopd'), findsOneWidget);
    await tapText(tester, 'Refund');
    await tapText(tester, 'Delete refund');
    expect(await world.bill(world.kiwi), 200000);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await world.bill(world.kiwi), 136000);
  });
}
