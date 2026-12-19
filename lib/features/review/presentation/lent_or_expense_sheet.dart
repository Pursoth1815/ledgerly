import 'package:flutter/material.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'pair_route.dart';

/// What the owner said about money sent to a person.
enum PersonPayment { lent, expense, payBack }

/// Asks whether money sent to a person was lent (mockup `LendReview.dc.html`,
/// L5), or, when the owner owes anyone, paid back (round 48, DU5). [match]
/// is someone owed whose name fits the payee: Paying back comes first then.
/// It saves nothing; null when it was closed.
Future<PersonPayment?> showLentOrExpenseSheet(
  BuildContext context,
  InboxItem item,
  LedgerAccount? account, {
  bool owesAnyone = false,
  LendingPerson? match,
}) => showLoopdSheet<PersonPayment>(
  context: context,
  title: owesAnyone ? 'Lent, paid back or expense?' : 'Lent or expense?',
  builder: (context) {
    final c = context.colors;
    final payBack = LoopdButton(
      label: 'Paying back',
      accent: c.owe,
      onTap: () => Navigator.of(context).pop(PersonPayment.payBack),
    );
    final lent = LoopdButton(
      label: 'I lent it',
      accent: c.lending,
      onTap: () => Navigator.of(context).pop(PersonPayment.lent),
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(formatRupees(item.amountPaise), style: LoopdType.amountLarge.copyWith(color: c.textPrimary)),
          const SizedBox(height: LoopdSpace.lg),
          PersonRoute(item: item, account: account),
          const SizedBox(height: LoopdSpace.lg),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
            decoration: BoxDecoration(
              color: match != null ? c.oweTint : c.lendingTint,
              borderRadius: BorderRadius.circular(LoopdRadius.inner),
            ),
            child: Text(
              match != null
                  ? 'You owe ${match.name} ${formatRupees(match.youOwePaise)}. Is this paying ${match.name} back? '
                        'Money paid back is never counted as spending.'
                  : owesAnyone
                  ? 'Money you lent or paid back is never counted as spending.'
                  : 'Money you lent is never counted as spending.',
              style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: LoopdSpace.lg),
          if (match != null) ...[
            payBack,
            const SizedBox(height: 10),
            lent,
          ] else ...[
            lent,
            if (owesAnyone) ...[const SizedBox(height: 10), payBack],
          ],
          const SizedBox(height: 10),
          LoopdButton(
            label: 'It’s an expense',
            style: LoopdButtonStyle.outlined,
            onTap: () => Navigator.of(context).pop(PersonPayment.expense),
          ),
        ],
      ),
    );
  },
);
