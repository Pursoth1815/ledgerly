import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'review_look.dart';
import 'review_parts.dart';

/// "Lent", last in the Review Inbox (mockup `ReviewPairs.dc.html`, S14;
/// owner, 30 Nov 2026): what the owner said they lent. It is never spending,
/// and stays here until Lending (Phase 4) takes it over.
class LentSection extends StatelessWidget {
  const LentSection({required this.items, required this.accounts, super.key});

  final List<InboxItem> items;
  final Map<String, LedgerAccount> accounts;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      label: 'Lent',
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text('Lent', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                        ),
                      ),
                      Text('${items.length}', style: LoopdType.bodyStrong.copyWith(color: c.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Not spending. Kept here until Lending is ready.',
                    style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            for (final item in items) ...[
              Divider(height: 1, thickness: 1, color: c.line),
              _LentRow(key: ValueKey(item.id), item: item, account: accounts[item.accountId]),
            ],
          ],
        ),
      ),
    );
  }
}

/// One lent payment: the red bin, or Not lent, which asks about it again.
class _LentRow extends ConsumerWidget {
  const _LentRow({required this.item, required this.account, super.key});

  final InboxItem item;
  final LedgerAccount? account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final title = itemTitle(item);
    final amount = formatRupees(item.amountPaise);
    return Padding(
      padding: const EdgeInsets.all(LoopdSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.label.copyWith(color: c.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [shortDayTime(item.occurredAt), ?account?.nickname].join(' · '),
                      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
              Text(amount, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 18)),
            ],
          ),
          const SizedBox(height: LoopdSpace.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              InboxDeleteButton(label: title, onTap: () => deleteFromInbox(context, ref, item)),
              LoopdPressable(
                onTap: () => _notLent(context, ref),
                label: 'Not lent, $title, $amount',
                child: Container(
                  height: LoopdSize.minTouch,
                  padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(LoopdSize.minTouch / 2),
                    border: Border.all(color: c.line, width: 1.5),
                  ),
                  child: Text('Not lent', style: LoopdType.small.copyWith(color: c.textPrimary)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _notLent(BuildContext context, WidgetRef ref) async {
    final inbox = ref.read(captureInboxEngineProvider);
    try {
      await inbox.unmarkLent(item.id);
    } on InboxException {
      if (context.mounted) showLoopdToast(context, 'This one was already dealt with');
      return;
    }
    if (!context.mounted) return;
    showLoopdToast(
      context,
      'Not lent · check it again',
      action: 'Undo',
      onAction: () => undoInboxAction(context, () => inbox.markLent(item.id)),
    );
  }
}
