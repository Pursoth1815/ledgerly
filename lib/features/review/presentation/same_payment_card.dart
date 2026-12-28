import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/banks.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart' show shortDate;
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'review_parts.dart';

/// "Is this the same payment?" (mockup 26e): a message that tells of an amount
/// saved already, such as the bank's debit after a SIP's own message. Yes adds
/// nothing; No opens it to review, as any other payment.
class SamePaymentCard extends ConsumerWidget {
  const SamePaymentCard({required this.same, required this.account, this.onReview, super.key});

  final SamePayment same;
  final LedgerAccount? account;

  /// Opens it when it is another payment. Without it the card has no answers:
  /// Today's opens the Review Inbox.
  final OpenReviewItem? onReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final SamePayment(:item, :saved) = same;
    final amount = formatRupees(item.amountPaise);
    final what = item.method == PaymentMethod.autoDebit ? 'auto-debit' : 'payment';
    final shop = saved.merchant?.trim() ?? '';
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Same payment? $amount',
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.reviewTint, shape: BoxShape.circle),
                  child: Icon(Icons.arrow_outward_rounded, size: 20, color: c.review),
                ),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$amount $what', style: LoopdType.heading.copyWith(color: c.textPrimary, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(
                        '${_from()} · ${shortDate(item.occurredAt.toLocal())}',
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.md),
            Text(
              'You saved $amount${shop.isEmpty ? '' : ' for $shop'} on ${shortDate(saved.occurredAt.toLocal())}. '
              'Is this the same payment?',
              style: LoopdType.small.copyWith(color: c.textSecondary, height: 1.45),
            ),
            if (onReview case final onReview?) ...[
              const SizedBox(height: LoopdSpace.md),
              _Answer(label: 'Yes, the same', note: 'nothing is added', filled: true, onTap: () => _yes(context, ref)),
              const SizedBox(height: LoopdSpace.sm),
              _Answer(label: 'No, another one', note: 'review it', onTap: () => _no(context, ref, onReview)),
            ],
          ],
        ),
      ),
    );
  }

  /// "From Primary ••2210", or the bank or sender that told it.
  String _from() {
    final sender = item.senderCode;
    final name =
        account?.nickname ?? (sender == null ? null : bankOfCode(bankCodeOfSender(sender))?.name) ?? item.payee;
    final last4 = account?.last4 ?? item.last4;
    return name == null ? 'Account not known' : 'From $name${last4 == null ? '' : ' ••$last4'}';
  }

  InboxItem get item => same.item;

  Future<void> _yes(BuildContext context, WidgetRef ref) async {
    final inbox = ref.read(captureInboxEngineProvider);
    final page = pageOf(context);
    try {
      await inbox.linkSame(item.id, same.saved.id);
    } on InboxException {
      if (page.mounted) showLoopdToast(page, 'This one was already dealt with', kind: LoopdToastKind.problem);
      return;
    }
    if (!page.mounted) return;
    showLoopdToast(
      page,
      'Same payment · nothing was added',
      action: 'Undo',
      onAction: () => undoInboxAction(page, () => inbox.undoLinkSame(item.id)),
    );
  }

  Future<void> _no(BuildContext context, WidgetRef ref, OpenReviewItem onReview) async {
    final inbox = ref.read(captureInboxEngineProvider);
    final page = pageOf(context);
    try {
      await inbox.keepSeparate(item.id);
    } on InboxException {
      if (page.mounted) showLoopdToast(page, 'This one was already dealt with', kind: LoopdToastKind.problem);
      return;
    }
    if (page.mounted) await onReview(page, item.id);
  }
}

/// An answer with what it does on its right.
class _Answer extends StatelessWidget {
  const _Answer({required this.label, required this.note, required this.onTap, this.filled = false});

  final String label;
  final String note;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = filled ? c.onAccent : c.textPrimary;
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        label: '$label, $note',
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.sm),
          decoration: BoxDecoration(
            color: filled ? c.money : null,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: filled ? c.money : c.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: LoopdType.label.copyWith(color: ink, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
              Text(
                note,
                style: LoopdType.caption.copyWith(color: filled ? ink : c.textSecondary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
