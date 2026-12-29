import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'category_sheet.dart';
import 'expense_sheet.dart';
import 'providers/expense_providers.dart';
import 'spending_parts.dart';
import 'spending_sheet.dart';

String _payments(int count) => count == 1 ? '1 payment' : '$count payments';

/// The shop's first letter on its latest category's colour.
class ShopTile extends StatelessWidget {
  const ShopTile({required this.name, required this.colour, required this.size, super.key});

  final String name;
  final int colour;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: LoopdCategoryColours.expenseAt(colour),
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
    child: Text(
      name.characters.first.toUpperCase(),
      style: LoopdType.bodyStrong.copyWith(color: CategoryTile.glyph, fontSize: size * 0.42),
    ),
  );
}

/// One shop's page, over the tabs, from the Top shops pillars on Spending
/// trends (round 50, SH2; round 51): this month's and this
/// year's totals with their counts, then every payment, newest first, by
/// month. Totals follow Money's: refunds off, a split bill whole until it
/// is paid back. A tap on a payment opens it, as on Money.
class ShopPage extends ConsumerWidget {
  const ShopPage({required this.shopKey, this.onAddAccount, this.clock = DateTime.now, super.key});

  final String shopKey;
  final AddAccountAction? onAddAccount;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = clock();
    // Every payment, from the start of time to the end of this year.
    final reportAsync = ref.watch(spendingProvider(DateTime.fromMillisecondsSinceEpoch(0), DateTime(now.year + 1)));
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    final report = reportAsync.value?.shop(shopKey);
    final latest = report?.entries.firstOrNull;
    final category = latest == null ? null : categoryLook(latest.categoryId, categories);

    final Widget body;
    if (reportAsync.hasError && report == null) {
      body = const LoopdErrorNote('This shop could not be loaded. Go back and open it again.');
    } else if (report == null) {
      body = const LoopdShimmer(
        label: 'Loading payments',
        child: Column(children: [LoopdSkeletonCard(height: 90), SizedBox(height: 18), LoopdSkeletonCard(height: 360)]),
      );
    } else if (latest == null) {
      body = Text('No payments to this name now.', style: LoopdType.body.copyWith(color: c.textSecondary));
    } else {
      final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final thisMonth = [
        for (final e in report.entries)
          if (e.localDate.startsWith(month)) e,
      ];
      final thisYear = [
        for (final e in report.entries)
          if (e.localDate.startsWith('${now.year}-')) e,
      ];
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Total(label: 'This month', entries: thisMonth, accent: true),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Total(label: 'This year', entries: thisYear, accent: false),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SpendingList(
            entries: report.entries,
            categories: categories,
            now: now,
            byMonth: true,
            onEdit: (e) => openSpendingEntry(context, e, onAddAccount: onAddAccount, clock: clock),
          ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xxl, LoopdSpace.gutter, LoopdSpace.xxxl),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: LoopdRoundButton(
                icon: Icons.arrow_back_rounded,
                label: 'Back',
                background: c.surfaceRaised,
                foreground: c.textPrimary,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(height: LoopdSpace.lg),
            if (latest != null) ...[
              Row(
                children: [
                  ShopTile(name: latest.merchant!.trim(), colour: category!.colour, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            latest.merchant!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 26, letterSpacing: -0.4),
                          ),
                        ),
                        Text(category.name, style: LoopdType.small.copyWith(color: c.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            body,
          ],
        ),
      ),
    );
  }
}

/// This month's or this year's total and how many payments made it.
class _Total extends StatelessWidget {
  const _Total({required this.label, required this.entries, required this.accent});

  final String label;
  final List<SpendingEntry> entries;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = formatRupees(SpendingReport(entries).totalPaise);
    final count = _payments(entries.where((e) => !e.notMine).length);
    return Semantics(
      container: true,
      label: '$label, $amount, $count',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
        decoration: BoxDecoration(
          color: accent ? c.moneyTint : c.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          border: accent ? Border.all(color: c.money.withValues(alpha: 0.35)) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: LoopdType.caption.copyWith(color: accent ? c.money : c.textMuted, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(amount, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 24)),
            const SizedBox(height: 2),
            Text(count, style: LoopdType.caption.copyWith(color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}
