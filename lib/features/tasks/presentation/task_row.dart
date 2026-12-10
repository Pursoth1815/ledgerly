import 'package:flutter/material.dart';

import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_check.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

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
    super.key,
  });

  final Task task;
  final String line;
  final bool overdue;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  /// 60 in the Planner, 52 on Today's card.
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final done = task.isDone;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        children: [
          Transform.translate(
            offset: const Offset(-10, 0),
            child: Semantics(
              container: true,
              child: LoopdCheck(
                done: done,
                overdue: overdue,
                label: '${done ? 'Mark not done' : 'Mark done'}: ${task.title}',
                onChanged: (_) => onToggle(),
              ),
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(-6, 0),
              child: Semantics(
                container: true,
                child: LoopdPressable(
                  onTap: onOpen,
                  label: 'Open ${task.title}',
                  pressedScale: 0.99,
                  child: _Words(title: task.title, line: line, done: done, red: overdue && !done),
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
  const BookByRow({required this.title, required this.onOpen, super.key});

  final String title;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onOpen,
        label: '$title. Book-by date from Travel. Open the trip',
        pressedScale: 0.99,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              Transform.translate(
                offset: const Offset(-10, 0),
                child: SizedBox.square(
                  dimension: LoopdSize.minTouch,
                  child: Icon(Icons.confirmation_number_outlined, size: 20, color: c.travel),
                ),
              ),
              Expanded(
                child: Transform.translate(
                  offset: const Offset(-6, 0),
                  child: ExcludeSemantics(
                    child: _Words(title: title, line: 'Book-by date from Travel', done: false, red: false),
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

class _Words extends StatelessWidget {
  const _Words({required this.title, required this.line, required this.done, required this.red});

  final String title;
  final String line;
  final bool done;
  final bool red;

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
              decoration: done ? TextDecoration.lineThrough : TextDecoration.none,
              decorationColor: c.textMuted,
            ),
            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(height: LoopdSpace.xxs),
          Text(
            line,
            style: LoopdType.caption.copyWith(color: red ? c.danger : c.textMuted, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
