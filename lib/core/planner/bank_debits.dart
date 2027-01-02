import '../ledger/ledger_types.dart';
import 'payment_matches.dart';
import 'planner_types.dart';

/// Puts the debits the bank said are still to come beside the owner's
/// payments (Phase 12, part 1, PR C). Pure rules: nothing here is saved.
///
/// Each debit is in one place only, so it never counts twice: on the payment
/// it is about ([Task.bank]), or [alone], or nowhere once that payment was
/// paid or skipped.
({List<Task> tasks, List<BankDebit> alone}) placeBankDebits(List<Task> tasks, List<BankDebit> debits) {
  if (debits.isEmpty) return (tasks: tasks, alone: const []);
  final series = {for (final task in tasks) task.id: task};
  final payments = [
    for (final task in tasks)
      if (task.isPayment) task,
  ];
  final waiting = [...debits]..sort((a, b) => a.due.compareTo(b.due));
  final taken = <String>{};
  final placed = <String, BankDebit>{};

  // The surest first: saved from the bank's row, then the same shop, then
  // only the same amount within a few days. Closed times before open ones, or
  // a debit already paid would move on to the next time.
  for (final fits in <bool Function(Task, Task, BankDebit)>[
    (task, series, debit) => debit.taskId == series.id && (task.isDone || !payments.any((p) => p.repeatOf == task.id)),
    (task, series, debit) =>
        _near(task, series, debit) && _sameShop(series, debit) && task.shownPaise == debit.amountPaise,
    (task, series, debit) => _near(task, series, debit) && _sameShop(series, debit),
    (task, series, debit) => _near(task, series, debit, most: 3) && task.shownPaise == debit.amountPaise,
  ]) {
    for (final done in [true, false]) {
      for (final debit in [...waiting]) {
        final match = payments.where((task) {
          if (task.isDone != done || taken.contains(task.id)) return false;
          return fits(task, series[task.repeatOf] ?? task, debit);
        }).firstOrNull;
        if (match == null) continue;
        taken.add(match.id);
        waiting.remove(debit);
        if (!done) placed[match.id] = debit;
      }
    }
  }
  return (
    tasks: [
      for (final task in tasks)
        if (placed[task.id] case final debit?) task.copyWith(bank: debit) else task,
    ],
    alone: waiting,
  );
}

bool _sameShop(Task payment, BankDebit debit) =>
    payment.shopKey == debit.shopKey || sameShop(payment.title, debit.shopKey);

/// Whether they are due close enough to be the same time of [payment].
bool _near(Task payment, Task series, BankDebit debit, {int most = 7}) {
  final early = earlyDays(series);
  return daysBetween(payment.due, debit.due).abs() <= (early < most ? early : most);
}

/// The [debits] that none of [spending] paid. An expense pays one: the same
/// amount since the bank told of it, at that shop, or at any name on its day,
/// as banks write a shop's name in more than one way.
List<BankDebit> unpaidDebits(List<BankDebit> debits, List<SpendingEntry> spending) {
  final free = [
    for (final entry in spending)
      if (!entry.isRefund) entry,
  ];
  final unpaid = <BankDebit>[];
  for (final debit in debits) {
    final paid = free.where((entry) => _paid(entry, debit)).firstOrNull;
    paid == null ? unpaid.add(debit) : free.remove(paid);
  }
  return unpaid;
}

bool _paid(SpendingEntry entry, BankDebit debit) {
  final day = taskDay(entry.occurredAt.toLocal());
  final shop = entry.shopKey;
  return entry.billPaise == debit.amountPaise &&
      !day.isBefore(taskDay(debit.toldAt)) &&
      ((shop != null && sameShop(shop, debit.shopKey)) || daysBetween(day, debit.due).abs() <= 1);
}
