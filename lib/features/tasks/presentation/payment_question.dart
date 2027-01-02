import 'package:flutter/material.dart';

import '../../../core/ledger/rupees.dart';
import '../../../core/planner/payment_matches.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'agenda_line.dart';
import 'payment_row.dart';

/// One answer on a question card; the ones that say yes are tinted.
typedef QuestionAnswer = ({String label, VoidCallback onTap, bool yes});

/// A question about a payment: whether an expense was it, or which one it was
/// (mockups 26b and 26c), or whether to repeat it (27 and 27b). [onCard] is on
/// Today's card; otherwise it is a card of its own at the top of the Agenda.
class PaymentQuestionCard extends StatelessWidget {
  const PaymentQuestionCard({
    required this.title,
    required this.line,
    required this.answers,
    this.onCard = false,
    super.key,
  });

  final String title;
  final String line;
  final List<QuestionAnswer> answers;
  final bool onCard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        decoration: BoxDecoration(
          color: onCard ? AgendaLine.raised(c) : c.surface,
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
              line,
              style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: LoopdSpace.xs),
            Wrap(
              spacing: LoopdSpace.sm,
              children: [
                for (final answer in answers)
                  PaymentPill(
                    label: answer.label,
                    spoken: answer.label,
                    onTap: answer.onTap,
                    minWidth: 64,
                    height: 36,
                    background: answer.yes ? c.moneyTint : (onCard ? AgendaLine.card(c) : c.surfaceRaised),
                    foreground: answer.yes ? c.money : c.textPrimary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "₹249 to Lakeflix today, not ₹199", or "usually about ₹225" when its
/// amount changes.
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
  final only = question.only;
  return '${formatRupees(expense.billPaise)}${shop.isEmpty ? '' : ' to $shop'} $when'
      '${only == null || only.shownPaise == expense.billPaise ? '' : ', ${only.amountVaries ? 'usually' : 'not'} ${only.amountText}'}';
}
