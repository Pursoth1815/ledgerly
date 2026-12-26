import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/paid_expenses.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_chip.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'review_look.dart';

/// Opens a detected payment's Transaction details (screen 2b), the shared
/// expense form in review mode. `app/` passes it in, because the form
/// belongs to Expenses (architecture rule 3).
typedef OpenReviewItem = Future<void> Function(BuildContext context, String itemId);

/// The page [context] is on, for a toast after a wait: the card that was
/// tapped may be gone by then.
BuildContext pageOf(BuildContext context) => ModalRoute.of(context)?.subtreeContext ?? context;

/// Looks Good on a ready item: saves it as detected, with Undo. When it paid
/// an Agenda payment, the toast says which one closed (mockup 26), and Undo
/// takes back both.
Future<void> looksGood(BuildContext context, WidgetRef ref, InboxItem item, {String? categoryName}) async {
  final inbox = ref.read(captureInboxEngineProvider);
  final paid = ref.read(paidExpensesProvider);
  final page = pageOf(context);
  final String saved;
  try {
    saved = await inbox.confirm(item.id);
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This payment was already dealt with', kind: LoopdToastKind.problem);
    return;
  } on LedgerException {
    if (context.mounted) {
      showLoopdToast(context, 'Could not save this one. Open it with Review.', kind: LoopdToastKind.problem);
    }
    return;
  }
  final closed = await paid.closedBy([saved]);
  if (!page.mounted) return;
  showLoopdToast(
    page,
    'Saved ${formatRupees(item.amountPaise)} · '
    '${closed.isEmpty ? categoryName ?? 'Misc' : ClosedPayment.lines(closed)}',
    action: 'Undo',
    onAction: () => undoInboxAction(page, () => inbox.undoConfirm(item.id)),
  );
}

/// Dismiss on a not-spending item, with Undo.
Future<void> dismissItem(BuildContext context, WidgetRef ref, InboxItem item) async {
  final inbox = ref.read(captureInboxEngineProvider);
  try {
    await inbox.dismiss(item.id);
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This one was already dealt with', kind: LoopdToastKind.problem);
    return;
  }
  if (!context.mounted) return;
  showLoopdToast(
    context,
    'Dismissed · not spending',
    action: 'Undo',
    onAction: () => undoInboxAction(context, () => inbox.restore(item.id)),
    kind: LoopdToastKind.deleted,
  );
}

/// Looks Good all: saves every ready item of one bank in one tap, with one
/// Undo (owner, 29 Nov 2026). Unclear and not-spending ones are left.
///
/// With a [category], every one is saved in it and the shop remembers it
/// (By shop, owner, 29 Nov 2026).
Future<void> looksGoodAll(
  BuildContext context,
  WidgetRef ref,
  List<InboxItem> items, {
  LedgerCategory? category,
}) async {
  final inbox = ref.read(captureInboxEngineProvider);
  final paid = ref.read(paidExpensesProvider);
  final page = pageOf(context);
  final ready = [
    for (final item in items)
      if (item.state == InboxState.ready) item,
  ];
  final List<String> saved;
  try {
    saved = await inbox.confirmAll([for (final item in ready) item.id], categoryId: category?.id);
  } on Exception {
    if (context.mounted) {
      showLoopdToast(context, 'Could not save them. Try them one by one.', kind: LoopdToastKind.problem);
    }
    return;
  }
  // One that may be the same payment as another stays, to be asked about.
  final done = ready.where((item) => saved.contains(item.id));
  final closed = await paid.closedBy([for (final item in done) item.transactionId]);
  if (!page.mounted) return;
  final total = done.fold(0, (sum, item) => sum + item.amountPaise);
  showLoopdToast(
    page,
    [
      'Saved ${saved.length}',
      ?category?.name,
      formatRupees(total),
      if (closed.isNotEmpty) ClosedPayment.lines(closed),
    ].join(' · '),
    action: 'Undo',
    onAction: () => undoInboxAction(page, () => inbox.undoConfirmAll(saved)),
  );
}

/// Deletes an unclear item from the inbox without opening it (owner, 29 Nov
/// 2026), with Undo.
Future<void> deleteFromInbox(BuildContext context, WidgetRef ref, InboxItem item) async {
  final inbox = ref.read(captureInboxEngineProvider);
  try {
    await inbox.deleteItem(item.id);
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This one was already dealt with', kind: LoopdToastKind.problem);
    return;
  }
  if (!context.mounted) return;
  showLoopdToast(
    context,
    'Deleted from inbox',
    action: 'Undo',
    onAction: () => undoInboxAction(context, () => inbox.restore(item.id)),
    kind: LoopdToastKind.deleted,
  );
}

/// Runs an Undo from a toast, and says so if it cannot be done.
Future<void> undoInboxAction(BuildContext context, Future<void> Function() undo) async {
  try {
    await undo();
  } on Exception {
    if (context.mounted) showLoopdToast(context, 'Could not undo that', kind: LoopdToastKind.problem);
  }
}

/// The round avatar: the category's colour when it is known, amber for a
/// person, ₹ for money that is not spending.
class InboxAvatar extends StatelessWidget {
  const InboxAvatar({required this.item, this.category, this.size = 38, super.key});

  final InboxItem item;
  final LedgerCategory? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (category != null && item.state == InboxState.ready) {
      return CategoryTile(colour: category!.colour, icon: category!.icon, size: size);
    }
    final title = itemTitle(item);
    final (background, foreground, letter) = switch (item) {
      _ when item.state == InboxState.notSpending => (c.surfaceRaised, c.textSecondary, '₹'),
      _ when item.toPerson => (c.lending, c.onAccent, title.replaceFirst('From ', '').characters.first.toUpperCase()),
      _ => (c.surfaceRaised, c.textSecondary, title.characters.first.toUpperCase()),
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Text(
        letter,
        style: LoopdType.small.copyWith(color: foreground, fontSize: size * 0.37),
      ),
    );
  }
}

/// The top of a full card, on Today and in the paste sheet: the avatar, the
/// name, where it came from and when, and the amount.
class InboxItemHead extends StatelessWidget {
  const InboxItemHead({required this.item, this.category, super.key});

  final InboxItem item;
  final LedgerCategory? category;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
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
                    '${foundIn(item)} · ${shortDayTime(item.occurredAt)}',
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: LoopdSpace.lg),
        Text(formatRupees(item.amountPaise), style: LoopdType.amountLarge.copyWith(color: c.textPrimary)),
      ],
    );
  }
}

/// The account or card of a full card, and how it was paid.
class InboxSourceStrip extends StatelessWidget {
  const InboxSourceStrip({required this.item, this.account, super.key});

  final InboxItem item;
  final LedgerAccount? account;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final account = this.account;
    final (chip, chipColour, chipTint) = switch (item.method?.shownAs) {
      PaymentMethod.creditCard => ('CC', c.creditCard, c.creditCardTint),
      PaymentMethod.upi => ('UPI', c.money, c.moneyTint),
      _ => (null, c.textMuted, c.surfaceRaised),
    };
    // A card or account not saved yet: its bank, in the bank's colour, when
    // the message names it (owner, 13 Dec 2026: not a grey card).
    final bank = account != null || item.senderCode == null ? null : groupByBank([item]).single;
    final title = account == null
        ? (bank?.name ?? 'Account not known')
        // A blank nickname falls back to the bank's name; say it once.
        : [account.nickname, if (account.bankName case final bank? when bank != account.nickname) bank].join(' · ');
    final line = item.state != InboxState.ready
        ? itemLine(item, account: account)
        : [
            if (item.method == PaymentMethod.creditCard)
              'Credit card ••${account?.last4 ?? item.last4 ?? ''}'
            else
              ['Bank account', if (account?.last4 ?? item.last4 case final last4?) '••$last4'].join(' '),
            if (item.channel == 'upi_qr') 'paid by UPI QR',
          ].join(' · ');
    return LoopdSourceStrip(
      leading: account == null
          ? LoopdMiniCard(
              color: switch (bank?.colour) {
                final argb? => Color(argb),
                null => c.cardBlank,
              },
            )
          : LoopdMiniCard(color: bankColour(account.bankName, c), lastFour: account.last4),
      title: title,
      subtitle: line,
      trailing: chip == null ? null : LoopdBadge(label: chip, color: chipColour, tint: chipTint),
    );
  }
}

/// One compact row in the Review Inbox by bank (mockup S5): the avatar, the
/// name and amount, the line under it, and one action: a green tick for a
/// ready one, an orange Review for one that needs a look, Dismiss for one
/// that is not spending. Tapping the row opens its details.
class InboxRow extends ConsumerWidget {
  const InboxRow({required this.item, required this.onReview, this.account, this.category, super.key});

  final InboxItem item;
  final LedgerAccount? account;
  final LedgerCategory? category;
  final OpenReviewItem onReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final title = itemTitle(item);
    final amount = formatRupees(item.amountPaise);
    final line = itemLine(item, account: account, categoryName: category?.name);
    final look = item.state == InboxState.needsLook;
    final Widget action = switch (item.state) {
      InboxState.ready => Semantics(
        button: true,
        label: 'Looks Good, $title',
        excludeSemantics: true,
        child: LoopdPressable(
          onTap: () => looksGood(context, ref, item, categoryName: category?.name),
          child: Container(
            width: LoopdSize.minTouch,
            height: LoopdSize.minTouch,
            decoration: BoxDecoration(color: c.moneyTint, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 22, color: c.money),
          ),
        ),
      ),
      // A small red bin deletes it without opening it (owner, 29 Nov 2026),
      // then the orange Review.
      InboxState.needsLook => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InboxDeleteButton(label: title, onTap: () => deleteFromInbox(context, ref, item)),
          const SizedBox(width: LoopdSpace.xs),
          LoopdPressable(
            onTap: () => onReview(context, item.id),
            label: 'Review $title',
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.review, borderRadius: BorderRadius.circular(18)),
              child: Text(
                'Review',
                style: LoopdType.small.copyWith(color: c.onAccent, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      InboxState.notSpending => LoopdPressable(
        onTap: () => dismissItem(context, ref, item),
        label: 'Dismiss $title',
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.line, width: 1.5),
          ),
          child: Text('Dismiss', style: LoopdType.small.copyWith(color: c.textPrimary)),
        ),
      ),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, LoopdSpace.sm, LoopdSpace.md, LoopdSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: LoopdPressable(
              onTap: () => onReview(context, item.id),
              pressedScale: 1,
              label: '$title, $amount${look ? ', needs your review' : ''}. Open details',
              child: Row(
                children: [
                  InboxAvatar(item: item, category: category),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LoopdType.label.copyWith(color: c.textPrimary),
                              ),
                            ),
                            const SizedBox(width: LoopdSpace.sm),
                            Text(amount, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 14)),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          line,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.caption.copyWith(
                            color: look ? c.review : c.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          action,
        ],
      ),
    );
  }
}

/// The small red bin: deletes an unclear one without opening it (owner,
/// 29 Nov 2026).
class InboxDeleteButton extends StatelessWidget {
  const InboxDeleteButton({required this.label, required this.onTap, super.key});

  /// What it deletes, for screen readers.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      label: 'Delete $label from the inbox',
      child: SizedBox(
        width: LoopdSize.minTouch,
        height: LoopdSize.minTouch,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.dangerTint, shape: BoxShape.circle),
            child: Icon(Icons.delete_outline_rounded, size: 18, color: c.danger),
          ),
        ),
      ),
    );
  }
}
