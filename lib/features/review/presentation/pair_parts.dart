import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'pair_route.dart';
import 'review_look.dart';
import 'review_parts.dart';

/// "Self transfer", above the banks in the Review Inbox (mockup
/// `ReviewPairs.dc.html`, S7; owner, 30 Nov 2026): from one bank to the
/// other, with the inbox's usual actions. Never part of Looks Good all or By
/// shop.
class SelfTransferSection extends StatelessWidget {
  const SelfTransferSection({required this.pairs, required this.accounts, this.onAddAccount, super.key});

  final List<InboxPair> pairs;
  final Map<String, LedgerAccount> accounts;
  final AddAccountAction? onAddAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = pairsTitle(pairs);
    return Semantics(
      container: true,
      label: title,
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
                  Icon(Icons.swap_horiz_rounded, size: 22, color: c.textSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                    ),
                  ),
                  Text('${pairs.length}', style: LoopdType.bodyStrong.copyWith(color: c.textMuted)),
                ],
              ),
            ),
            for (final pair in pairs) ...[
              Divider(height: 1, thickness: 1, color: c.line),
              _PairEntry(key: ValueKey(pair.out.id), pair: pair, accounts: accounts, onAddAccount: onAddAccount),
            ],
          ],
        ),
      ),
    );
  }
}

/// One self transfer or card bill. A sure one has Dismiss. One with a single
/// message, found by the owner's name or because the bank says card bill, has the red bin and the orange Review, like any unclear row.
/// One where only the amount matches has Review alone, because deleting it
/// would take two messages, and one may be a real payment.
class _PairEntry extends ConsumerWidget {
  const _PairEntry({required this.pair, required this.accounts, required this.onAddAccount, super.key});

  final InboxPair pair;
  final Map<String, LedgerAccount> accounts;
  final AddAccountAction? onAddAccount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final title = pairTitle(pair);
    final amount = formatRupees(pair.out.amountPaise);
    void open() => openPair(context, pair, accounts, onAddAccount: onAddAccount);
    Widget pill(String label, VoidCallback onTap, {required bool review}) => LoopdPressable(
      onTap: onTap,
      label: '$label $title, $amount',
      child: Container(
        height: LoopdSize.minTouch,
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: review ? c.review : null,
          borderRadius: BorderRadius.circular(LoopdSize.minTouch / 2),
          border: review ? null : Border.all(color: c.line, width: 1.5),
        ),
        child: Text(
          label,
          style: LoopdType.small.copyWith(
            color: review ? c.onAccent : c.textPrimary,
            fontWeight: review ? FontWeight.w800 : null,
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(LoopdSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoopdPressable(
            onTap: open,
            pressedScale: 1,
            label: '$title, $amount, ${shortDayTime(pair.newest)}. Open',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: LoopdType.label.copyWith(color: c.textPrimary)),
                          const SizedBox(height: 2),
                          Text(
                            shortDayTime(pair.newest),
                            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.sm),
                    Text(amount, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 18)),
                  ],
                ),
                const SizedBox(height: LoopdSpace.md),
                PairRoute(pair: pair, accounts: accounts),
              ],
            ),
          ),
          const SizedBox(height: LoopdSpace.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  pairWhy(pair),
                  style: LoopdType.caption.copyWith(
                    color: pair.isSure ? c.textMuted : c.review,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
              if (pair.isSure)
                pill('Dismiss', () => dismissPair(context, ref, pair), review: false)
              else ...[
                if (pair.into == null)
                  InboxDeleteButton(label: title, onTap: () => deleteFromInbox(context, ref, pair.out)),
                pill('Review', open, review: true),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

enum _PairChoice { yes, payment, lent }

/// Opens [pair] for the owner to answer (S8, S9, S12 and S13), then does
/// what they chose, with one Undo.
Future<void> openPair(
  BuildContext context,
  InboxPair pair,
  Map<String, LedgerAccount> accounts, {
  AddAccountAction? onAddAccount,
}) async {
  final inbox = ProviderScope.containerOf(context, listen: false).read(captureInboxEngineProvider);
  // The page, not the row or card that was tapped: adding an account from the
  // sheet can rebuild the list and take that row away, and the answer must
  // still count.
  final page = ModalRoute.of(context)?.subtreeContext ?? context;
  final answer = await showLoopdSheet<(_PairChoice, InboxPair)>(
    context: context,
    builder: (_) => _PairSheet(pair: pair, accounts: accounts, onAddAccount: onAddAccount),
  );
  if (answer == null || !page.mounted) return;
  // As the sheet last showed it, because adding an account can pair it.
  final (choice, shown) = answer;
  switch (choice) {
    case _PairChoice.yes:
      await _dismiss(page, inbox, shown);
    case _PairChoice.payment:
      await _act(
        page,
        () => inbox.keepAsPayment(shown),
        done: 'Kept as a payment',
        undo: () => inbox.undoKeepAsPayment(shown),
      );
    case _PairChoice.lent:
      await _act(
        page,
        () => inbox.markLent(shown.out.id),
        done: 'Lent · not spending',
        undo: () => inbox.unmarkLent(shown.out.id),
      );
  }
}

/// Says it is not spending: whatever still waits of it goes, with one Undo.
Future<void> dismissPair(BuildContext context, WidgetRef ref, InboxPair pair) =>
    _dismiss(context, ref.read(captureInboxEngineProvider), pair);

Future<void> _dismiss(BuildContext context, CaptureInboxEngine inbox, InboxPair pair) {
  var dismissed = const <String>[];
  return _act(
    context,
    () async => dismissed = await inbox.dismissPair(pair),
    done: '${pair.kind == PairKind.cardBill ? 'Card bill' : 'Self transfer'} · not spending',
    undo: () => inbox.restorePair(pair, dismissed),
  );
}

Future<void> _act(
  BuildContext context,
  Future<void> Function() action, {
  required String done,
  required Future<void> Function() undo,
}) async {
  try {
    await action();
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This one was already dealt with');
    return;
  }
  if (!context.mounted) return;
  showLoopdToast(context, done, action: 'Undo', onAction: () => undoInboxAction(context, undo));
}

/// The question, the route, what each message says, and the answers.
///
/// When no message says where the money went, it asks (S12 and S13; owner,
/// 30 Nov 2026), and Yes works only after the owner picks. The pick only
/// answers for this one message: it is not saved anywhere.
class _PairSheet extends ConsumerStatefulWidget {
  const _PairSheet({required this.pair, required this.accounts, required this.onAddAccount});

  final InboxPair pair;
  final Map<String, LedgerAccount> accounts;
  final AddAccountAction? onAddAccount;

  @override
  ConsumerState<_PairSheet> createState() => _PairSheetState();
}

class _PairSheetState extends ConsumerState<_PairSheet> {
  String? _pickedId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // As it is now: adding an account from here can match it, or pair it.
    final pairs = ref.watch(inboxViewProvider).value?.pairs ?? const <InboxPair>[];
    final pair = pairs.where((p) => p.out.id == widget.pair.out.id).firstOrNull ?? widget.pair;
    final bill = pair.kind == PairKind.cardBill;
    final banks = ref.watch(accountsOfKindProvider(AccountKind.bank)).value;
    final cards = ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value;
    final accounts = {
      ...widget.accounts,
      for (final a in [...?banks, ...?cards]) a.id: a,
    };
    // Null until they have loaded, so Add never shows for a moment. Never the
    // account the money left.
    final choices = (bill ? cards : banks)?.where((a) => a.id != pair.out.accountId).toList();
    final picked = choices?.where((a) => a.id == _pickedId).firstOrNull;
    final into = pair.into;
    void answer(_PairChoice choice) => Navigator.of(context).pop((choice, pair));
    final yes = LoopdButton(
      label: bill ? 'Yes, a card bill' : 'Yes, a self transfer',
      style: LoopdButtonStyle.solid,
      onTap: pair.asksWhere && picked == null ? null : () => answer(_PairChoice.yes),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Scrolls when it is long, so the answers always show.
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(pairTitle(pair), style: LoopdType.title.copyWith(color: c.textPrimary)),
                ),
                const SizedBox(height: LoopdSpace.sm),
                Text(formatRupees(pair.out.amountPaise), style: LoopdType.amountLarge.copyWith(color: c.textPrimary)),
                const SizedBox(height: LoopdSpace.lg),
                if (pair.asksWhere)
                  PairRoute.asking(pair: pair, accounts: accounts, picked: picked)
                else
                  PairRoute(pair: pair, accounts: accounts),
                const SizedBox(height: LoopdSpace.md),
                _Said(label: pair.out.payee == null ? 'Sent' : 'Sent to ${pair.out.payee}', item: pair.out),
                if (into != null)
                  _Said(label: into.payee == null ? 'Received' : 'Received from ${into.payee}', item: into),
                const SizedBox(height: LoopdSpace.md),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
                  decoration: BoxDecoration(
                    color: pair.isSure ? c.surfaceRaised : c.reviewTint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    pairNote(pair),
                    style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.5),
                  ),
                ),
                if (pair.asksWhere && choices != null) ...[
                  const SizedBox(height: LoopdSpace.lg),
                  _WhereTo(
                    isBill: bill,
                    choices: choices,
                    pickedId: picked?.id,
                    onPick: (id) => setState(() => _pickedId = id),
                    onAddAccount: widget.onAddAccount,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.lg),
        yes,
        const SizedBox(height: 10),
        // Lending is only for money sent to a person.
        if (pair.asksWhere && !bill)
          Row(
            children: [
              Expanded(
                child: LoopdButton(
                  label: 'No, a payment',
                  style: LoopdButtonStyle.outlined,
                  onTap: () => answer(_PairChoice.payment),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LoopdButton(
                  label: 'No, I lent it',
                  style: LoopdButtonStyle.outlined,
                  onTap: () => answer(_PairChoice.lent),
                ),
              ),
            ],
          )
        else
          LoopdButton(
            label: 'No, it’s a payment',
            style: LoopdButtonStyle.outlined,
            onTap: () => answer(_PairChoice.payment),
          ),
      ],
    );
  }
}

/// The owner's saved banks or cards, to pick where the money went. Nothing
/// is picked for them. With none to pick, one button adds one.
class _WhereTo extends StatelessWidget {
  const _WhereTo({
    required this.isBill,
    required this.choices,
    required this.pickedId,
    required this.onPick,
    required this.onAddAccount,
  });

  final bool isBill;
  final List<LedgerAccount> choices;
  final String? pickedId;
  final ValueChanged<String> onPick;
  final AddAccountAction? onAddAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final add = onAddAccount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isBill ? 'Which card did you pay?' : 'Which of your banks got it?',
          style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 10),
        if (choices.isEmpty && add != null)
          LoopdDashedButton(
            label: isBill ? 'Add card' : 'Add bank',
            color: c.textPrimary,
            onTap: () => add(context, isBill ? AccountKind.creditCard : AccountKind.bank),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              // One under the other when the text is large, so names fit.
              final single = MediaQuery.textScalerOf(context).scale(1) > 1.25;
              final width = single ? box.maxWidth : (box.maxWidth - LoopdSpace.sm) / 2;
              return Wrap(
                spacing: LoopdSpace.sm,
                runSpacing: LoopdSpace.sm,
                children: [
                  for (final account in choices)
                    SizedBox(
                      width: width,
                      child: _Choice(account: account, picked: account.id == pickedId, onTap: () => onPick(account.id)),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.account, required this.picked, required this.onTap});

  final LedgerAccount account;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // A blank nickname falls back to the bank's name; say it once.
    final bank = account.bankName == account.nickname ? null : account.bankName;
    final last4 = account.last4 == null ? null : '••${account.last4}';
    final small = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: picked,
      child: LoopdPressable(
        onTap: onTap,
        label: [account.nickname, ?bank, ?last4].join(', '),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: LoopdSpace.sm),
          decoration: BoxDecoration(
            color: c.surfaceRaised,
            borderRadius: BorderRadius.circular(LoopdRadius.inner),
            border: Border.all(color: picked ? c.textPrimary : c.line, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 18,
                decoration: BoxDecoration(
                  color: bankColour(account.bankName, c),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      account.nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.label.copyWith(color: c.textPrimary),
                    ),
                    // A long bank name is cut short, never the digits that
                    // tell two accounts apart.
                    if (bank != null || last4 != null)
                      Row(
                        children: [
                          if (bank != null)
                            Flexible(
                              child: Text(bank, maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
                            ),
                          if (bank != null && last4 != null) const SizedBox(width: LoopdSpace.xs),
                          if (last4 != null) Text(last4, style: small),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What one message said, and when.
class _Said extends StatelessWidget {
  const _Said({required this.label, required this.item});

  final String label;
  final InboxItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // One above the other, so a long name never pushes the date away.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LoopdSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: LoopdType.small.copyWith(color: c.textPrimary)),
          Text(
            [shortDayTime(item.occurredAt), if (item.isDismissed) 'dismissed'].join(' · '),
            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
