import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../expenses/expenses.dart';

/// Asks before writing off what [person] still owes (mockup
/// `LendWriteOff.dc.html`, L7), or with a past write-off in [entry], before
/// removing it. A toast then offers Undo.
Future<void> showWriteOffSheet(BuildContext context, LendingPerson person, {LendingEntry? entry}) async {
  final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
  final name = person.name;
  final amount = formatRupees(entry?.amountPaise ?? person.owedPaise);
  final yes = await showLoopdSheet<bool>(
    context: context,
    title: entry == null ? 'Write off $amount?' : 'Remove this write-off?',
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Text(
              entry == null
                  ? 'Use this when $name won’t pay back what’s left. $name will owe you ₹0. It isn’t a repayment '
                        'or spending, and it stays in the history.'
                  : '$name will owe you this $amount again.',
              style: LoopdType.body.copyWith(color: context.colors.textSecondary, fontWeight: FontWeight.w500),
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Row(
          children: [
            Expanded(
              child: LoopdButton(
                label: 'Cancel',
                style: LoopdButtonStyle.outlined,
                onTap: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LoopdButton(
                label: entry == null ? 'Write off' : 'Remove',
                style: LoopdButtonStyle.danger,
                onTap: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  try {
    final ExpenseDone done;
    if (entry == null) {
      final id = await ledger.writeOff(person.id);
      done = ExpenseDone(id: id, revision: 1, message: 'Wrote off $amount', undoneMessage: '$name owes $amount again');
    } else {
      await ledger.delete(entry.id);
      done = ExpenseDone(
        id: entry.id,
        revision: entry.revision + 1,
        message: 'Write-off removed',
        undoneMessage: 'Wrote off $amount again',
      );
    }
    if (context.mounted) showDoneToast(context, ledger, done);
  } on LedgerException {
    if (context.mounted) {
      showLoopdToast(context, 'It has changed since. Please check again.', kind: LoopdToastKind.problem);
    }
  }
}
