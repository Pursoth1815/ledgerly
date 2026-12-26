import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../core/capture_inbox/capture_inbox_engine.dart';
import '../../core/capture_inbox/capture_types.dart';
import '../../core/errors/app_exception.dart';
import '../../core/ledger/ledger_engine.dart';
import '../../core/ledger/ledger_types.dart';
import '../../core/ledger/rupees.dart';
import '../../core/planner/paid_expenses.dart';
import '../../core/planner/payment_matches.dart';
import '../../core/planner/planner_types.dart';
import '../../core/planner/tasks_engine.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../features/accounts/accounts.dart';
import '../../features/expenses/expenses.dart';
import '../../features/tasks/tasks.dart';
import 'open_review.dart';

final _log = Logger('app.pay_task');

/// Paid on an Agenda [payment] (Phase 12, part 1), and whether it was paid.
///
/// When Money or the Review Inbox may hold this payment already, it asks
/// first (mockup 26d), so nothing is counted twice. Otherwise it opens the
/// expense form filled in. The payment closes only once an expense is saved
/// (`PaidExpenses`); closing the sheet or the form changes nothing. The form
/// belongs to Expenses, so `app/` joins them (architecture rule 3).
Future<bool> payTask(BuildContext context, Task payment) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final ledger = container.read(ledgerEngineProvider);
  final expenses = container.read(paidExpensesProvider);
  if (expenses.isPaying) return false;
  expenses.isPaying = true;
  try {
    final categories = await ledger.categories();
    LedgerCategory? categoryOf(String? id) => categories.where((category) => category.id == id).firstOrNull;
    final saved = await expenses.alreadyPaid(payment);
    final waiting = saved == null ? await _waiting(container, payment) : null;
    if (saved != null || waiting != null) {
      if (!context.mounted) return false;
      final yes = await showAlreadyPaidSheet(
        context,
        payment: payment.title,
        now: DateTime.now(),
        found: AlreadyPaid(
          name: (saved == null ? waiting!.payee : saved.merchant) ?? 'Payment',
          paise: saved?.billPaise ?? waiting!.amountPaise,
          at: (saved?.occurredAt ?? waiting!.occurredAt).toLocal(),
          category: categoryOf(saved == null ? waiting!.categoryId : saved.categoryId),
          inInbox: saved == null,
        ),
      );
      if (yes == null || !context.mounted) return false;
      if (yes) {
        return saved != null
            ? await _useSaved(context, payment, saved)
            : await _useWaiting(context, container, payment, waiting!);
      }
    }
    final expenseId = await container.read(tasksEngineProvider).linkExpense(payment.id);
    if (!context.mounted) return false;
    await showExpenseSheet(
      context,
      onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind),
      draft: ExpenseDraft(
        id: expenseId,
        amountPaise: payment.amountPaise,
        merchant: payment.title,
        // One removed since is chosen again.
        categoryId: categoryOf(payment.categoryId)?.id,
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

/// The payment out in the Review Inbox that is likeliest [payment].
Future<InboxItem?> _waiting(ProviderContainer container, Task payment) async {
  InboxItem? likely;
  for (final item in (await container.read(captureInboxEngineProvider).view()).items) {
    if (item.kind != InboxKind.spend || item.isBillAdjustment) continue;
    final fit = fitOf(payment, shop: item.payee, paise: item.amountPaise, day: item.occurredAt.toLocal());
    if (fit == null) continue;
    if (fit.isExact) return item;
    likely ??= item;
  }
  return likely;
}

/// "Yes, this one", for an expense in Money: it closes the payment, and Undo
/// leaves the expense.
Future<bool> _useSaved(BuildContext context, Task payment, SpendingEntry saved) async {
  final expenses = ProviderScope.containerOf(context, listen: false).read(paidExpensesProvider);
  final closed = await expenses.accept(payment, saved);
  if (closed == null) return false;
  if (context.mounted) {
    showLoopdToast(
      context,
      closed.line,
      action: 'Undo',
      onAction: () => expenses.undoAccept(payment, saved.id).ignore(),
    );
  }
  return true;
}

/// The same for one that waits in the Review Inbox. That tap is its Looks
/// Good; one that needs a look opens to review, and closes the payment only
/// once it is saved.
Future<bool> _useWaiting(BuildContext context, ProviderContainer container, Task payment, InboxItem item) async {
  final expenses = container.read(paidExpensesProvider);
  final inbox = container.read(captureInboxEngineProvider);
  final ledger = container.read(ledgerEngineProvider);
  if (item.state == InboxState.ready) {
    try {
      await inbox.confirm(item.id);
    } on InboxException catch (error) {
      _log.info('waiting_gone reason=${error.failure.name}');
      return false;
    }
  } else {
    await openReviewItem(context, item.id);
  }
  final expense = await ledger.getExpense(item.transactionId);
  if (expense == null) return false;
  // The same shop and amount may have closed it by itself.
  final closed =
      (await expenses.closedBy([expense.id])).firstOrNull ??
      await expenses.acceptPaid(payment, expenseId: expense.id, shop: expense.merchant, paise: expense.billPaise);
  if (closed != null && context.mounted) {
    showLoopdToast(
      context,
      'Saved ${formatRupees(expense.billPaise)} · ${closed.line}',
      action: 'Undo',
      onAction: () async {
        try {
          await inbox.undoConfirm(item.id);
          await expenses.undoAccept(payment, expense.id);
        } on Exception {
          if (context.mounted) showLoopdToast(context, 'Could not undo that', kind: LoopdToastKind.problem);
        }
      },
    );
  }
  return closed != null;
}
