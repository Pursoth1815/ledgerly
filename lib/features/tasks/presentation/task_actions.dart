import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/planner/tasks_engine.dart';
import '../../../design_system/components/loopd_toast.dart';

final _log = Logger('features.tasks');

/// Deletes [task] with Undo, for a slide in the Agenda. Says whether it is
/// gone.
Future<bool> deleteTask(BuildContext context, WidgetRef ref, Task task) async {
  final engine = ref.read(tasksEngineProvider);
  final Task deleted;
  try {
    deleted = await engine.delete(task.id);
  } on PlannerException catch (error) {
    _log.warning('task_delete_failed code=${error.code}');
    return false;
  }
  if (context.mounted) showDeletedTask(context, engine, deleted);
  return true;
}

/// Says that [deleted] is gone, with Undo.
void showDeletedTask(BuildContext context, TasksEngine engine, Task deleted) => showLoopdToast(
  context,
  deleted.isPayment ? 'Payment deleted' : 'Task deleted',
  action: 'Undo',
  onAction: () => unawaited(engine.restore(deleted)),
  kind: LoopdToastKind.deleted,
);

/// Ticks [task] or unticks it, for the Planner and Today alike. Ticking says
/// so with Undo; a repeating task also says its next day (owner, 10 Dec
/// 2026). Unticking needs no toast: the row shows it.
Future<void> toggleTask(BuildContext context, WidgetRef ref, Task task) async {
  final engine = ref.read(tasksEngineProvider);
  try {
    if (task.isDone) {
      await engine.untick(task.id);
      return;
    }
    final tick = await engine.tick(task.id);
    if (!context.mounted) return;
    final next = tick.next;
    showLoopdToast(
      context,
      next == null ? 'Done · ${task.title}' : 'Done · next on ${weekdayDate(next)}',
      action: 'Undo',
      onAction: () => unawaited(engine.undoTick(tick)),
    );
  } on PlannerException catch (error) {
    // Deleted in the meantime: the list redraws without it.
    _log.warning('task_toggle_failed code=${error.code}');
  }
}
