import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/routing/route_paths.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_card_stack.dart';
import '../../../design_system/components/loopd_chip.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'pair_card.dart';
import 'review_look.dart';
import 'review_parts.dart';
import 'same_payment_card.dart';
import 'ticket_cards.dart';

/// Today's "Waiting for confirmation" (mockup `Main.dc.html`, review round
/// 1): the newest detected payment as a full card, with the edges of the
/// others peeking out below it; they open the Review Inbox. Nothing shows
/// when the inbox is empty. A ticket SMS is on top only when no payment
/// waits.
class ReviewStack extends ConsumerWidget {
  const ReviewStack({required this.onReview, required this.onReviewTicket, super.key});

  final OpenReviewItem onReview;
  final OpenTicketReview onReviewTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // A card bill adjustment shows on the bill's own card instead (B5).
    final view = ref.watch(inboxViewProvider).value?.withoutBillAdjustments();
    if (view == null || view.isEmpty) return const SizedBox.shrink();
    // The newest one first, whether it is a payment or a self transfer
    // (owner, 30 Nov 2026).
    final item = view.items.firstOrNull;
    final pair = view.pairs.firstOrNull;
    final top = item == null || (pair != null && !pair.newest.isBefore(item.occurredAt)) ? null : item;
    final banks = ref.watch(accountsOfKindProvider(AccountKind.bank)).value ?? const [];
    final cards = ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value ?? const [];
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    final accounts = {
      for (final a in [...banks, ...cards]) a.id: a,
    };
    final categoryId = top?.categoryId;
    final category = categoryId == null ? null : categoryLook(categoryId, categories);
    void openInbox() => context.push(RoutePaths.review);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: c.review, shape: BoxShape.circle),
            ),
            const SizedBox(width: LoopdSpace.sm),
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Waiting for confirmation', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
              ),
            ),
            LoopdBadge(label: view.count == 1 ? 'New' : '${view.count} New', color: c.review, tint: c.reviewTint),
          ],
        ),
        const SizedBox(height: 10),
        LoopdCardStack(
          behind: view.count - 1,
          onOpen: openInbox,
          openLabel: 'Open Review Inbox, ${view.count - 1} more waiting',
          top: switch ((top, pair, view.same.firstOrNull, view.tickets.firstOrNull)) {
            (final item?, _, _, _) => _TopCard(
              item: item,
              account: accounts[item.accountId],
              category: category,
              onReview: onReview,
            ),
            (null, final pair?, _, _) => PairCard(pair: pair, accounts: accounts),
            (null, null, final same?, _) => SamePaymentCard(
              same: same,
              account: accounts[same.item.accountId],
              onReview: onReview,
            ),
            (null, null, null, final ticket?) => TicketCard(ticket: ticket, onReview: onReviewTicket),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}

class _TopCard extends ConsumerWidget {
  const _TopCard({required this.item, required this.account, required this.category, required this.onReview});

  final InboxItem item;
  final LedgerAccount? account;
  final LedgerCategory? category;
  final OpenReviewItem onReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final look = item.state == InboxState.needsLook;
    // An unclear one has an orange border and one orange Review button.
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(LoopdRadius.section),
        border: Border.all(color: look ? c.review : c.line, width: look ? 1.5 : 1),
      ),
      child: Semantics(
        container: true,
        label: '${itemTitle(item)}, ${formatRupees(item.amountPaise)}${look ? ', needs your review' : ''}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InboxItemHead(item: item, category: category),
            const SizedBox(height: LoopdSpace.lg),
            InboxSourceStrip(item: item, account: account),
            if (item.state == InboxState.ready) ...[
              const SizedBox(height: LoopdSpace.lg),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Category',
                      style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                  ),
                  LoopdChip(label: category?.name ?? 'Misc'),
                ],
              ),
            ],
            const SizedBox(height: LoopdSpace.lg),
            switch (item.state) {
              InboxState.ready => Row(
                children: [
                  Expanded(
                    child: LoopdButton(
                      label: 'Review',
                      style: LoopdButtonStyle.outlined,
                      onTap: () => onReview(context, item.id),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LoopdButton(
                      label: 'Looks Good',
                      trailingIcon: Icons.check_rounded,
                      onTap: () => looksGood(context, ref, item, categoryName: category?.name),
                    ),
                  ),
                ],
              ),
              InboxState.needsLook => LoopdButton(
                label: 'Review',
                accent: c.review,
                trailingIcon: Icons.arrow_forward_rounded,
                onTap: () => onReview(context, item.id),
              ),
              InboxState.notSpending => Row(
                children: [
                  Expanded(
                    child: LoopdButton(
                      label: 'Correct',
                      style: LoopdButtonStyle.outlined,
                      onTap: () => onReview(context, item.id),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LoopdButton(
                      label: 'Dismiss',
                      style: LoopdButtonStyle.solid,
                      onTap: () => dismissItem(context, ref, item),
                    ),
                  ),
                ],
              ),
            },
          ],
        ),
      ),
    );
  }
}
