import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_category_form.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../expenses/expenses.dart' show CategoryTile;
import 'agenda_line.dart';
import 'task_row.dart';
import 'task_text.dart';

/// One payment (mockups 25 to 25i): its category's icon, the name and the
/// line under it, the amount, and from its due date a Paid button. Tapping
/// the row shows Skip and Edit under it, and before the due date Paid too. The
/// bank's own row (27c) has none of them: a tap adds it as a payment.
class PaymentRow extends StatelessWidget {
  const PaymentRow({
    required this.payment,
    required this.category,
    required this.line,
    required this.isDue,
    required this.expanded,
    required this.onTap,
    required this.onPay,
    required this.onSkip,
    required this.onEdit,
    this.lineColor,
    this.minHeight = 60,
    this.paid,
    this.onLine = false,
    this.stays = false,
    super.key,
  });

  final Task payment;

  /// The category it was last paid with; null shows a plain ₹.
  final LedgerCategory? category;
  final String line;
  final Color? lineColor;

  /// Due today or before, and still open: Paid is on the row.
  final bool isDue;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onPay;
  final VoidCallback onSkip;
  final VoidCallback onEdit;
  final double minHeight;

  /// Runs once from 0 to 1 when it was just paid: the icon becomes a tick
  /// and the row closes.
  final Animation<double>? paid;

  /// On Today's line (mockup 45): a round icon, and paid in green.
  final bool onLine;

  /// Once paid, the row stays as a tick instead of closing.
  final bool stays;

  @override
  Widget build(BuildContext context) {
    final running = paid;
    if (running == null) return _row(context, 0);
    final reduced = LoopdMotion.of(context).reduced;
    return AnimatedBuilder(
      animation: running,
      builder: (context, _) {
        final shut = reduced || stays ? 0.0 : PaidMoment.shut.transform(running.value);
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1 - shut,
            child: Opacity(
              opacity: 1 - shut,
              child: IgnorePointer(child: _row(context, reduced ? 1 : PaidMoment.tick.transform(running.value))),
            ),
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, double tick) {
    final c = context.colors;
    final amount = payment.amountText;
    final note = overUsualText(payment);
    final done = payment.isDone;
    // In Completed the day it was paid is enough.
    final from = done && !onLine ? null : payment.paidFrom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Row(
            children: [
              ExcludeSemantics(child: _icon(c, tick)),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Semantics(
                  container: true,
                  expanded: done || payment.isFromBank ? null : expanded,
                  child: LoopdPressable(
                    onTap: onTap,
                    label: [
                      '${payment.title}, $amount',
                      [line, if (from != null) PaidFromLine.spoken(from), ?note].join(', '),
                      if (payment.isFromBank) 'Add as a payment',
                    ].join('. '),
                    pressedScale: 0.99,
                    child: TaskWords(
                      title: payment.title,
                      line: line,
                      done: done,
                      strike: !onLine,
                      lineColor: done && onLine ? c.money : lineColor,
                      titleLines: 1,
                      under: from == null ? null : PaidFromLine(from),
                      note: note,
                      strongNote: payment.overUsualPaise > 0,
                    ),
                  ),
                ),
              ),
              SizedBox(width: onLine ? LoopdSpace.sm : LoopdSpace.md),
              ExcludeSemantics(
                child: Text(amount, style: LoopdType.amount.copyWith(color: done ? c.textMuted : c.textPrimary)),
              ),
              if (isDue) ...[
                const SizedBox(width: LoopdSpace.md),
                PaymentPill(
                  label: 'Paid',
                  spoken: 'Paid: ${payment.title}',
                  onTap: onPay,
                  minWidth: 64,
                  height: onLine ? 44 : 36,
                  background: c.moneyTint,
                  foreground: c.money,
                ),
              ],
            ],
          ),
        ),
        if (expanded)
          Padding(
            padding: EdgeInsets.only(left: onLine ? AgendaLine.size + LoopdSpace.md : 48, bottom: LoopdSpace.sm),
            child: Wrap(
              spacing: LoopdSpace.sm,
              children: [
                if (!isDue) _action(c, 'Paid', onPay),
                _action(c, 'Skip this time', onSkip),
                _action(c, 'Edit', onEdit),
              ],
            ),
          ),
      ],
    );
  }

  Widget _action(LoopdColors c, String label, VoidCallback onTap) => PaymentPill(
    label: label,
    spoken: '$label: ${payment.title}',
    onTap: onTap,
    height: 34,
    background: onLine ? AgendaLine.raised(c) : c.surfaceRaised,
    foreground: c.textPrimary,
  );

  Widget _icon(LoopdColors c, double tick) {
    final look = category;
    if (onLine) return AgendaPaymentCircle(category: look, paid: payment.isDone ? 1 : tick);
    final tile = look == null
        ? LoopdCategoryTile(color: c.surfaceRaised, glyph: c.textPrimary, icon: 'rupee', size: 36)
        : CategoryTile(colour: look.colour, icon: look.icon, size: 36);
    if (tick == 0) return tile;
    return Stack(
      children: [
        tile,
        Opacity(
          opacity: tick,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.money, borderRadius: BorderRadius.circular(36 * 0.32)),
            child: Icon(Icons.check_rounded, size: 22, color: c.onAccent),
          ),
        ),
      ],
    );
  }
}

/// The card or bank account that pays it (mockup 47): a card in violet, an
/// account in green. A long name is cut short, and the digits always stay.
class PaidFromLine extends StatelessWidget {
  const PaidFromLine(this.from, {super.key});

  final PaidFrom from;

  static String spoken(PaidFrom from) => 'from ${from.name}${from.last4 == null ? '' : ' ending ${from.last4}'}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = from.isCard ? c.creditCard : c.money;
    final style = LoopdType.caption.copyWith(color: color);
    return Row(
      children: [
        Icon(from.isCard ? Icons.credit_card_rounded : Icons.account_balance_outlined, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(from.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ),
        if (from.last4 case final digits?) ...[const SizedBox(width: 5), Text('••$digits', style: style)],
      ],
    );
  }
}

/// The Paid moment (mockup 25i), 0.45 s in all: the tick, then the row
/// closes while the amount counts down.
abstract final class PaidMoment {
  static const duration = Duration(milliseconds: 450);
  static const Curve tick = Interval(0, 120 / 450);
  static const Curve shut = Interval(140 / 450, 400 / 450, curve: Curves.easeInOut);
  static const Curve count = Interval(120 / 450, 440 / 450, curve: Curves.easeOut);
}

/// A small tinted button, 44 px to the finger.
class PaymentPill extends StatelessWidget {
  const PaymentPill({
    required this.label,
    required this.spoken,
    required this.onTap,
    required this.height,
    required this.background,
    required this.foreground,
    this.minWidth = 0,
    super.key,
  });

  final String label;
  final String spoken;
  final VoidCallback onTap;
  final double height;
  final double minWidth;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: LoopdPressable(
      onTap: onTap,
      label: spoken,
      child: SizedBox(
        height: LoopdSize.minTouch,
        child: Center(
          widthFactor: 1,
          child: Container(
            height: height,
            constraints: BoxConstraints(minWidth: minWidth),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(height / 2)),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LoopdType.small.copyWith(color: foreground),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
