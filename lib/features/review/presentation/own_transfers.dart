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

/// The self transfers of the last days that were not asked about (owner, 31
/// Dec 2026), a line each, with Undo for one that was a payment after all.
class OwnTransferLines extends StatelessWidget {
  const OwnTransferLines({required this.transfers, required this.accounts, super.key});

  final List<OwnTransfer> transfers;
  final Map<String, LedgerAccount> accounts;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Self transfers', style: LoopdType.label.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: 2),
        Text(
          'Between your own accounts, so not spending',
          style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.xs),
        for (final transfer in transfers) _Line(key: ValueKey(transfer.id), transfer: transfer, accounts: accounts),
      ],
    );
  }
}

class _Line extends ConsumerWidget {
  const _Line({required this.transfer, required this.accounts, super.key});

  final OwnTransfer transfer;
  final Map<String, LedgerAccount> accounts;

  Future<void> _undo(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(captureInboxEngineProvider).undoOwnTransfer(transfer.id);
      if (context.mounted) showLoopdToast(context, 'It waits as a payment now');
    } on InboxException {
      if (context.mounted) showLoopdToast(context, 'Could not undo that', kind: LoopdToastKind.problem);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    String name(String? id) => accounts[id]?.nickname ?? 'Your account';
    final route = '${name(transfer.fromId)} → ${name(transfer.toId)}';
    final detail = '${formatRupees(transfer.amountPaise)} · ${shortDay(transfer.at)}';
    return Row(
      children: [
        Icon(Icons.swap_horiz_rounded, size: 20, color: c.textSecondary),
        const SizedBox(width: LoopdSpace.md),
        Expanded(
          child: Semantics(
            container: true,
            excludeSemantics: true,
            label: 'From ${name(transfer.fromId)} to ${name(transfer.toId)}, $detail',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  route,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LoopdType.small.copyWith(color: c.textPrimary),
                ),
                Text(
                  detail,
                  style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
        LoopdPressable(
          onTap: () => _undo(context, ref),
          label: 'Undo, it was a payment',
          child: Container(
            height: LoopdSize.minTouch,
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
            alignment: Alignment.center,
            child: Text('Undo', style: LoopdType.small.copyWith(color: c.textPrimary)),
          ),
        ),
      ],
    );
  }
}
