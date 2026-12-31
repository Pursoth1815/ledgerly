import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/card_bills/card_bills.dart';
import '../../../../core/ledger/ledger_engine.dart';
import '../../../../core/ledger/ledger_types.dart';
import '../../../../core/ledger/spending_trends.dart';

part 'expense_providers.g.dart';

// Live reads for the expense form. Writes go straight to the ledger engine.

/// The expense categories that are not removed, in their sheet order.
@riverpod
Stream<List<LedgerCategory>> expenseCategories(Ref ref) => ref.watch(ledgerEngineProvider).watchCategories();

/// What each category spent in [month]'s calendar month, net of refunds:
/// category id → paise.
@riverpod
Stream<Map<String, int>> categorySpending(Ref ref, DateTime month) =>
    ref.watch(ledgerEngineProvider).watchCategorySpending(month);

/// The refunds of one purchase, for Edit expense.
@riverpod
Stream<List<RefundRecord>> expenseRefunds(Ref ref, String expenseId) =>
    ref.watch(ledgerEngineProvider).watchRefunds(expenseId);

/// Spending from the local day [from] up to [to] (end excluded), for the
/// Money tab: purchases net of their refunds, and the refunds that came back.
@riverpod
Stream<SpendingReport> spending(Ref ref, DateTime from, DateTime to) =>
    ref.watch(ledgerEngineProvider).watchSpending(from, to);

/// Card [cardId]'s bill made on [due], for its list of expenses; null when
/// the card has no bill that day.
@riverpod
Stream<CardBill?> cardBill(Ref ref, String cardId, DateTime due) => ref.watch(cardBillsProvider).watchBill(cardId, due);

/// Spending trends for the local day [today] (Phase 11, part 2), for the
/// Money tab's row and the trends page. Keyed by the day alone, so the
/// time of each build does not make a new query.
@riverpod
Stream<SpendingTrends> spendingTrends(Ref ref, DateTime today) =>
    ref.watch(ledgerEngineProvider).watchSpendingTrends(today);

/// Whether the Money tab shows Lending instead of Expenses. Today's lending
/// card turns it on before it opens the tab.
@Riverpod(keepAlive: true)
class MoneyShowsLending extends _$MoneyShowsLending {
  @override
  bool build() => false;

  void set({required bool lending}) => state = lending;
}
