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
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'pair_card.dart';
import 'review_look.dart';
import 'review_parts.dart';

/// Today's "Waiting for confirmation" (mockup `Main.dc.html`, review round
/// 1): the newest detected payment as a full card, with the edges of the
/// others peeking out below it; they open the Review Inbox. Nothing shows
/// when the inbox is empty.
class ReviewStack extends ConsumerWidget {
  const ReviewStack({required this.onReview, this.onAddAccount, super.key});

  final OpenReviewItem onReview;

  /// Adds a bank or card when there is none to pick (S12 and S13).
  final AddAccountAction? onAddAccount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final view = ref.watch(inboxViewProvider).value;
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
          top: top == null
              ? PairCard(pair: pair!, accounts: accounts, onAddAccount: onAddAccount)
              : _TopCard(item: top, account: accounts[top.accountId], category: category, onReview: onReview),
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
    final when = shortDayTime(item.occurredAt);
    final isCard = item.method == PaymentMethod.creditCard;
    final (chip, chipColour, chipTint) = switch (item.method?.shownAs) {
      PaymentMethod.creditCard => ('CC', c.creditCard, c.creditCardTint),
      PaymentMethod.upi => ('UPI', c.money, c.moneyTint),
      _ => (null, c.textMuted, c.surfaceRaised),
    };
    final sourceTitle = account == null
        ? (bankLabel(item) ?? 'Account not known')
        // A blank nickname falls back to the bank's name; say it once.
        : [account!.nickname, if (account!.bankName case final bank? when bank != account!.nickname) bank].join(' · ');
    final sourceLine = look || item.state == InboxState.notSpending
        ? itemLine(item, account: account)
        : [
            if (isCard)
              'Credit card ••${item.last4 ?? account?.last4 ?? ''}'
            else
              ['Bank account', if (account?.last4 ?? item.last4 case final last4?) '••$last4'].join(' '),
            if (item.channel == 'upi_qr') 'paid by UPI QR',
          ].join(' · ');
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
            Row(
              children: [
                InboxAvatar(item: item, category: category, size: 42),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemTitle(item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Detected from SMS · $when',
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.lg),
            Text(formatRupees(item.amountPaise), style: LoopdType.amountLarge.copyWith(color: c.textPrimary)),
            const SizedBox(height: LoopdSpace.lg),
            LoopdSourceStrip(
              leading: account == null
                  ? LoopdMiniCard(color: c.cardBlank)
                  : LoopdMiniCard(color: bankColour(account!.bankName, c), lastFour: account!.last4),
              title: sourceTitle,
              subtitle: sourceLine,
              trailing: chip == null ? null : LoopdBadge(label: chip, color: chipColour, tint: chipTint),
            ),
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

/// The bank's name when no saved account matched, such as "YES BANK".
String? bankLabel(InboxItem item) {
  final groups = groupByBank([item]);
  return groups.isEmpty ? null : groups.single.name;
}
