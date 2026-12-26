import 'package:flutter/material.dart';

import '../../../core/ledger/rupees.dart';
import '../../../core/planner/payment_matches.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'payment_row.dart';

/// Asks whether a saved expense is an Agenda payment, or which one it is
/// (mockups 26b and 26c). [onCard] is on Today's card; otherwise it is a card
/// of its own at the top of the Agenda.
class PaymentQuestionCard extends StatelessWidget {
  const PaymentQuestionCard({
    required this.question,
    required this.now,
    required this.onYes,
    required this.onNo,
    this.onCard = false,
    super.key,
  });

  final PaymentQuestion question;
  final DateTime now;
  final void Function(Task payment) onYes;
  final VoidCallback onNo;
  final bool onCard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final only = question.only;
    final title = only == null ? 'Which one was it?' : 'Was this ${only.title}?';
    Widget answer(String label, VoidCallback onTap, {bool yes = false}) => PaymentPill(
      label: label,
      spoken: label,
      onTap: onTap,
      minWidth: 64,
      height: 36,
      background: yes ? c.moneyTint : (onCard ? c.surface : c.surfaceRaised),
      foreground: yes ? c.money : c.textPrimary,
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        decoration: BoxDecoration(
          color: onCard ? c.surfaceRaised : c.surface,
          borderRadius: BorderRadius.circular(onCard ? 16 : 20),
          border: onCard ? null : Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: c.review, shape: BoxShape.circle),
                ),
                const SizedBox(width: LoopdSpace.sm),
                Expanded(
                  child: Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              questionLine(question, now),
              style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: LoopdSpace.xs),
            Wrap(
              spacing: LoopdSpace.sm,
              children: [
                if (only != null) ...[
                  answer('Yes', () => onYes(only), yes: true),
                  answer('No', onNo),
                ] else ...[
                  for (final payment in question.payments) answer(payment.title, () => onYes(payment), yes: true),
                  answer('Neither', onNo),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "₹249 to Lakeflix today, not ₹199".
String questionLine(PaymentQuestion question, DateTime now) {
  final expense = question.expense;
  final day = taskDay(expense.occurredAt.toLocal());
  final today = taskDay(now);
  final when = day == today
      ? 'today'
      : day == DateTime(today.year, today.month, today.day - 1)
      ? 'yesterday'
      : 'on ${shortDate(day)}';
  final shop = expense.merchant?.trim() ?? '';
  final expected = question.only?.amountPaise;
  return '${formatRupees(expense.billPaise)}${shop.isEmpty ? '' : ' to $shop'} $when'
      '${expected == null || expected == expense.billPaise ? '' : ', not ${formatRupees(expected)}'}';
}
