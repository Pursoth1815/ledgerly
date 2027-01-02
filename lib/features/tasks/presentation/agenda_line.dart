import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_glyph.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../expenses/expenses.dart' show CategoryTile;

/// What Today's Agenda card (mockup 45) and the next 30 days (44) share: the
/// sand card, and a line of circles that turn into green ticks.
abstract final class AgendaLine {
  static const size = 44.0;

  /// The room a circle keeps from the line.
  static const gap = 3.0;

  static Color card(LoopdColors c) => Color.alphaBlend(c.notesTint, c.background);

  /// Something lying on the card: a question, or a small button.
  static Color raised(LoopdColors c) => Color.alphaBlend(
    c == LoopdColors.dark ? c.notes.withValues(alpha: 0.08) : c.surface.withValues(alpha: 0.8),
    card(c),
  );

  static Color line(LoopdColors c, {required bool done}) => done ? c.money : c.notes.withValues(alpha: 0.32);

  static Color _doneFill(LoopdColors c) => Color.alphaBlend(c.money.withValues(alpha: 0.2), card(c));
}

/// A payment's circle: its category's icon, or a plain ₹. [paid] runs from
/// 0 to 1, where it is a green tick.
class AgendaPaymentCircle extends StatelessWidget {
  const AgendaPaymentCircle({required this.category, this.paid = 0, super.key});

  final LedgerCategory? category;
  final double paid;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final look = category;
    return Stack(
      children: [
        if (paid < 1)
          _circle(
            c,
            look == null ? c.notes : LoopdCategoryColours.expenseAt(look.colour),
            LoopdGlyph(look?.icon ?? 'rupee', color: look == null ? c.onAccent : CategoryTile.glyph, size: 23),
          ),
        if (paid > 0) Opacity(opacity: paid, child: _done(c)),
      ],
    );
  }
}

Widget _done(LoopdColors c) => _circle(c, AgendaLine._doneFill(c), Icon(Icons.check_rounded, size: 24, color: c.money));

Widget _circle(LoopdColors c, Color fill, Widget child, {Color? ring}) => Container(
  width: AgendaLine.size,
  height: AgendaLine.size,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: fill,
    border: ring == null ? null : Border.all(color: ring, width: 2),
    boxShadow: [BoxShadow(color: AgendaLine.card(c), spreadRadius: AgendaLine.gap)],
  ),
  child: child,
);

/// A task's circle: empty with a faint tick, red while late, and green once
/// done. Tapping it does that.
class AgendaTaskCircle extends StatelessWidget {
  const AgendaTaskCircle({required this.done, required this.late, required this.label, required this.onTap, super.key});

  final bool done;
  final bool late;

  /// Read by screen readers.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ring = late ? c.danger : c.notes;
    return Semantics(
      checked: done,
      enabled: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedSwitcher(
          duration: LoopdMotion.of(context).standard,
          child: done
              ? KeyedSubtree(key: const ValueKey(true), child: _done(c))
              : KeyedSubtree(
                  key: const ValueKey(false),
                  child: _circle(
                    c,
                    AgendaLine.card(c),
                    Icon(Icons.check_rounded, size: 21, color: ring.withValues(alpha: 0.4)),
                    ring: ring,
                  ),
                ),
        ),
      ),
    );
  }
}

/// The dashed circle at the end: there is more in the Agenda.
class AgendaMoreCircle extends StatelessWidget {
  const AgendaMoreCircle({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      foregroundPainter: LoopdDashedBorder(AgendaLine.line(c, done: false), AgendaLine.size / 2),
      child: _circle(c, AgendaLine.card(c), Icon(Icons.more_horiz_rounded, size: 22, color: c.textSecondary)),
    );
  }
}

/// One row with the line behind its circle, which is at the row's left edge.
class AgendaLineRow extends StatelessWidget {
  const AgendaLineRow({required this.child, required this.above, required this.below, super.key});

  static const minHeight = 66.0;

  final Widget child;

  /// Whether the line up, or down, is green; null for no line that way.
  final bool? above;
  final bool? below;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const middle = minHeight / 2;
    Widget line(bool green, {double? height, double top = 0, double? bottom}) => Positioned(
      left: AgendaLine.size / 2 - 1,
      width: 2,
      top: top,
      bottom: bottom,
      height: height,
      child: ColoredBox(color: AgendaLine.line(c, done: green)),
    );
    return Stack(
      children: [
        if (above case final green?) line(green, height: middle),
        if (below case final green?) line(green, top: middle, bottom: 0),
        child,
      ],
    );
  }
}
