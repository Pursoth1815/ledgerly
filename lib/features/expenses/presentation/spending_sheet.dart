import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/card_bills/card_bills.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import 'expense_sheet.dart';
import 'providers/expense_providers.dart';
import 'refund_pick_sheet.dart';
import 'refund_sheet.dart';
import 'spending_parts.dart';
import 'spending_period.dart';

/// What the Show all sheet lists.
enum SpendingView { categories, expenses }

/// Opens Show all (mockup `MoneyAll.dc.html`, screens 5b and 5c): every
/// category, or every expense, of the Money tab's period, for the chosen
/// account or card ([sourceId]) or for them all. One tall sheet with two
/// views; no close button, as on the category sheet.
Future<void> showSpendingSheet(
  BuildContext context, {
  required SpendingView view,
  required SpendingPeriod period,
  required ValueChanged<SpendingEntry> onEdit,
  String? sourceId,
  DateTime Function() clock = DateTime.now,
}) => showLoopdSheet<void>(
  context: context,
  tall: true,
  builder: (_) => SpendingSheet(view: view, period: period, sourceId: sourceId, onEdit: onEdit, clock: clock),
);

/// Opens one account's expenses for this month, from the wallet.
Future<void> showAccountExpensesSheet(
  BuildContext context, {
  required String accountId,
  AddAccountAction? onAddAccount,
  DateTime Function() clock = DateTime.now,
}) => showSpendingSheet(
  context,
  view: SpendingView.expenses,
  period: SpendingPeriod.current(PeriodKind.month, clock()),
  sourceId: accountId,
  onEdit: (entry) => openSpendingEntry(context, entry, onAddAccount: onAddAccount, clock: clock),
  clock: clock,
);

/// Card [accountId]'s expenses on its bill, from [from] to [last] (Today's
/// View expenses, B1 to B4).
Future<void> showBillExpensesSheet(
  BuildContext context, {
  required String accountId,
  required DateTime from,
  required DateTime last,
  AddAccountAction? onAddAccount,
  DateTime Function() clock = DateTime.now,
}) => showSpendingSheet(
  context,
  view: SpendingView.expenses,
  period: SpendingPeriod.bill(from, last),
  sourceId: accountId,
  onEdit: (entry) => openSpendingEntry(context, entry, onAddAccount: onAddAccount, clock: clock),
  clock: clock,
);

/// A purchase opens Edit expense; a refund opens its refund form, or what it
/// is when Loopd does not have its purchase.
void openSpendingEntry(
  BuildContext context,
  SpendingEntry entry, {
  AddAccountAction? onAddAccount,
  DateTime Function() clock = DateTime.now,
}) {
  if (entry.isRefund && entry.originalId == null) {
    showBillCreditSheet(context, entry);
  } else if (entry.isRefund) {
    showRefundSheet(context, expenseId: entry.originalId!, refundId: entry.id, clock: clock);
  } else {
    showExpenseSheet(context, expenseId: entry.id, onAddAccount: onAddAccount, clock: clock);
  }
}

class SpendingSheet extends ConsumerWidget {
  const SpendingSheet({
    required this.view,
    required this.period,
    required this.onEdit,
    this.sourceId,
    this.clock = DateTime.now,
    super.key,
  });

  final SpendingView view;
  final SpendingPeriod period;
  final String? sourceId;
  final ValueChanged<SpendingEntry> onEdit;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = clock();
    final reportAsync = ref.watch(spendingProvider(period.start, period.end));
    final categoriesAsync = ref.watch(expenseCategoriesProvider);
    final banksAsync = ref.watch(accountsOfKindProvider(AccountKind.bank));
    final cardsAsync = ref.watch(accountsOfKindProvider(AccountKind.creditCard));
    // A bill's own total and list, the same as Today's card.
    final card = sourceId;
    final billAsync = period.isBill && card != null
        ? ref.watch(cardBillProvider(card, period.end))
        : const AsyncData<CardBill?>(null);
    final all = [reportAsync, categoriesAsync, banksAsync, cardsAsync, billAsync];
    final title = view == SpendingView.categories ? 'Categories' : 'Expenses';

    Widget body;
    String subtitle = period.title();
    if (all.any((a) => a.hasError)) {
      body = const Align(
        alignment: Alignment.topCenter,
        child: LoopdErrorNote('This could not be loaded. Close it and try again.'),
      );
    } else if (!all.every((a) => a.hasValue)) {
      body = const Align(
        alignment: Alignment.topCenter,
        child: LoopdSkeletonRows(rows: 6, label: 'Loading expenses'),
      );
    } else {
      final everything = reportAsync.requireValue;
      final sources = SpendSource.all(
        banks: banksAsync.requireValue,
        cards: cardsAsync.requireValue,
        report: everything,
      );
      final source = sources.where((s) => s.id == sourceId).firstOrNull;
      final report = source == null ? everything : everything.only(source.id);
      final bill = billAsync.requireValue;
      final entries = bill?.listed ?? report.listed;
      final categories = categoriesAsync.requireValue;
      final byCategory = report.byCategory;
      final count = view == SpendingView.categories ? byCategory.length : entries.length;
      final noun = view == SpendingView.categories
          ? (count == 1 ? 'category' : 'categories')
          : (count == 1 ? 'entry' : 'entries');
      subtitle = '${period.title()} · $count $noun';
      body = CustomScrollView(
        // The list lies over the edge of the card, as in a ListView.
        paintOrder: SliverPaintOrder.lastIsTop,
        slivers: [
          SliverToBoxAdapter(
            child: SpendSourceCard(
              source: source,
              // "On this bill" counts a split bill whole, as Today's bill does;
              // "Spent …" is the owner's share, as on Money (round 49).
              paise: bill?.totalPaise ?? (period.isBill ? report.paidPaise : report.totalPaise),
              caption: period.spentLabel(now),
              methods: report.byMethod,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: LoopdSpace.lg)),
          if (view == SpendingView.categories)
            SliverToBoxAdapter(
              child: SpendingBox(
                children: [
                  for (final (id, paise) in byCategory)
                    CategoryShareRow(
                      category: categoryLook(id, categories),
                      paise: paise,
                      totalPaise: report.totalPaise,
                      largestPaise: byCategory.first.$2,
                    ),
                ],
              ),
            )
          else
            SpendingList(
              entries: entries,
              categories: categories,
              now: now,
              onEdit: onEdit,
              sliver: true,
              onBill: period.isBill,
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.xxs),
        Text(
          subtitle,
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Expanded(child: body),
      ],
    );
  }
}
