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
/// takes back both. Says whether it was saved.
Future<bool> looksGood(BuildContext context, WidgetRef ref, InboxItem item, {String? categoryName}) async {
  final inbox = ref.read(captureInboxEngineProvider);
  final paid = ref.read(paidExpensesProvider);
  final page = pageOf(context);
  final String saved;
  try {
    saved = await inbox.confirm(item.id);
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This payment was already dealt with', kind: LoopdToastKind.problem);
    return false;
  } on LedgerException {
    if (context.mounted) {
      showLoopdToast(context, 'Could not save this one. Open it with Review.', kind: LoopdToastKind.problem);
    }
    return false;
  }
  final closed = await paid.closedBy([saved]);
  if (!page.mounted) return true;
  showLoopdToast(
    page,
    'Saved ${formatRupees(item.amountPaise)} · '
    '${closed.isEmpty ? categoryName ?? 'Misc' : ClosedPayment.lines(closed)}',
    action: 'Undo',
    onAction: () => undoInboxAction(page, () => inbox.undoConfirm(item.id)),
  );
  return true;
}

/// Add refund on a refund with one purchase it can be for (30e): saves it
/// as that [purchase]'s, with Undo. Says whether it was saved.
Future<bool> addRefund(
  BuildContext context,
  WidgetRef ref,
  InboxItem item,
  SpendingEntry purchase, {
  required String name,
}) async {
  final inbox = ref.read(captureInboxEngineProvider);
  final page = pageOf(context);
  try {
    await inbox.confirmRefund(item.id, purchaseId: purchase.id);
  } on Exception {
    if (context.mounted) {
      showLoopdToast(context, 'Could not add this one. Tap it to pick the purchase.', kind: LoopdToastKind.problem);
    }
    return false;
  }
  if (!page.mounted) return true;
  showLoopdToast(
    page,
    'Refund of ${formatRupees(item.amountPaise)} · $name',
    action: 'Undo',
    onAction: () => undoInboxAction(page, () => inbox.undoConfirm(item.id)),
  );
  return true;
}

/// Dismiss on a not-spending item, with Undo. Says whether it is gone. A card
/// bill accepted by voice says so with [accepted]: it is still not spending.
Future<bool> dismissItem(BuildContext context, WidgetRef ref, InboxItem item, {String? accepted}) async {
  final inbox = ref.read(captureInboxEngineProvider);
  try {
    await inbox.dismiss(item.id);
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This one was already dealt with', kind: LoopdToastKind.problem);
    return false;
  }
  if (!context.mounted) return true;
  showLoopdToast(
    context,
    accepted ?? 'Dismissed · not spending',
    action: 'Undo',
    onAction: () => undoInboxAction(context, () => inbox.restore(item.id)),
    kind: accepted == null ? LoopdToastKind.deleted : LoopdToastKind.done,
  );
  return true;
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

/// Deletes an item from the inbox without opening it (owner, 29 Nov 2026),
/// with Undo. Says whether it is gone.
Future<bool> deleteFromInbox(BuildContext context, WidgetRef ref, InboxItem item) async {
  final inbox = ref.read(captureInboxEngineProvider);
  try {
    await inbox.deleteItem(item.id);
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This one was already dealt with', kind: LoopdToastKind.problem);
    return false;
  }
  if (!context.mounted) return true;
  showLoopdToast(
    context,
    'Deleted from inbox',
    action: 'Undo',
    onAction: () => undoInboxAction(context, () => inbox.restore(item.id)),
    kind: LoopdToastKind.deleted,
  );
  return true;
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
    if (item.isCardRefund) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c.moneyTint, shape: BoxShape.circle),
        child: Icon(Icons.undo_rounded, size: size * 0.52, color: c.money),
      );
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

/// The top of a full card, in the Review Inbox and the paste sheet: the
/// avatar, the name, where it came from and when, and the amount. On Today it
/// is [brief]: the amount is on the name's line.
class InboxItemHead extends StatelessWidget {
  const InboxItemHead({required this.item, this.category, this.brief = false, super.key});

  final InboxItem item;
  final LedgerCategory? category;
  final bool brief;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colour = item.isCardRefund ? c.money : c.textPrimary;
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
                    '${brief ? foundInBrief(item) : foundIn(item)} · ${shortDayTime(item.occurredAt)}',
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            if (brief) ...[
              const SizedBox(width: LoopdSpace.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatRupees(item.amountPaise),
                    style: LoopdType.amountLarge.copyWith(color: colour, fontSize: 24),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (!brief) ...[
          const SizedBox(height: LoopdSpace.lg),
          Text(formatRupees(item.amountPaise), style: LoopdType.amountLarge.copyWith(color: colour)),
        ],
      ],
    );
  }
}

/// The account or card of a full card, and how it was paid. With [category]
/// its name is at the right end, in place of the method's badge; one that
/// will be saved as "Not my spending" says Family there (30c).
class InboxSourceStrip extends StatelessWidget {
  const InboxSourceStrip({required this.item, this.account, this.category, super.key});

  final InboxItem item;
  final LedgerAccount? account;
  final String? category;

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
            if (item.channel == 'upi_qr')
              'paid by UPI QR'
            else if (category != null && item.method?.shownAs == PaymentMethod.upi)
              'UPI',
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
      trailing: item.isCardRefund
          ? null
          : item.kind == InboxKind.spend && (account?.forFamily ?? false)
          ? LoopdBadge(label: 'Family', color: chipColour, tint: chipTint)
          : category != null
          ? ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(
                category!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w700),
              ),
            )
          : chip == null
          ? null
          : LoopdBadge(label: chip, color: chipColour, tint: chipTint),
    );
  }
}

/// A payment's card (29f and 29j): what it is, and the account with its
/// category. Unclear ones have an orange border, and so has a refund with no
/// [refundFor]. The slides, and the tap that
/// opens it, are its owner's.
class InboxItemCard extends StatelessWidget {
  const InboxItemCard({required this.item, this.account, this.category, this.refundFor, this.brief = false, super.key});

  final InboxItem item;
  final LedgerAccount? account;
  final LedgerCategory? category;

  /// For a refund: the one purchase it can be for, and its category (30e).
  final (SpendingEntry, LedgerCategory)? refundFor;

  /// Today's lower one.
  final bool brief;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final look = item.state == InboxState.needsLook || (item.isCardRefund && refundFor == null);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(LoopdRadius.section),
        border: Border.all(color: look ? c.review : c.line, width: look ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InboxItemHead(item: item, category: category, brief: brief),
          SizedBox(height: brief ? 14 : LoopdSpace.lg),
          InboxSourceStrip(
            item: item,
            account: account,
            category: item.state == InboxState.ready ? category?.name ?? 'Misc' : null,
          ),
          if (refundFor case (final purchase, final category)? when !brief) ...[
            const SizedBox(height: LoopdSpace.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.moneyTint,
                borderRadius: BorderRadius.circular(LoopdRadius.inner),
                border: Border.all(color: c.money.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  ShopTile(name: purchaseName(purchase, category), colour: category.colour, size: 38),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Refund for',
                          style: LoopdType.caption.copyWith(color: c.money, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${purchaseName(purchase, category)} · ${formatRupees(purchase.amountPaise)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                        ),
                        Text(
                          '${shortDay(purchase.occurredAt.toLocal())} · same card, same amount',
                          style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
