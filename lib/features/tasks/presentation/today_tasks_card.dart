import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/tasks_providers.dart';
import 'task_actions.dart';
import 'task_row.dart';
import 'task_sheet.dart';
import 'task_text.dart';

/// Today's Tasks card (mockup 1): what is overdue and due today, with the
/// ones already ticked today, and All tasks. Today shows it only while one
/// is still open: once all are ticked it goes (owner, 10 Dec 2026).
class TodayTasksCard extends ConsumerWidget {
  const TodayTasksCard({required this.onOpenAll, this.clock = DateTime.now, super.key});

  /// Opens the Planner on Tasks; `app/` passes it in.
  final void Function(BuildContext context) onOpenAll;
  final DateTime Function() clock;

  static const allKey = ValueKey('today-all-tasks');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    final now = clock();
    final overdue = TaskLists.overdue(tasks, now);
    final today = TaskLists.today(tasks, now);
    final due = TaskLists.due(tasks, now);
    Widget row(Task task, {required bool overdue}) => TaskRow(
      key: ValueKey('today-task-${task.id}'),
      task: task,
      line: todayLine(task, now, repeat: repeatOf(task, tasks)),
      overdue: overdue,
      minHeight: 52,
      onToggle: () => unawaited(toggleTask(context, ref, task)),
      onOpen: () => unawaited(showTaskSheet(context, task: task, clock: clock)),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(LoopdRadius.section),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Tasks · $due due', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                ),
              ),
              Semantics(
                container: true,
                child: LoopdPressable(
                  key: allKey,
                  onTap: () => onOpenAll(context),
                  label: 'All tasks',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                    child: Center(
                      widthFactor: 1,
                      child: Text('All tasks', style: LoopdType.small.copyWith(color: c.review)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (final task in overdue) row(task, overdue: true),
          for (final task in today) row(task, overdue: false),
        ],
      ),
    );
  }
}
