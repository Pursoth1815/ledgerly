import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_ocean_card.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import 'category_sheet.dart';
import 'spending_period.dart';
import 'when_text.dart';

// The parts the Money tab and its Show all sheet share (mockups
// `Money.dc.html` and `MoneyAll.dc.html`).

/// Where money is spent from: a bank account, a card or Cash, as the
/// "Spent from" row and the sheet's top card show it.
class SpendSource {
  const SpendSource({
    required this.id,
    required this.name,
    required this.kind,
    required this.tail,
    this.bankName,
    this.account,
  });

  final String id;
  final String name;
  final AccountKind kind;

  /// "••2210" for a bank account, "•••• 4417" for a card, "Paid in cash".
  final String tail;
  final String? bankName;

  /// The saved account or card; null for Cash and a removed one.
  final LedgerAccount? account;

  /// "UPI", "CARD" or "CASH", in the card's corner.
  String get kindLabel => switch (kind) {
    AccountKind.creditCard => 'CARD',
    AccountKind.cash => 'CASH',
    _ => 'UPI',
  };

  Color background(LoopdColors c) => kind == AccountKind.cash ? c.cashTint : bankColour(bankName, c);
  Color foreground(LoopdColors c) => kind == AccountKind.cash ? c.textPrimary : const Color(0xFFFFFFFF);

  /// Bank accounts, then cards, then Cash; then any removed account
  /// that still has spending in [report], under the name it was saved with.
  static List<SpendSource> all({
    required List<LedgerAccount> banks,
    required List<LedgerAccount> cards,
    required SpendingReport report,
  }) {
    SpendSource of(LedgerAccount a) => SpendSource(
      id: a.id,
      name: a.nickname,
      kind: a.kind,
      bankName: a.bankName,
      account: a,
      tail: a.last4 == null
          ? (a.bankName ?? '')
          : (a.kind == AccountKind.creditCard ? '•••• ${a.last4}' : '••${a.last4}'),
    );
    final sources = [
      ...banks.map(of),
      ...cards.map(of),
      const SpendSource(id: SystemAccounts.cash, name: 'Cash', kind: AccountKind.cash, tail: 'Paid in cash'),
    ];
    final known = {for (final s in sources) s.id};
    for (final e in report.entries) {
      if (known.add(e.accountId)) {
        sources.add(SpendSource(id: e.accountId, name: e.accountName, kind: e.method.fundingKind, tail: 'Removed'));
      }
    }
    return sources;
  }
}

/// A category's look by id; one that is gone (only reachable by an undo)
/// shows as plain "Category".
LedgerCategory categoryLook(String id, List<LedgerCategory> categories) =>
    categories.where((k) => k.id == id).firstOrNull ??
    LedgerCategory(id: id, name: 'Category', colour: 24, icon: 'dots');

/// One category's share of a total: tile, name, amount, a bar and the share.
class CategoryShareRow extends StatelessWidget {
  const CategoryShareRow({
    required this.category,
    required this.paise,
    required this.totalPaise,
    required this.largestPaise,
    super.key,
  });

  final LedgerCategory category;
  final int paise;
  final int totalPaise;

  /// The biggest category's amount, which fills the bar.
  final int largestPaise;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colour = LoopdCategoryColours.expenseAt(category.colour);
    final share = totalPaise <= 0 ? 0 : (paise * 100 / totalPaise).round();
    final fill = largestPaise <= 0 ? 0.0 : (paise / largestPaise).clamp(0.02, 1.0);
    final amount = formatRupees(paise);
    return Semantics(
      container: true,
      label: '${category.name}, $amount, $share percent',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.sm),
          child: Row(
            children: [
              CategoryTile(colour: category.colour, icon: category.icon, size: 36),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                          ),
                        ),
                        Text(amount, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 15)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: Stack(
                              children: [
                                Container(height: 6, color: c.surfaceRaised),
                                FractionallySizedBox(
                                  widthFactor: fill,
                                  child: Container(height: 6, color: colour),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 40,
                          child: Text(
                            '$share%',
                            textAlign: TextAlign.right,
                            style: LoopdType.micro.copyWith(color: c.textMuted, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A bordered box of rows with hairlines between them.
class SpendingBox extends StatelessWidget {
  const SpendingBox({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
            child,
          ],
        ],
      ),
    );
  }
}

/// Expenses and refunds by day, newest first, each day with its total.
/// Tapping a purchase or a refund calls [onEdit].
class SpendingList extends StatelessWidget {
  const SpendingList({
    required this.entries,
    required this.categories,
    required this.now,
    required this.onEdit,
    this.byMonth = false,
    this.sliver = false,
    this.onBill = false,
    super.key,
  });

  final List<SpendingEntry> entries;
  final List<LedgerCategory> categories;
  final DateTime now;
  final ValueChanged<SpendingEntry> onEdit;

  /// By month instead, each row named by its day: one shop's payments
  /// (round 50, SH2).
  final bool byMonth;

  /// For a [CustomScrollView]: a row is built only when it is about to be
  /// seen. A month of 374 payments froze for 0.3 s when opened.
  final bool sliver;

  /// A card's bill: a split bill's row is all of it, as the bank asks for it
  /// all; anywhere else it is the owner's share (owner, 31 Dec 2026).
  final bool onBill;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = <String, List<SpendingEntry>>{};
    for (final e in entries) {
      (days[byMonth ? e.localDate.substring(0, 7) : e.localDate] ??= []).add(e);
    }
    final box = BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
      border: Border.all(color: c.line),
    );
    final rows = <Widget Function()>[
      for (final (i, MapEntry(key: day, value: items)) in days.entries.indexed) ...[
        if (i > 0) () => Divider(height: 1, thickness: 1, color: c.line),
        () => _DayHeader(
          label: byMonth ? _monthLabel(day, now) : dayLabel(day, now),
          // A day with only refunds, or only family's, has nothing
          // counted in it.
          total: items.every((e) => e.isRefund || e.notMine)
              ? null
              : items.fold(0, (sum, e) => sum! + e.countedPaise + (onBill && !e.notMine ? e.splitPaise : 0)),
        ),
        for (final e in items)
          () => _EntryRow(
            entry: e,
            category: categoryLook(e.categoryId, categories),
            onBill: onBill,
            title: byMonth ? dayLabel(e.localDate, now) : null,
            onEdit: () => onEdit(e),
          ),
      ],
    ];
    if (sliver) {
      return DecoratedSliver(
        decoration: box,
        sliver: SliverPadding(
          // Inside the border.
          padding: const EdgeInsets.all(1),
          sliver: SliverList.builder(itemCount: rows.length, itemBuilder: (_, i) => rows[i]()),
        ),
      );
    }
    return Container(
      decoration: box,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final row in rows) row()]),
    );
  }
}

/// "December", or "December 2025" for an earlier year, from YYYY-MM.
String _monthLabel(String month, DateTime now) {
  final year = int.parse(month.substring(0, 4));
  final name = monthNames[int.parse(month.substring(5, 7)) - 1];
  return year == now.year ? name : '$name $year';
}

/// "Today · Sun 15 Nov", "Yesterday · Sat 14 Nov" or "Fri 13 Nov".
String dayLabel(String localDate, DateTime now) {
  final date = DateTime.parse(localDate);
  final today = DateTime(now.year, now.month, now.day);
  final short =
      '${weekdayNames[date.weekday - 1].substring(0, 3)} ${date.day} ${monthNames[date.month - 1].substring(0, 3)}';
  if (date == today) return 'Today · $short';
  if (date == DateTime(today.year, today.month, today.day - 1)) return 'Yesterday · $short';
  return short;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.total});

  final String label;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = LoopdType.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, LoopdSpace.md, LoopdSpace.lg, LoopdSpace.xs),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            if (total != null) Text(formatRupees(total!), style: style),
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.category, required this.onEdit, this.title, this.onBill = false});

  final SpendingEntry entry;
  final bool onBill;
  final LedgerCategory category;
  final VoidCallback onEdit;

  /// In place of the shop's name, on its own page.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    final (methodColour, methodTint) = switch (e.method) {
      PaymentMethod.creditCard => (c.creditCard, c.creditCardTint),
      PaymentMethod.cash => (c.cash, c.cashTint),
      _ => (c.money, c.moneyTint),
    };
    final String title;
    final String sub;
    final String amount;
    String? tag;
    var split = false;
    if (e.isRefund) {
      title = e.merchant == null ? 'Refund' : 'Refund · ${e.merchant}';
      final bought = e.originalDate == null ? null : DateTime.parse(e.originalDate!);
      final back = DateTime.parse(e.localDate);
      sub = [
        'Back to ${e.method == PaymentMethod.cash ? 'Cash' : e.accountName}',
        if (e.originalId == null) 'not in Loopd',
        if (bought != null) 'bought ${bought.day} ${monthNames[bought.month - 1].substring(0, 3)}',
      ].join(' · ');
      amount = '+${formatRupees(e.amountPaise)}';
      // It counts in its purchase's month (owner, 18 Nov 2026).
      if (bought != null && (bought.month != back.month || bought.year != back.year)) {
        tag = 'Counts in ${monthNames[bought.month - 1].substring(0, 3)}';
      }
    } else {
      title = this.title ?? e.merchant ?? category.name;
      // The category and the time; the dot's colour says how it was paid
      // (owner, 13 Dec 2026: no method or account names).
      sub = '${category.name} · ${clockText(e.occurredAt.toLocal())}';
      // The owner's share of a split bill; the tag says what the friends
      // still owe, or the whole bill once they owe nothing.
      amount = formatRupees(onBill ? e.billPaise : e.amountPaise);
      if (e.refundedPaise > 0) tag = '${formatRupees(e.refundedPaise)} refunded';
      if (e.splitPaise > 0) {
        tag = e.splitLeftPaise > 0
            ? 'Split · ${formatRupees(e.splitLeftPaise)} owed'
            : 'Split · ${formatRupees(e.billPaise)} in all';
        split = true;
      }
    }
    // Not the owner's spending (30d): grey, with a mark in its method's
    // colour, which also shows on its refund.
    if (e.notMine) tag = 'Family';
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 6),
        child: Row(
          children: [
            if (e.isRefund)
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: c.moneyTint, borderRadius: BorderRadius.circular(36 * 0.32)),
                child: Icon(Icons.undo_rounded, size: 19, color: c.money),
              )
            else
              CategoryTile(colour: category.colour, icon: category.icon, size: 36),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(color: methodColour, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: LoopdType.amount.copyWith(
                    color: e.notMine
                        ? c.textMuted
                        : e.isRefund
                        ? c.money
                        : c.textPrimary,
                    fontSize: 15,
                  ),
                ),
                if (tag != null) ...[
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm, vertical: 1),
                    decoration: BoxDecoration(
                      color: e.notMine
                          ? methodTint
                          : split
                          ? c.moneyTint
                          : c.surfaceRaised,
                      borderRadius: BorderRadius.circular(LoopdRadius.pill),
                    ),
                    child: Text(
                      tag,
                      style: LoopdType.micro.copyWith(
                        color: e.notMine
                            ? methodColour
                            : split
                            ? c.money
                            : c.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
    final label = e.isRefund
        ? '$title, $amount, $sub${tag == null ? '' : ', ${tag.toLowerCase()}'}. Edit'
        : '$title, $amount, $sub${tag == null ? '' : ', $tag'}. Edit';
    return LoopdPressable(onTap: onEdit, label: label, pressedScale: 1, child: row);
  }
}

/// The card on top of the Money tab and the Show all sheet (mockups
/// `Money.dc.html` and `MoneyAll.dc.html`; owner's pick, round 24, option
/// B): shaped like a payment card. For all spending it is graphite with a
/// sheen and a gold chip, with the methods as pills; one account, card or
/// Cash becomes that card, in its colour, with its last digits. It is the
/// same in both themes.
class SpendSourceCard extends StatelessWidget {
  const SpendSourceCard({
    required this.source,
    required this.paise,
    required this.caption,
    this.methods = const [],
    super.key,
  });

  /// Null for all accounts and cards.
  final SpendSource? source;
  final int paise;

  /// "Spent in November" and so on.
  final String caption;

  /// What each method spent, for all spending: UPI, Credit Card and Cash,
  /// leaving out a method with nothing.
  final List<(PaymentMethod, int)> methods;

  /// The methods' dots on the ocean card.
  static Color methodColour(PaymentMethod method) => switch (method) {
    PaymentMethod.creditCard => LoopdOceanCard.creditCard,
    PaymentMethod.cash => LoopdOceanCard.cash,
    _ => LoopdOceanCard.upi,
  };

  /// "spent in November": only the first letter changes.
  static String _lowerFirst(String text) => text.isEmpty ? text : text[0].toLowerCase() + text.substring(1);

  static String _methodName(PaymentMethod method) => switch (method) {
    PaymentMethod.creditCard => 'Card',
    PaymentMethod.cash => 'Cash',
    _ => 'UPI',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = source;
    final amount = formatRupees(paise);
    if (s == null) {
      // The ocean card, as on Today (round 42, R, owner, 13 Dec 2026): the
      // period on top, no chip or waves.
      return LoopdOceanCard(
        label: [
          caption,
          amount,
          for (final (method, p) in methods) '${_methodName(method)} ${formatRupees(p)}',
        ].join(', '),
        children: [
          Text(
            caption,
            style: LoopdType.bodyStrong.copyWith(color: LoopdOceanCard.white, fontWeight: FontWeight.w800),
          ),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: LoopdType.amountLarge.copyWith(color: LoopdOceanCard.white, fontSize: 42, letterSpacing: -0.9),
            ),
          ),
          Wrap(
            spacing: LoopdOceanPill.gap,
            runSpacing: LoopdOceanPill.gap,
            children: [
              for (final (method, p) in methods)
                LoopdOceanPill(text: '${_methodName(method)} ${formatRupees(p)}', dot: methodColour(method)),
            ],
          ),
        ],
      );
    }
    // One account's card is the card from Accounts and cards (owner,
    // 13 Dec 2026): what it spent in the period bottom right, with the
    // period under it.
    final last4 = s.account?.last4;
    final item = WalletItem(
      id: s.id,
      kind: s.kind,
      name: s.name,
      bankLine: s.kind == AccountKind.cash ? s.tail : (s.bankName ?? ''),
      digits: switch (s.kind) {
        AccountKind.cash => '',
        _ when last4 == null => s.account == null ? s.tail : '',
        AccountKind.creditCard => '•••• $last4',
        _ => 'A/C •• $last4',
      },
      spentPaise: paise,
      expenses: 0,
      share: 0,
      account: s.account,
    );
    return SizedBox(
      height: WalletCard.height,
      child: WalletCard(
        item: item,
        onTap: null,
        overlaps: false,
        showSpent: true,
        badge: WalletBadge(text: caption, colour: s.foreground(c)),
        label: '${s.name}, $amount, ${_lowerFirst(caption)}',
      ),
    );
  }
}

/// "Spent from" as a wallet (owner's pick D, round 25, 7 Dec 2026): the
/// cards that spent something in the period, stacked, each showing its name,
/// kind and total on the strip left in view; the last shows whole, with its
/// digits. Nothing scrolls sideways. A tap opens that card's own Show all
/// sheet; the Money tab itself is never filtered (owner, 7 Dec 2026).
class SpendWallet extends StatelessWidget {
  const SpendWallet({required this.sources, required this.spent, required this.onTap, super.key});

  /// Every account; one with nothing spent is left out.
  final List<SpendSource> sources;

  /// The period's total for each account, in paise.
  final Map<String, int> spent;
  final ValueChanged<SpendSource> onTap;

  /// How much of each card shows above the next one.
  static const double strip = 52;
  static const double _overlap = 14;
  static const double _lastHeight = 92;

  /// The accounts the wallet shows: those that spent something.
  static List<SpendSource> shown(List<SpendSource> sources, Map<String, int> spent) => [
    for (final s in sources)
      if ((spent[s.id] ?? 0) != 0) s,
  ];

  @override
  Widget build(BuildContext context) {
    final cards = shown(sources, spent);
    final n = cards.length;
    if (n == 0) return const SizedBox.shrink();
    // Larger text needs a taller strip.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final step = strip * scale;
    final last = _lastHeight * scale;
    return SizedBox(
      height: (n - 1) * step + last,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, s) in cards.indexed)
            Positioned(
              top: i * step,
              left: 0,
              right: 0,
              height: i == n - 1 ? last : step + _overlap,
              child: _WalletCard(
                source: s,
                paise: spent[s.id] ?? 0,
                whole: i == n - 1,
                first: i == 0,
                onTap: () => onTap(s),
              ),
            ),
        ],
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({
    required this.source,
    required this.paise,
    required this.whole,
    required this.first,
    required this.onTap,
  });

  final SpendSource source;
  final int paise;

  /// The last card, shown whole with its digits.
  final bool whole;
  final bool first;
  final VoidCallback onTap;

  static const _white = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final base = source.kind == AccountKind.cash ? const Color(0xFF0369A1) : bankColour(source.bankName, c);
    final deep = Color.lerp(base, const Color(0xFF000000), 0.4)!;
    const soft = Color(0xF2FFFFFF);
    const text = _white;
    return LoopdPressable(
      onTap: onTap,
      label: '${source.name}, ${formatRupees(paise)}',
      pressedScale: 0.99,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [base, deep, base],
            stops: const [0, 0.6, 1],
          ),
          // Each card lifts off the one under it; the first has none under it.
          boxShadow: first
              ? const []
              : const [BoxShadow(color: Color(0x38000000), offset: Offset(0, -4), blurRadius: 10)],
        ),
        child: Stack(
          children: [
            // The light on the card's top edge.
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ColoredBox(color: Color(0x29FFFFFF), child: SizedBox(height: 1)),
            ),
            // The sheen across the card, as on the metal card.
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1, -0.6),
                    end: Alignment(1, 0.6),
                    colors: [Color(0x00FFFFFF), Color(0x17FFFFFF), Color(0x00FFFFFF)],
                    stops: [0.35, 0.45, 0.55],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: Text(
                                source.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LoopdType.body.copyWith(color: text, fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              source.kindLabel,
                              style: LoopdType.micro.copyWith(
                                color: soft,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(formatRupees(paise), style: LoopdType.amount.copyWith(color: text, fontSize: 17)),
                    ],
                  ),
                  if (whole) ...[
                    const Spacer(),
                    Text(
                      source.tail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: source.kind == AccountKind.cash
                          ? LoopdType.caption.copyWith(color: soft)
                          : LoopdType.code.copyWith(color: soft, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
