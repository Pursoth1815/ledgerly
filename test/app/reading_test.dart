import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/parking_setting.dart';

import '../support/golden_fonts.dart';
import '../support/pump_loopd_app.dart';

/// Phase 14, part 5: every main screen with large text. Text that does not
/// fit fails the test by itself. Everything that can be tapped has a name for
/// the screen reader, and text has enough contrast. Made-up names and amounts.
void main() {
  setUpAll(loadGoldenFonts);

  Future<void> seed(AppDatabase db) async {
    final ledger = LedgerEngine(db);
    await ledger.ensureDefaults();
    final bank = await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Primary',
      bankName: 'Federal Bank',
      bankCode: 'FEDBNK',
      last4: '2210',
    );
    final card = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankName: 'YES BANK',
      bankCode: 'YESBNK',
      last4: '4417',
      billDueDay: 5,
    );
    for (final (amount, method, account) in [
      (1249900, PaymentMethod.creditCard, card),
      (24000, PaymentMethod.upi, bank),
    ]) {
      await ledger.recordExpense(
        amountPaise: amount,
        method: method,
        fundingAccountId: account,
        categoryId: 'category-food',
        occurredAt: DateTime.now(),
        merchant: 'Green Basket',
      );
    }
    await ParkingStore(db).save(
      ParkedSpot(
        at: DateTime.now().subtract(const Duration(minutes: 110)),
        place: (latitude: 10.5, longitude: 20.5, metres: 7.4),
      ),
    );
  }

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    // 130% is the aim; 150% leaves room.
    // 320 wide is a common phone with Android's largest display size.
    // Colours are read on a screen so tall that nothing is behind the floating
    // bar, where a page fades out. Narrow, the rule takes a neighbour's colour
    // for the text's.
    for (final (size, width, tall) in [
      (1.3, 392.7, false),
      (1.5, 392.7, false),
      (1.3, 320.0, false),
      (1.5, 320.0, false),
      (1.3, 392.7, true),
      (1.5, 392.7, true),
    ]) {
      testWidgets('reads at ${(size * 100).round()}%, ${width.round()} wide, ${tall ? 'tall, ' : ''}${theme.name}', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width * 2.75, tall ? 6600 : 2340);
        tester.view.devicePixelRatio = 2.75;
        tester.platformDispatcher.textScaleFactorTestValue = size;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await pumpLoopdApp(tester, theme: theme, seed: seed);

        Future<void> check({bool contrast = true}) async {
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          if (contrast && tall) await expectLater(tester, meetsGuideline(textContrastGuideline));
        }

        Future<void> open(String name, {bool contrast = true}) async {
          await tester.tap(find.bySemanticsLabel(RegExp('^$name')).last);
          await check(contrast: contrast);
        }

        Future<void> tab(String name) async {
          await tester.tap(find.descendant(of: find.byType(LoopdTabBar), matching: find.text(name)));
          await check();
        }

        Future<void> back() async {
          await tester.tap(find.byIcon(Icons.arrow_back_rounded).last);
          await check();
        }

        await check();
        // The + sheet and the parked spot from its tile.
        await open('Add anything');
        await open('Parked here');
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        await tab('Money');
        await open('Dues');
        await open('Expenses');
        // On a narrow phone it starts behind the tab bar.
        final money = find.byType(Scrollable).hitTestable().first;
        await tester.drag(money, const Offset(0, -200));
        await tester.pumpAndSettle();
        await open('Spending trends');
        await tester.tap(find.byIcon(Icons.arrow_back_rounded).last);
        await tester.pumpAndSettle();
        await tester.drag(money, const Offset(0, 400));
        await tester.pumpAndSettle();
        // The rule takes a card's colour, just under it, for a title's.
        await open('Accounts and cards', contrast: false);
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        await tab('Tickets');
        await tab('Planner');
        await open('Agenda');
        await tab('Today');
        await open('More');
        await open('Vault, ');
        await back();
        await open('Screen time');
      });
    }
  }
}
