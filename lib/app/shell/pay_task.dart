import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../core/errors/app_exception.dart';
import '../../core/ledger/ledger_engine.dart';
import '../../core/planner/paid_expenses.dart';
import '../../core/planner/planner_types.dart';
import '../../core/planner/tasks_engine.dart';
import '../../features/accounts/accounts.dart';
import '../../features/expenses/expenses.dart';

final _log = Logger('app.pay_task');

/// Opens the expense form filled in for an Agenda [payment] (Phase 12, part
/// 1), and says whether it was saved. The payment closes only once it is
/// (`PaidExpenses`); closing the form changes nothing. The form belongs to
/// Expenses, so `app/` joins them (architecture rule 3).
Future<bool> payTask(BuildContext context, Task payment) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final ledger = container.read(ledgerEngineProvider);
  final expenses = container.read(paidExpensesProvider);
  if (expenses.isPaying) return false;
  expenses.isPaying = true;
  try {
    final expenseId = await container.read(tasksEngineProvider).linkExpense(payment.id);
    // One removed since is chosen again.
    final categories = await ledger.categories();
    final categoryId = categories.where((category) => category.id == payment.categoryId).firstOrNull?.id;
    if (!context.mounted) return false;
    await showExpenseSheet(
      context,
      onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind),
      draft: ExpenseDraft(
        id: expenseId,
        amountPaise: payment.amountPaise,
        merchant: payment.title,
        categoryId: categoryId,
      ),
    );
    return (await ledger.liveTransactions([expenseId])).isNotEmpty;
  } on PlannerException catch (error) {
    // Paid or deleted in the meantime: the list redraws without it.
    _log.warning('pay_failed code=${error.code}');
    return false;
  } finally {
    expenses.isPaying = false;
  }
}
