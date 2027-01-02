import 'package:flutter/material.dart';

import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_check.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'agenda_line.dart';

/// The circle's middle sits under a payment's icon and the words line up
/// with a payment's (mockup 25).
const _checkShift = -4.0;
const _wordsShift = 4.0;

/// One task (mockups 1, 9 and 9b): the tick circle, the title and the line
/// under it. A done task is struck through; an open overdue one is red.
/// Tapping the words opens it.
class TaskRow extends StatelessWidget {
  const TaskRow({
    required this.task,
    required this.line,
    required this.overdue,
    required this.onToggle,
    required this.onOpen,
    this.minHeight = 60,
    this.onLine = false,
    super.key,
  });

  final Task task;
  final String line;
  final bool overdue;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  final double minHeight;

  /// On Today's line (mockup 45): a big circle.
  final bool onLine;

  @override
  Widget build(BuildContext context) {
    final done = task.isDone;
    final tick = '${done ? 'Mark not done' : 'Mark done'}: ${task.title}';
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        children: [
          Transform.translate(
            offset: Offset(onLine ? 0 : _checkShift, 0),
            child: Semantics(
              container: true,
              child: onLine
                  ? AgendaTaskCircle(done: done, late: overdue, label: tick, onTap: onToggle)
                  : LoopdCheck(done: done, overdue: overdue, label: tick, onChanged: (_) => onToggle()),
            ),
          ),
          if (onLine) const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Transform.translate(
              offset: Offset(onLine ? 0 : _wordsShift, 0),
              child: Semantics(
                container: true,
                child: LoopdPressable(
                  onTap: onOpen,
                  label: 'Open ${task.title}',
                  pressedScale: 0.99,
                  child: TaskWords(
                    title: task.title,
                    line: line,
                    done: done,
                    strike: !onLine,
                    lineColor: overdue && !done ? context.colors.danger : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A planned trip's Book by day among the tasks (owner, 10 Dec 2026): a
/// ticket icon where the tick would be, because it is done by booking.
/// Tapping it opens the trip.
class BookByRow extends StatelessWidget {
  const BookByRow({required this.title, required this.onOpen, this.line = 'Book-by date from Tickets', super.key});

  final String title;
  final String line;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onOpen,
        label: '$title. Book-by date from Tickets. Open the trip',
        pressedScale: 0.99,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              Transform.translate(
                offset: const Offset(_checkShift, 0),
                child: SizedBox.square(
                  dimension: LoopdSize.minTouch,
                  child: Icon(Icons.confirmation_number_outlined, size: 20, color: c.travel),
                ),
              ),
              Expanded(
                child: Transform.translate(
                  offset: const Offset(_wordsShift, 0),
                  child: ExcludeSemantics(
                    child: TaskWords(title: title, line: line),
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row's title and the line under it.
class TaskWords extends StatelessWidget {
  const TaskWords({
    required this.title,
    required this.line,
    this.done = false,
    this.strike = true,
    this.lineColor,
    this.titleLines = 2,
    this.note,
    this.strongNote = false,
    this.under,
    super.key,
  });

  final String title;
  final String line;

  /// Right under [line], such as the card that pays it.
  final Widget? under;

  /// A third line, such as "₹50 more than usual"; as grey as [line] unless
  /// [strongNote].
  final String? note;
  final bool strongNote;
  final bool done;

  /// Whether a done one is struck through.
  final bool strike;

  /// Muted unless given.
  final Color? lineColor;
  final int titleLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LoopdSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedDefaultTextStyle(
            duration: motion.standard,
            style: LoopdType.body.copyWith(
              color: done ? c.textMuted : c.textPrimary,
              decoration: done && strike ? TextDecoration.lineThrough : TextDecoration.none,
              decorationColor: c.textMuted,
            ),
            child: Text(title, maxLines: titleLines, overflow: TextOverflow.ellipsis),
          ),
          // Three lines have a little more room between them (owner, 26 Dec 2026).
          SizedBox(height: note == null ? LoopdSpace.xxs : LoopdSpace.xs),
          Text(
            line,
            style: LoopdType.caption.copyWith(color: lineColor ?? c.textMuted, fontWeight: FontWeight.w600),
          ),
          if (under case final under?) ...[const SizedBox(height: LoopdSpace.xs), under],
          if (note case final note?) ...[
            const SizedBox(height: LoopdSpace.xs),
            Text(
              note,
              style: LoopdType.caption.copyWith(
                color: strongNote ? c.textPrimary : c.textMuted,
                fontWeight: strongNote ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
