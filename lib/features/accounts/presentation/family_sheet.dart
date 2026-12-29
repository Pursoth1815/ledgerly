import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'account_look.dart';

/// After Used for family was switched on for [accountId]: asks once whether
/// its saved payments become "Not my spending" too (30g; owner, 29 Dec
/// 2026). Says whether it changed them, with its own toast and Undo; false
/// when it is not used for family, has none, or only new ones were wanted.
Future<bool> askSavedPayments(BuildContext context, String accountId) async {
  final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
  final account = await ledger.getAccount(accountId);
  if (account == null || !account.forFamily) return false;
  final (:count, :paise) = await ledger.stillMine(accountId);
  if (count == 0 || !context.mounted) return false;
  final all = await showLoopdSheet<bool>(
    context: context,
    builder: (_) => SavedPaymentsSheet(account: account, count: count, paise: paise),
  );
  if (all != true) return false;
  final changed = await ledger.markAllNotMine(accountId);
  if (changed == null) return false;
  if (!context.mounted) return true;
  showLoopdToast(
    context,
    'Changed ${_payments(count)}',
    action: 'Undo',
    onAction: () async {
      var problem = false;
      try {
        await ledger.undo(changed.id, expectedRevision: changed.revision);
      } on Exception {
        problem = true;
      }
      if (!context.mounted) return;
      showLoopdToast(
        context,
        problem ? 'One has changed since, so it cannot be undone' : 'Change undone',
        kind: problem ? LoopdToastKind.problem : LoopdToastKind.done,
      );
    },
  );
  return true;
}

String _payments(int count) => count == 1 ? '1 payment' : '$count payments';

/// "Change saved payments too?" (30g). Closes with true for all of them.
class SavedPaymentsSheet extends StatelessWidget {
  const SavedPaymentsSheet({required this.account, required this.count, required this.paise, super.key});

  final LedgerAccount account;
  final int count;
  final int paise;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isCard = account.kind == AccountKind.creditCard;
    final accent = isCard ? c.creditCard : c.money;
    final small = LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text('Change saved payments too?', style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.xs),
        Text('New payments on ${account.nickname} are now “Not my spending”.', style: small),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
          decoration: BoxDecoration(
            color: isCard ? c.creditCardTint : c.moneyTint,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              LoopdMiniCard(color: bankColour(account.bankName, c)),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count == 1 ? '1 saved payment' : '$count saved payments',
                      style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                    ),
                    Text(
                      '${account.nickname} · ${account.bankAndDigits}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
              Text(formatRupees(paise), style: LoopdType.amount.copyWith(color: c.textPrimary)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'They leave your totals, trends and shops.'
          '${isCard ? ' ${account.nickname}’s bills stay the same.' : ''}',
          style: small,
        ),
        const SizedBox(height: 18),
        Semantics(
          container: true,
          child: LoopdButton(
            label: count == 1 ? 'Change it' : 'Change all $count',
            onTap: () => Navigator.of(context).pop(true),
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          container: true,
          child: LoopdButton(
            label: 'Only new payments',
            style: LoopdButtonStyle.outlined,
            onTap: () => Navigator.of(context).pop(false),
          ),
        ),
      ],
    );
  }
}
