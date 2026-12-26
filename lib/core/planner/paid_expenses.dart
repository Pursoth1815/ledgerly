import 'dart:async';

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../errors/app_exception.dart';
import '../ledger/ledger_engine.dart';
import 'planner_types.dart';
import 'tasks_engine.dart';

part 'paid_expenses.g.dart';

final _log = Logger('core.paid_expenses');

/// Keeps each payment the same as its expense (Phase 12, part 1): closed
/// while the expense is saved, open again once it is deleted or undone from
/// anywhere in Loopd, and closed again if it comes back.
class PaidExpenses {
  PaidExpenses(this._tasks, this._ledger);

  final TasksEngine _tasks;
  final LedgerEngine _ledger;
  final Set<String> _held = {};

  /// Whether a payment's expense form is open. Only one is at a time, so a
  /// double tap or a reminder's Paid cannot save the same payment twice.
  bool isPaying = false;

  StreamSubscription<void>? _watching;
  Future<void> _last = Future.value();

  /// Starts watching the ledger; again does nothing.
  void start() => _watching ??= _ledger.watchChanges().listen(
    (_) => unawaited(sync()),
    onError: (Object error) => _log.warning('watch_failed type=${error.runtimeType}'),
  );

  /// Leaves payment [taskId] open until [release], while its row shows that
  /// it was paid.
  void hold(String taskId) => _held.add(taskId);

  Future<void> release(String taskId) {
    _held.remove(taskId);
    return sync();
  }

  /// Closes and opens what changed. One at a time, in order.
  Future<void> sync() => _last = _last.then((_) => _sync());

  Future<void> _sync() async {
    try {
      final linked = [
        for (final task in await _tasks.tasks())
          if (task.isPayment && task.expenseId != null && !_held.contains(task.id)) task,
      ];
      if (linked.isEmpty) return;
      final live = await _ledger.liveTransactions({for (final task in linked) task.expenseId!});
      for (final task in linked) {
        final isLive = live.contains(task.expenseId);
        if (isLive == task.isDone) continue;
        if (task.isDone) {
          await _tasks.reopen(task.id);
        } else if (await _ledger.getExpense(task.expenseId!) case final expense?) {
          await _tasks.pay(task.id, paidOn: taskDay(expense.occurredAt.toLocal()), categoryId: expense.categoryId);
        }
      }
    } on PlannerException catch (error) {
      // Changed in the meantime: the next change tries again.
      _log.warning('sync_failed code=${error.code}');
    } on Object catch (error) {
      _log.warning('sync_failed type=${error.runtimeType}');
    }
  }

  Future<void> stop() async {
    await _watching?.cancel();
    _watching = null;
  }
}

@Riverpod(keepAlive: true)
PaidExpenses paidExpenses(Ref ref) {
  final paid = PaidExpenses(ref.watch(tasksEngineProvider), ref.watch(ledgerEngineProvider));
  ref.onDispose(paid.stop);
  return paid;
}
