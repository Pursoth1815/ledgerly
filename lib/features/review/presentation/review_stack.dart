import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/ticket_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/shows/show_types.dart';
import '../../../design_system/components/loopd_card_stack.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import '../../tickets/tickets.dart';
import 'pair_card.dart';
import 'review_parts.dart';
import 'same_payment_card.dart';
import 'ticket_cards.dart';
import 'waiting.dart';

/// Today's "Waiting for confirmation" (29f; owner, 28 Dec 2026): the first
/// card with up to two plain ones fanned out behind it, each in its own
/// colour. It has no buttons: a tap opens the Review Inbox, with the same card
/// in front. Nothing shows when the inbox is empty.
class ReviewStack extends ConsumerWidget {
  const ReviewStack({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // A card bill adjustment shows on the bill's own card instead (B5).
    final view = ref.watch(inboxViewProvider).value?.withoutBillAdjustments();
    if (view == null || view.isEmpty) return const SizedBox.shrink();
    final waiting = waitingOf(view);
    final accounts = {
      for (final kind in const [AccountKind.bank, AccountKind.creditCard])
        for (final account in ref.watch(accountsOfKindProvider(kind)).value ?? const <LedgerAccount>[])
          account.id: account,
    };
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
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
            Container(
              padding: const EdgeInsets.fromLTRB(11, LoopdSpace.xs, 6, LoopdSpace.xs),
              decoration: BoxDecoration(color: c.reviewTint, borderRadius: BorderRadius.circular(LoopdRadius.pill)),
              child: Row(
                children: [
                  Text(
                    view.count == 1 ? 'New' : '${view.count} New',
                    style: LoopdType.caption.copyWith(color: c.review, fontWeight: FontWeight.w800),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 16, color: c.review),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LoopdCardStack(
          behind: [for (final one in waiting.skip(1).take(2)) waitingPaper(one, c)],
          onOpen: () => context.push(RoutePaths.review),
          openLabel: '${waitingLabel(waiting.first)}. ${view.count} waiting, open the Review Inbox',
          top: switch (waiting.first) {
            final InboxItem item => InboxItemCard(
              item: item,
              account: accounts[item.accountId],
              category: item.categoryId == null ? null : categoryLook(item.categoryId!, categories),
              brief: true,
            ),
            final InboxPair pair => PairCard(pair: pair, accounts: accounts),
            final SamePayment same => SamePaymentCard(same: same, account: accounts[same.item.accountId]),
            final TicketDraft ticket => TicketCard(ticket: ticket, clock: clock),
            final ShowTicket show => ShowPass(show: show, now: clock()),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}
