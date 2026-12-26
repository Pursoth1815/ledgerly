import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/repayment_matches.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_chip.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_page_header.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'lending_card.dart';
import 'pair_parts.dart';
import 'review_look.dart';
import 'review_parts.dart';
import 'same_payment_card.dart';
import 'ticket_cards.dart';

/// The Review Inbox, grouped by bank (mockup `ReviewImport.dc.html`, S5;
/// owner, 29 Nov 2026): filter chips by bank, then one section per bank.
/// Nothing in it is saved until Looks Good.
class ReviewInboxScreen extends ConsumerStatefulWidget {
  const ReviewInboxScreen({
    required this.onReview,
    required this.onLend,
    required this.onReviewTicket,
    this.bankCode,
    this.clock = DateTime.now,
    super.key,
  });

  /// Opens an item's Transaction details.
  final OpenReviewItem onReview;

  /// Opens the lending sheet: Add to Lending, or Record as repayment.
  final OpenLending onLend;

  /// Opens a ticket SMS as "Check this ticket" (mockup T5).
  final OpenTicketReview onReviewTicket;

  /// The bank to show first, as tapped in the import summary; null for all.
  final String? bankCode;

  /// Today, for the tickets' days.
  final DateTime Function() clock;

  /// Rows shown for each bank before "Show all".
  static const rowsPerBank = 3;

  @override
  ConsumerState<ReviewInboxScreen> createState() => _ReviewInboxScreenState();
}

class _ReviewInboxScreenState extends ConsumerState<ReviewInboxScreen> {
  late String? _bank = widget.bankCode;

  /// By bank, or By shop (owner, 29 Nov 2026).
  bool _byShop = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final viewAsync = ref.watch(inboxViewProvider);
    final banks = ref.watch(accountsOfKindProvider(AccountKind.bank)).value ?? const [];
    final cards = ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value ?? const [];
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    final accounts = {
      for (final a in [...banks, ...cards]) a.id: a,
    };
    final view = viewAsync.value;
    // Money from someone who owes money has its own card, and so does other
    // money in that may be lending (owner, 6 Dec 2026), so it is not in its
    // bank's section too.
    final matches = view == null ? const <RepaymentMatch>[] : ref.watch(repaymentMatchesProvider);
    final questions = view == null ? const <InboxItem>[] : ref.watch(lendingQuestionsProvider);
    final matched = {for (final match in matches) match.item.id, for (final item in questions) item.id};
    final items = view?.items.where((item) => !matched.contains(item.id)).toList();
    final groups = items == null ? const <BankGroup>[] : groupByBank(items);
    // A bank emptied by Looks Good falls back to all.
    final bank = groups.any((g) => g.code == _bank) ? _bank : null;
    final shown = bank == null ? groups : groups.where((g) => g.code == bank).toList();

    final children = <Widget>[
      // Back, the title and the count on one line (owner, 12 Dec 2026).
      LoopdPageHeader(
        title: 'Review Inbox',
        trailing: view == null
            ? null
            : LoopdBadge(label: view.isEmpty ? 'Done' : '${view.count} New', color: c.review, tint: c.reviewTint),
      ),
      const SizedBox(height: LoopdSpace.sm),
      Text(
        'Nothing is saved until you confirm it.',
        textAlign: TextAlign.center,
        style: LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
      ),
      const SizedBox(height: 18),
    ];

    if (viewAsync.hasError) {
      children.add(const LoopdErrorNote('The Review Inbox could not be read. Close it and open it again.'));
    } else if (view == null) {
      // A shimmer until it has loaded, so the list never fills in in steps.
      children.addAll(const [
        LoopdSkeletonCard(height: 236, label: 'Loading the Review Inbox'),
        SizedBox(height: LoopdSpace.lg),
        LoopdSkeletonCard(height: 236, label: 'Loading the Review Inbox'),
      ]);
    } else if (view.isEmpty) {
      if (view.lent.isEmpty) children.add(const _AllCaughtUp());
    } else if (items!.isNotEmpty) {
      children
        ..add(
          LoopdSegmented<bool>(
            segments: [
              LoopdSegment(value: false, label: 'By bank', color: c.textPrimary),
              LoopdSegment(value: true, label: 'By shop', color: c.textPrimary),
            ],
            selected: _byShop,
            onChanged: (byShop) => setState(() => _byShop = byShop),
          ),
        )
        ..add(const SizedBox(height: 18));
    }
    // Is this lending? (L4c) and Money back? (L4) are first, and like self
    // transfers only with every bank shown, and never in By shop.
    if (bank == null && (!_byShop || items!.isEmpty)) {
      for (final item in questions) {
        children
          ..add(
            LendingCard.question(
              key: ValueKey(item.id),
              item: item,
              account: accounts[item.accountId],
              onLend: widget.onLend,
            ),
          )
          ..add(const SizedBox(height: 18));
      }
      for (final match in matches) {
        children
          ..add(
            LendingCard.repayment(
              key: ValueKey(match.item.id),
              match: match,
              account: accounts[match.item.accountId],
              onLend: widget.onLend,
              onReview: widget.onReview,
            ),
          )
          ..add(const SizedBox(height: 18));
      }
    }
    // Same payment? (26e), like every question only with every bank shown.
    if (view != null && bank == null && (!_byShop || items!.isEmpty)) {
      for (final same in view.same) {
        children
          ..add(
            SamePaymentCard(
              key: ValueKey(same.item.id),
              same: same,
              account: accounts[same.item.accountId],
              onReview: widget.onReview,
            ),
          )
          ..add(const SizedBox(height: 18));
      }
    }
    // Self transfers come first, above the banks (owner, 30 Nov 2026), and
    // only with all of them shown. Never in By shop.
    if (view != null && view.pairs.isNotEmpty && bank == null && (!_byShop || items!.isEmpty)) {
      children
        ..add(SelfTransferSection(pairs: view.pairs, accounts: accounts))
        ..add(const SizedBox(height: 18));
    }
    // Tickets from SMS (T4), like self transfers only with every bank shown.
    if (view != null && view.tickets.isNotEmpty && bank == null && (!_byShop || items!.isEmpty)) {
      children
        ..add(TicketSection(tickets: view.tickets, onReview: widget.onReviewTicket, clock: widget.clock))
        ..add(const SizedBox(height: 18));
    }
    if (items != null && items.isNotEmpty && _byShop) {
      final shops = groupByShop(items);
      children
        ..add(
          Text(
            shops.isEmpty
                ? 'No shop has more than one payment waiting.'
                : 'Shops with more than one payment. Pick a category once to save them all with it; Loopd '
                      'remembers it for that shop.',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
          ),
        )
        ..add(const SizedBox(height: LoopdSpace.lg));
      for (final shop in shops) {
        children
          // Keyed by shop, so a saved card's open picker never passes to the
          // card that takes its place.
          ..add(_ShopCard(key: ValueKey(shop.name), shop: shop, categories: categories))
          ..add(const SizedBox(height: LoopdSpace.lg));
      }
    } else if (items != null && items.isNotEmpty) {
      children
        ..add(
          Semantics(
            container: true,
            label: 'Filter by bank',
            child: Wrap(
              spacing: LoopdSpace.sm,
              runSpacing: LoopdSpace.sm,
              children: [
                LoopdChip(
                  label: 'All ${items.length}',
                  selected: bank == null,
                  onTap: () => setState(() => _bank = null),
                ),
                for (final group in groups)
                  LoopdChip(
                    label: '${group.shortName} ${group.items.length}',
                    dotColor: group.colourIn(c),
                    selected: bank == group.code,
                    onTap: () => setState(() => _bank = group.code),
                  ),
              ],
            ),
          ),
        )
        ..add(const SizedBox(height: 18));
      for (final group in shown) {
        children
          ..add(
            _BankSection(
              group: group,
              limit: bank == null ? ReviewInboxScreen.rowsPerBank : null,
              accounts: accounts,
              categories: categories,
              onReview: widget.onReview,
              onShowAll: () => setState(() => _bank = group.code),
            ),
          )
          ..add(const SizedBox(height: LoopdSpace.lg));
      }
    }

    // Last: they are never New, and wait only to be added to Lending (L4).
    if (view != null && bank == null && (!_byShop || items!.isEmpty)) {
      for (final item in view.lent) {
        children
          ..add(
            LendingCard.lent(
              key: ValueKey(item.id),
              item: item,
              account: accounts[item.accountId],
              onLend: widget.onLend,
            ),
          )
          ..add(const SizedBox(height: 18));
      }
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 60),
          children: children,
        ),
      ),
    );
  }
}

class _BankSection extends StatelessWidget {
  const _BankSection({
    required this.group,
    required this.limit,
    required this.accounts,
    required this.categories,
    required this.onReview,
    required this.onShowAll,
  });

  final BankGroup group;

  /// How many rows to show; null for all.
  final int? limit;
  final Map<String, LedgerAccount> accounts;
  final List<LedgerCategory> categories;
  final OpenReviewItem onReview;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final items = limit == null ? group.items : group.items.take(limit!).toList();
    final more = group.items.length - items.length;
    return Semantics(
      container: true,
      label: '${group.name}, ${group.items.length} payments',
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.section),
          border: Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
              child: Row(
                children: [
                  LoopdMiniCard(color: group.colourIn(c)),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(group.name, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          groupLine(group),
                          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  // A dot is enough (owner, 29 Nov 2026).
                  if (group.needsLook)
                    Semantics(
                      label: 'Some to check',
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: c.review, shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
            ),
            // One tap for every ready one of this bank (owner, 29 Nov 2026).
            if (group.readyCount >= 2) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 0, LoopdSpace.lg, 14),
                child: _LooksGoodAll(group: group),
              ),
            ],
            for (final item in items) ...[
              Divider(height: 1, thickness: 1, color: c.line),
              // Money sent to a person has its own card (L4), in its bank.
              if (item.reasons.firstOrNull == LookReason.toPerson)
                Padding(
                  padding: const EdgeInsets.all(LoopdSpace.md),
                  child: LendingCard.ask(item: item, account: accounts[item.accountId], onReview: onReview),
                )
              else
                InboxRow(
                  item: item,
                  account: accounts[item.accountId],
                  category: item.categoryId == null ? null : categoryLook(item.categoryId!, categories),
                  onReview: onReview,
                ),
            ],
            if (more > 0) ...[
              Divider(height: 1, thickness: 1, color: c.line),
              LoopdPressable(
                onTap: onShowAll,
                pressedScale: 1,
                label: 'Show all ${group.items.length} from ${group.name}',
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  child: Text(
                    'Show all ${group.items.length} from ${group.name}',
                    style: LoopdType.small.copyWith(color: c.textPrimary),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One shop in the By shop view (mockup S6): its payments, the banks they
/// were paid from and the total; Pick category shows the categories, and
/// one tap saves them all in it, with one Undo.
class _ShopCard extends ConsumerStatefulWidget {
  const _ShopCard({required this.shop, required this.categories, super.key});

  final ShopGroup shop;
  final List<LedgerCategory> categories;

  @override
  ConsumerState<_ShopCard> createState() => _ShopCardState();
}

class _ShopCardState extends ConsumerState<_ShopCard> {
  bool _picking = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shop = widget.shop;
    final shared = shop.sharedCategoryId;
    final look = shared == null ? null : categoryLook(shared, widget.categories);
    final n = shop.items.length;
    return Semantics(
      container: true,
      label: '${shop.name}, $n payments',
      child: Container(
        padding: const EdgeInsets.all(LoopdSpace.lg),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.section),
          border: Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (look != null)
                  CategoryTile(colour: look.colour, icon: look.icon, size: 42)
                else
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.surfaceRaised, shape: BoxShape.circle),
                    child: Text(
                      shop.name.characters.first.toUpperCase(),
                      style: LoopdType.label.copyWith(color: c.textSecondary),
                    ),
                  ),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          shop.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 16),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${shop.line} · ${look?.name ?? 'Misc'}',
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                      Text(
                        shop.bankNames.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LoopdSpace.sm),
                Text(
                  formatRupees(shop.totalPaise),
                  style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!_picking)
              LoopdButton(
                label: 'Pick category for all $n',
                style: LoopdButtonStyle.outlined,
                onTap: () => setState(() => _picking = true),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Text('Save all $n as', style: LoopdType.small.copyWith(color: c.textSecondary)),
                  ),
                  LoopdPressable(
                    onTap: () => setState(() => _picking = false),
                    label: 'Cancel',
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
                      alignment: Alignment.center,
                      child: Text('Cancel', style: LoopdType.small.copyWith(color: c.textPrimary)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: LoopdSpace.sm,
                runSpacing: LoopdSpace.sm,
                children: [
                  for (final category in widget.categories)
                    LoopdChip(
                      label: category.name,
                      dotColor: LoopdCategoryColours.expenseAt(category.colour),
                      onTap: () => looksGoodAll(context, ref, shop.items, category: category),
                    ),
                ],
              ),
            ],
            if (shop.lookCount > 0) ...[
              const SizedBox(height: 10),
              Text(
                '${shop.lookCount} more from this shop need a look',
                style: LoopdType.caption.copyWith(color: c.review, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LooksGoodAll extends ConsumerWidget {
  const _LooksGoodAll({required this.group});

  final BankGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LoopdButton(
    label: 'Looks Good all ${group.readyCount}',
    trailingIcon: Icons.check_rounded,
    onTap: () => looksGoodAll(context, ref, group.items),
  );
}

class _AllCaughtUp extends StatelessWidget {
  const _AllCaughtUp();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.xl, vertical: 48),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LoopdRadius.section),
        border: Border.all(color: c.line, width: 1.5),
      ),
      child: Column(
        children: [
          Text('All caught up', style: LoopdType.heading.copyWith(color: c.textPrimary)),
          const SizedBox(height: LoopdSpace.sm),
          Text(
            'New payments from SMS will wait here.',
            textAlign: TextAlign.center,
            style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
