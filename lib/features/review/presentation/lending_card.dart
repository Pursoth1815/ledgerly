import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/repayment_matches.dart';
import '../../../core/ledger/banks.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import 'review_look.dart';
import 'review_parts.dart';

/// Opens the lending sheet for a detected payment: Add to Dues, or with
/// [personId] Record as repayment. With [received] and no [personId] it is
/// money back from someone still to be picked; with [borrowed] money the
/// owner borrowed, and with [payBack] money they paid back (round 48).
/// `app/` passes it in, because the sheet belongs to Dues (architecture
/// rule 3).
typedef OpenLending = Future<void> Function(
  BuildContext context,
  String itemId, {
  String? personId,
  bool received,
  bool borrowed,
  bool payBack,
});

/// The Review Inbox card for lending (mockup `LendReview.dc.html`, L4): one
/// card for all four kinds. Only the heading, the colours and the buttons
/// differ.
class LendingCard extends ConsumerWidget {
  /// Money back?: from someone who owes money.
  LendingCard.repayment({
    required RepaymentMatch this.match,
    required this.account,
    required this.onLend,
    required this.onReview,
    super.key,
  }) : item = match.item,
       _asksLending = false;

  /// Is this lending?: money in that no one who owes money matches, which may
  /// still be money paid back (L4c, owner, 6 Dec 2026). Orange, like every
  /// question.
  const LendingCard.question({required this.item, required this.account, required this.onLend, super.key})
    : match = null,
      onReview = null,
      _asksLending = true;

  /// Lent or expense?: money sent to a person, with one Review button. It is
  /// inside its bank's section, so it has only its own orange border.
  const LendingCard.ask({required this.item, required this.account, required this.onReview, super.key})
    : match = null,
      onLend = null,
      _asksLending = false;

  /// Lent · not spending: waits to be added to Lending.
  const LendingCard.lent({required this.item, required this.account, required this.onLend, super.key})
    : match = null,
      onReview = null,
      _asksLending = false;

  final InboxItem item;
  final LedgerAccount? account;
  final RepaymentMatch? match;
  final OpenLending? onLend;

  /// Opens its details, or the Lent or expense? question.
  final OpenReviewItem? onReview;
  final bool _asksLending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final (match, onLend, onReview) = (this.match, this.onLend, this.onReview);
    final isIn = match != null || _asksLending;
    final asks = _asksLending || (!isIn && !item.isLent);
    final (heading, tone) = _asksLending
        ? ('Is this lending?', c.review)
        : isIn
        ? ('Money back?', c.money)
        : item.isLent
        ? ('Lent · not spending', c.lending)
        : ('Lent or expense?', c.review);
    // The name as the SMS wrote it, as in the mockup: "DEEPA S", not "From
    // DEEPA S".
    final name = match?.person.name ?? (_asksLending ? item.payee : null) ?? itemTitle(item);
    final amount = formatRupees(item.amountPaise);
    final bin = LoopdRoundButton(
      icon: Icons.delete_outline_rounded,
      label: 'Delete $name from the inbox',
      size: LoopdSize.button,
      background: c.dangerTint,
      foreground: c.danger,
      onTap: () => deleteFromInbox(context, ref, item),
    );
    Widget outlined(String label, VoidCallback onTap) =>
        LoopdButton(label: label, style: LoopdButtonStyle.outlined, onTap: onTap);
    // The main button is the widest. With large text, a narrow screen or
    // three buttons it has its own row, so every label is whole.
    final (List<Widget> others, Widget main) = match != null
        ? (
            [outlined('Dismiss', () => dismissItem(context, ref, item))],
            LoopdButton(
              label: 'Record as repayment',
              accent: c.lending,
              onTap: () => onLend!(context, item.id, personId: match.person.id),
            ),
          )
        : _asksLending
        ? (
            [bin, outlined('Not lending', () => dismissItem(context, ref, item))],
            LoopdButton(
              label: 'Yes, money back',
              accent: c.lending,
              onTap: () => onLend!(context, item.id, received: true),
            ),
          )
        : item.isLent
        ? (
            [bin, outlined('Not lent', () => _notLent(context, ref))],
            LoopdButton(label: 'Add to Dues', accent: c.lending, onTap: () => onLend!(context, item.id)),
          )
        : ([bin], LoopdButton(label: 'Review', accent: c.review, onTap: () => onReview!(context, item.id)));
    const gap = SizedBox(width: LoopdSpace.sm);

    return Semantics(
      container: true,
      label: '$heading $name, $amount',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
              ),
              const SizedBox(width: LoopdSpace.sm),
              Expanded(
                child: Text(heading, style: LoopdType.label.copyWith(color: c.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(LoopdSpace.lg),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(LoopdRadius.section),
              border: Border.all(color: asks ? c.review : c.line, width: asks ? 1.5 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LoopdPressable(
                  onTap: onReview == null ? null : () => onReview(context, item.id),
                  pressedScale: 1,
                  child: Row(
                    children: [
                      _Avatar(name: name, isIn: isIn),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LoopdType.heading.copyWith(color: c.textPrimary, fontSize: 16),
                            ),
                            Text(
                              shortDayTime(item.occurredAt),
                              style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: LoopdSpace.sm),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            amount,
                            style: LoopdType.amount.copyWith(
                              color: isIn ? c.money : c.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _strip(c, isIn: isIn),
                if (_asksLending) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Money in from a person. If it pays back money you lent, pick who paid. '
                    'If you borrowed it, say so.',
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
                  ),
                ],
                if (match case RepaymentMatch(:final person, :final owedAfterPaise)) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    label:
                        '${person.name} owes you ${formatRupees(person.owedPaise)}'
                        '${owedAfterPaise == null ? '' : ', then ${formatRupees(owedAfterPaise)}'}',
                    excludeSemantics: true,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${person.name} owes you',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                          ),
                        ),
                        Text(formatRupees(person.owedPaise), style: LoopdType.small.copyWith(color: c.textSecondary)),
                        if (owedAfterPaise != null) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Icon(Icons.arrow_forward_rounded, size: 14, color: c.textSecondary),
                          ),
                          Text(formatRupees(owedAfterPaise), style: LoopdType.small.copyWith(color: c.textPrimary)),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (_asksLending ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.15 ||
                    MediaQuery.sizeOf(context).width < 360) ...[
                  main,
                  // Money in may also be money the owner borrowed (round
                  // 48, DU5): pink, as everything they owe is.
                  if (_asksLending) ...[
                    const SizedBox(height: LoopdSpace.sm),
                    LoopdButton(
                      label: 'I borrowed it',
                      accent: c.owe,
                      onTap: () => onLend!(context, item.id, borrowed: true),
                    ),
                  ],
                  const SizedBox(height: LoopdSpace.sm),
                  Row(
                    children: [
                      for (final (i, button) in others.indexed) ...[
                        if (i > 0) gap,
                        if (button is LoopdButton) Expanded(child: button) else button,
                      ],
                    ],
                  ),
                ] else
                  Row(
                    children: [
                      for (final button in others) ...[button, gap],
                      Expanded(child: main),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Which bank it went from or came into, as the message says when no saved
  /// account fits.
  Widget _strip(LoopdColors c, {required bool isIn}) {
    final way = isIn ? 'Into' : 'From';
    final account = this.account;
    if (account != null) {
      return LoopdSourceStrip(
        leading: LoopdMiniCard(color: bankColour(account.bankName, c), lastFour: account.last4),
        title: '$way ${account.nickname}',
        subtitle: account.bankAndDigits,
      );
    }
    final bank = bankOfCode(bankCodeOfSender(item.senderCode ?? ''));
    return LoopdSourceStrip(
      leading: LoopdMiniCard(color: bank == null ? c.cardBlank : Color(bank.colour)),
      title: bank == null ? 'Account not known' : '$way ${bank.name}',
      subtitle: item.last4 == null ? 'Account not known' : '••${item.last4}',
    );
  }

  Future<void> _notLent(BuildContext context, WidgetRef ref) async {
    final inbox = ref.read(captureInboxEngineProvider);
    try {
      await inbox.unmarkLent(item.id);
    } on InboxException {
      if (context.mounted) showLoopdToast(context, 'This one was already dealt with', kind: LoopdToastKind.problem);
      return;
    }
    if (!context.mounted) return;
    showLoopdToast(
      context,
      'Not lent · check it again',
      action: 'Undo',
      onAction: () => undoInboxAction(context, () => inbox.markLent(item.id)),
      kind: LoopdToastKind.problem,
    );
  }
}

/// The person's first letter, with a small arrow for money in or out.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.isIn});

  final String name;
  final bool isIn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 48,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.lending, shape: BoxShape.circle),
              child: Text(
                name.characters.first.toUpperCase(),
                style: LoopdType.title.copyWith(color: c.onAccent, fontSize: 19),
                textScaler: TextScaler.noScaling,
              ),
            ),
            Positioned(
              right: -5,
              bottom: -3,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isIn ? c.money : c.buttonFill,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.surface, width: 2),
                ),
                child: Icon(
                  isIn ? Icons.south_west_rounded : Icons.north_east_rounded,
                  size: 12,
                  color: isIn ? c.onAccent : c.onButton,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
