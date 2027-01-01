import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/repayment_matches.dart';
import '../../../core/capture_inbox/ticket_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/shows/show_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_chip.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_page_header.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import '../../tickets/tickets.dart';
import 'lending_card.dart';
import 'own_transfers.dart';
import 'pair_card.dart';
import 'pair_parts.dart';
import 'review_deck.dart';
import 'review_look.dart';
import 'review_parts.dart';
import 'same_payment_card.dart';
import 'show_cards.dart';
import 'ticket_cards.dart';
import 'waiting.dart';

/// The Review Inbox, one card at a time (29j; owner, 28 Dec 2026): see
/// [ReviewDeck]. Under it, when several payments wait, By bank shows one bank's
/// and saves its ready ones together, and By shop saves a shop's in one
/// category. Nothing in it is saved until the owner says so.
class ReviewInboxScreen extends ConsumerStatefulWidget {
  const ReviewInboxScreen({
    required this.onReview,
    required this.onLend,
    required this.onReviewTicket,
    this.bankCode,
    this.spoken,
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

  /// The card told by voice to be accepted or deleted (canvas 42e).
  final SpokenReview? spoken;

  /// Today, for the tickets' days.
  final DateTime Function() clock;

  @override
  ConsumerState<ReviewInboxScreen> createState() => _ReviewInboxScreenState();
}

class _ReviewInboxScreenState extends ConsumerState<ReviewInboxScreen> {
  late String? _bank = widget.bankCode;

  late SpokenReview? _spoken = widget.spoken;

  SpokenReview? _takeSpoken() {
    final spoken = _spoken;
    _spoken = null;
    return spoken;
  }

  /// By bank, or By shop (owner, 29 Nov 2026).
  bool _byShop = false;

  /// [one] as a card of the deck, with what a slide each way and a tap do.
  DeckCard _card(
    Object one, {
    required Map<String, LedgerAccount> accounts,
    required List<LedgerCategory> categories,
    required Map<String, RepaymentMatch> matches,
    required Set<String> questions,
    required Map<String, SpendingEntry> refunds,
  }) {
    DeckCard card(
      Widget child, {
      DeckAction? left,
      DeckAction? right,
      DeckAction? accept,
      DeckAction? delete,
      VoidCallback? onOpen,
    }) => DeckCard(
      id: waitingKey(one),
      label: waitingLabel(one),
      // Payments in the review orange (owner, 28 Dec 2026).
      paper: waitingPaper(one, context.colors, money: context.colors.review),
      left: left,
      right: right,
      accept: accept,
      delete: delete,
      onOpen: onOpen,
      child: child,
    );
    switch (one) {
      case InboxItem(isLent: true):
        return card(LendingCard.lent(item: one, account: accounts[one.accountId], onLend: widget.onLend));
      case InboxItem() when questions.contains(one.id):
        return card(
          LendingCard.question(item: one, account: accounts[one.accountId], onLend: widget.onLend),
          delete: (label: 'Delete', run: () => deleteFromInbox(context, ref, one)),
        );
      case InboxItem() when matches[one.id] != null:
        return card(
          LendingCard.repayment(
            match: matches[one.id]!,
            account: accounts[one.accountId],
            onLend: widget.onLend,
            onReview: widget.onReview,
          ),
          delete: (label: 'Delete', run: () => deleteFromInbox(context, ref, one)),
        );
      case InboxItem(isCardRefund: true):
        final purchase = refunds[one.id];
        final category = purchase == null ? null : categoryLook(purchase.categoryId, categories);
        return card(
          InboxItemCard(
            item: one,
            account: accounts[one.accountId],
            refundFor: purchase == null ? null : (purchase, category!),
          ),
          left: (label: 'Delete', run: () => deleteFromInbox(context, ref, one)),
          right: purchase == null
              ? null
              : (
                  label: 'Add refund',
                  run: () => addRefund(context, ref, one, purchase, name: purchaseName(purchase, category!)),
                ),
          onOpen: () => widget.onReview(context, one.id),
        );
      case InboxItem():
        final category = one.categoryId == null ? null : categoryLook(one.categoryId!, categories);
        return card(
          InboxItemCard(item: one, account: accounts[one.accountId], category: category),
          left: one.state == InboxState.notSpending
              ? (label: 'Dismiss', run: () => dismissItem(context, ref, one))
              : (label: 'Delete', run: () => deleteFromInbox(context, ref, one)),
          right: one.state == InboxState.ready
              ? (label: 'Save', run: () => looksGood(context, ref, one, categoryName: category?.name))
              : null,
          accept: one.kind == InboxKind.cardPayment
              ? (
                  label: 'Save',
                  run: () =>
                      dismissItem(context, ref, one, accepted: 'Card bill ${formatRupees(one.amountPaise)} accepted'),
                )
              : null,
          onOpen: () => widget.onReview(context, one.id),
        );
      case final InboxPair pair:
        return card(
          PairCard(pair: pair, accounts: accounts),
          // Where only the amount matches there is nothing to slide away: it
          // would take two messages, and one may be a real payment.
          left: pair.isSure
              ? (label: 'Dismiss', run: () => dismissPair(context, ref, pair))
              : pair.into == null
              ? (label: 'Delete', run: () => deleteFromInbox(context, ref, pair.out))
              : null,
          // "Accept the card bill" is the Yes of its question, unless only the
          // amount makes it look like one.
          accept: pair.isSure || (pair.kind == PairKind.cardBill && pair.evidence == PairEvidence.bankSays)
              ? (
                  label: 'Save',
                  run: () => dismissPair(
                    context,
                    ref,
                    pair,
                    accepted:
                        '${pair.kind == PairKind.cardBill ? 'Card bill' : 'Self transfer'} '
                        '${formatRupees(pair.out.amountPaise)} accepted',
                  ),
                )
              : null,
          onOpen: () => openPair(context, pair, accounts),
        );
      case final SamePayment same:
        return card(SamePaymentCard(same: same, account: accounts[same.item.accountId], onReview: widget.onReview));
      case final TicketDraft ticket:
        return card(
          TicketCard(ticket: ticket, clock: widget.clock),
          left: (label: 'Delete', run: () => deleteTicket(context, ref, ticket)),
          right: ticket.isMissing ? null : (label: 'Save', run: () => saveTicket(context, ref, ticket)),
          onOpen: () => widget.onReviewTicket(context, ticket),
        );
      case final ShowTicket show:
        return card(
          ShowTicketView(show: show, clock: widget.clock),
          left: (label: 'Delete', run: () => moveShow(context, ref, show, ShowStatus.deleted)),
          right: (label: 'Save', run: () => moveShow(context, ref, show, ShowStatus.saved)),
        );
    }
    throw ArgumentError.value(one);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final viewAsync = ref.watch(inboxViewProvider);
    final view = viewAsync.value;
    // For their names, whether something waits or not.
    final accounts = {
      for (final kind in const [AccountKind.bank, AccountKind.creditCard])
        for (final account in ref.watch(accountsOfKindProvider(kind)).value ?? const <LedgerAccount>[])
          account.id: account,
    };
    final children = <Widget>[
      // Back, the title and the count on one line (owner, 12 Dec 2026).
      LoopdPageHeader(
        title: 'Review Inbox',
        trailing: view == null
            ? null
            : LoopdBadge(label: view.isEmpty ? 'Done' : '${view.count} New', color: c.review, tint: c.reviewTint),
      ),
      const SizedBox(height: 18),
      if (viewAsync.hasError)
        const LoopdErrorNote('The Review Inbox could not be read. Close it and open it again.')
      else if (view == null)
        // A shimmer until it has loaded, so the card never fills in in steps.
        const LoopdSkeletonCard(height: 236, label: 'Loading the Review Inbox')
      else if (view.isEmpty && view.lent.isEmpty)
        const _AllCaughtUp()
      else
        ..._waiting(view, accounts),
      if (view != null && view.ownTransfers.isNotEmpty) ...[
        const SizedBox(height: LoopdSpace.xxl),
        OwnTransferLines(transfers: view.ownTransfers, accounts: accounts),
      ],
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 60),
          children: children,
        ),
      ),
    );
  }

  List<Widget> _waiting(InboxView view, Map<String, LedgerAccount> accounts) {
    final c = context.colors;
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    // Money from someone who owes money asks if it is money back, and other
    // money in if it is lending (owner, 6 Dec 2026), so neither is one of its
    // bank's payments.
    final matches = {for (final match in ref.watch(repaymentMatchesProvider)) match.item.id: match};
    final questions = {for (final item in ref.watch(lendingQuestionsProvider)) item.id};
    final items = [
      for (final item in view.items)
        if (!matches.containsKey(item.id) && !questions.contains(item.id)) item,
    ];
    final groups = groupByBank(items);
    // A bank emptied by Looks Good falls back to all.
    final bank = groups.where((group) => group.code == _bank).firstOrNull;
    final shown = [
      for (final one in bank == null ? waitingOf(view) : bank.items)
        _card(
          one,
          accounts: accounts,
          categories: categories,
          matches: matches,
          questions: questions,
          refunds: view.refunds,
        ),
    ];
    // One tap for every ready one of a bank (owner, 29 Nov 2026).
    final together = bank ?? (groups.length == 1 ? groups.single : null);
    final shops = _byShop ? groupByShop(items) : const <ShopGroup>[];
    return [
      ReviewDeck(
        // Another bank is another deck.
        key: ValueKey(bank?.code),
        cards: shown,
        // Room for a whole show ticket when there is one.
        minHeight: bank == null && view.shows.isNotEmpty ? 440 : 300,
        takeSpoken: _takeSpoken,
      ),
      if (items.length > 1 || bank != null) ...[
        const SizedBox(height: LoopdSpace.xl),
        LoopdSegmented<bool>(
          segments: [
            LoopdSegment(value: false, label: 'By bank', color: c.textPrimary),
            LoopdSegment(value: true, label: 'By shop', color: c.textPrimary),
          ],
          selected: _byShop,
          onChanged: (byShop) => setState(() {
            _byShop = byShop;
            _bank = null;
          }),
        ),
        const SizedBox(height: 18),
        if (_byShop) ...[
          Text(
            shops.isEmpty
                ? 'No shop has more than one payment waiting.'
                : 'Shops with more than one payment. Pick a category once to save them all with it; Loopd '
                      'remembers it for that shop.',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
          ),
          const SizedBox(height: LoopdSpace.lg),
          for (final shop in shops) ...[
            // Keyed by shop, so a saved card's open picker never passes to the
            // card that takes its place.
            _ShopCard(key: ValueKey(shop.name), shop: shop, categories: categories),
            const SizedBox(height: LoopdSpace.lg),
          ],
        ] else ...[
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
                    selected: bank == group,
                    onTap: () => setState(() => _bank = group.code),
                  ),
              ],
            ),
          ),
          if (together != null && together.readyCount > 1) ...[
            const SizedBox(height: 14),
            LoopdButton(
              label: 'Looks Good all ${together.readyCount}',
              trailingIcon: Icons.check_rounded,
              onTap: () => looksGoodAll(context, ref, together.items),
            ),
          ],
        ],
      ],
    ];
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
