import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'pair_route.dart';
import 'review_look.dart';
import 'review_parts.dart';

enum _PairChoice { yes, payment, lent }

/// Opens [pair] for the owner to answer (S8, S9, S12 and S13), then does
/// what they chose, with one Undo.
Future<void> openPair(BuildContext context, InboxPair pair, Map<String, LedgerAccount> accounts) async {
  final inbox = ProviderScope.containerOf(context, listen: false).read(captureInboxEngineProvider);
  // The page, not the row or card that was tapped: adding an account from the
  // sheet can rebuild the list and take that row away, and the answer must
  // still count.
  final page = ModalRoute.of(context)?.subtreeContext ?? context;
  final answer = await showLoopdSheet<(_PairChoice, InboxPair)>(
    context: context,
    builder: (_) => _PairSheet(pair: pair, accounts: accounts),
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
/// Answers whether it is gone.
Future<bool> dismissPair(BuildContext context, WidgetRef ref, InboxPair pair, {String? accepted}) =>
    _dismiss(context, ref.read(captureInboxEngineProvider), pair, accepted: accepted);

Future<bool> _dismiss(BuildContext context, CaptureInboxEngine inbox, InboxPair pair, {String? accepted}) {
  var dismissed = const <String>[];
  return _act(
    context,
    () async => dismissed = await inbox.dismissPair(pair),
    done: accepted ?? '${pair.kind == PairKind.cardBill ? 'Card bill' : 'Self transfer'} · not spending',
    undo: () => inbox.restorePair(pair, dismissed),
  );
}

Future<bool> _act(
  BuildContext context,
  Future<void> Function() action, {
  required String done,
  required Future<void> Function() undo,
}) async {
  try {
    await action();
  } on InboxException {
    if (context.mounted) showLoopdToast(context, 'This one was already dealt with', kind: LoopdToastKind.problem);
    return false;
  }
  if (!context.mounted) return true;
  showLoopdToast(context, done, action: 'Undo', onAction: () => undoInboxAction(context, undo));
  return true;
}

/// The question, the route, what each message says, and the answers.
///
/// When no message says where the money went (S12 and S13), Yes works at
/// once: the bank or card it went to was never saved, so it is not asked
/// for (owner, 3 Dec 2026).
class _PairSheet extends ConsumerWidget {
  const _PairSheet({required this.pair, required this.accounts});

  final InboxPair pair;
  final Map<String, LedgerAccount> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // As it is now: a second SMS can pair it while the sheet is open.
    final pairs = ref.watch(inboxViewProvider).value?.pairs ?? const <InboxPair>[];
    final pair = pairs.where((p) => p.out.id == this.pair.out.id).firstOrNull ?? this.pair;
    final bill = pair.kind == PairKind.cardBill;
    final into = pair.into;
    void answer(_PairChoice choice) => Navigator.of(context).pop((choice, pair));
    final yes = LoopdButton(
      label: bill ? 'Yes, a card bill' : 'Yes, a self transfer',
      style: LoopdButtonStyle.solid,
      onTap: () => answer(_PairChoice.yes),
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
