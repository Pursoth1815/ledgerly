import 'dart:async';

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../errors/app_exception.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import 'bank_debits.dart';
import 'paid_from.dart';
import 'payment_matches.dart';
import 'planner_types.dart';
import 'repeat_questions.dart';
import 'tasks_engine.dart';

part 'paid_expenses.g.dart';

final _log = Logger('core.paid_expenses');

/// Keeps each payment the same as its expense (Phase 12, part 1): closed
/// while the expense is saved, open again once it is deleted or undone from
/// anywhere in Loopd, and closed again if it comes back.
///
/// It also finds the payment a saved expense paid ([planMatches]): it closes
/// the ones it is sure of, and asks about the others ([watchQuestion]). And it
/// finds what the owner pays regularly, to ask "Repeat?" ([repeatQuestion]).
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
      final live = await _ledger.liveTransactions({for (final task in linked) task.expenseId!});
      for (final task in linked) {
        final isLive = live.contains(task.expenseId);
        if (isLive == task.isDone) continue;
        if (task.isDone) {
          await _tasks.reopen(task.id);
        } else if (await _ledger.getExpense(task.expenseId!) case final expense?) {
          await _tasks.pay(
            task.id,
            paidOn: taskDay(expense.occurredAt.toLocal()),
            categoryId: expense.categoryId,
            paidPaise: expense.billPaise,
          );
        }
      }
      for (final (payment, expense) in (await _plan()).closes) {
        await _tasks.pay(
          payment.id,
          paidOn: taskDay(expense.occurredAt.toLocal()),
          categoryId: expense.categoryId,
          paidPaise: expense.billPaise,
          expenseId: expense.id,
        );
      }
    } on PlannerException catch (error) {
      // Changed in the meantime: the next change tries again.
      _log.warning('sync_failed code=${error.code}');
    } on Object catch (error) {
      _log.warning('sync_failed type=${error.runtimeType}');
    }
  }

  /// What the Agenda shows, as it changes: every task and payment, and a row
  /// for each debit the bank told of that is not one of them and that no
  /// expense paid yet. Each says which card or account pays it, when known.
  Stream<List<Task>> watchAgenda() => _tasks.watchMatchChanges().asyncMap((_) => agenda());

  Future<List<Task>> agenda() async {
    final placed = await _tasks.placed();
    final linked = {for (final task in placed.tasks) ?task.expenseId};
    final days = [
      for (final debit in placed.alone) taskDay(debit.toldAt),
      for (final task in placed.tasks)
        if (task.isPayment && !task.isDone) task.due,
    ];
    if (days.isEmpty && linked.isEmpty) return placed.tasks;
    final spending = days.isEmpty
        ? const <SpendingEntry>[]
        : (await _ledger.spending(
            days.reduce((a, b) => a.isBefore(b) ? a : b).subtract(repeatHistory),
            DateTime(9999),
          )).entries;
    final paidFrom = PaidFromRules(
      accounts: [...await _ledger.accounts(AccountKind.bank), ...await _ledger.accounts(AccountKind.creditCard)],
      tasks: placed.tasks,
      funding: await _ledger.fundingOf(linked),
      spending: spending,
    );
    return [
      for (final task in placed.tasks)
        task.isPayment
            ? task.copyWith(
                paidFrom: paidFrom.ofPayment(task),
                categoryId: task.categoryId ?? paidFrom.lastAt(task.title, task.shopKey)?.categoryId,
              )
            : task,
      for (final debit in unpaidDebits(placed.alone, [
        for (final entry in spending)
          if (!linked.contains(entry.id)) entry,
      ]))
        Task.fromBank(
          debit,
          paidFrom: paidFrom.ofDebit(debit),
          categoryId: paidFrom.lastAt(debit.name, debit.shopKey)?.categoryId,
        ),
    ];
  }

  /// "Repeat Skytel every 84 days?" for the shop to ask about on [today]; null
  /// for none, or once [repeatQuestionsADay] were answered that day.
  Stream<RepeatQuestion?> watchRepeatQuestion(DateTime today) =>
      _tasks.watchMatchChanges().asyncMap((_) => repeatQuestion(today));

  Future<RepeatQuestion?> repeatQuestion(DateTime today) async {
    final answers = await _tasks.repeatAnswers();
    if (answers.today >= repeatQuestionsADay) return null;
    return repeatQuestions(
      (await _ledger.spending(today.subtract(repeatHistory), DateTime(9999))).entries,
      await _tasks.tasks(),
      never: answers.never,
      today: today,
    ).firstOrNull;
  }

  /// What the saved expenses close and ask about now.
  Future<MatchPlan> _plan() async {
    final tasks = await _tasks.tasks();
    final open = [
      for (final task in tasks)
        if (task.isPayment && !task.isDone && !_held.contains(task.id)) task,
    ];
    if (open.isEmpty) return (closes: const <(Task, SpendingEntry)>[], question: null);
    return planMatches(
      open,
      await _spendingFor(open),
      linked: {for (final task in tasks) ?task.expenseId},
      refused: await _tasks.refusedExpenses(),
    );
  }

  /// The expenses that can be one of [payments], and before them the other
  /// purchases that make one unsure.
  Future<List<SpendingEntry>> _spendingFor(List<Task> payments) async {
    final first = payments.map(firstPaidDay).reduce((a, b) => a.isBefore(b) ? a : b);
    final more = payments.any((payment) => payment.amountVaries) ? otherPurchases.inDays : 0;
    final from = DateTime(first.year, first.month, first.day - more);
    return (await _ledger.spending(from, DateTime(9999))).entries;
  }

  /// The one question to ask now, as it changes; null for none.
  Stream<PaymentQuestion?> watchQuestion() =>
      _tasks.watchMatchChanges().asyncMap((_) async => (await _plan()).question);

  /// The payments that [expenseIds] closed, once each is up to date. One
  /// whose row still shows that it was paid counts. Never fails: a saved
  /// expense is saved, whatever the Agenda says.
  Future<List<ClosedPayment>> closedBy(Iterable<String> expenseIds) async {
    await sync();
    try {
      final tasks = await _tasks.tasks();
      final live = await _ledger.liveTransactions(expenseIds);
      return [
        for (final task in tasks)
          if (task.isPayment && live.contains(task.expenseId))
            if (task.isDone)
              ClosedPayment(task.title, _dueOf(tasks, task.repeatOf))
            else
              ClosedPayment(
                task.title,
                task.repeat == TaskRepeat.none
                    ? null
                    : task.nextDate(
                        closedOn: taskDay((await _ledger.getExpense(task.expenseId!))!.occurredAt.toLocal()),
                      ),
              ),
      ];
    } on Object catch (error) {
      _log.warning('closed_by_failed type=${error.runtimeType}');
      return const [];
    }
  }

  static DateTime? _dueOf(List<Task> tasks, String? seriesId) =>
      tasks.where((task) => task.id == seriesId && !task.isDone).firstOrNull?.due;

  /// "Yes": [expense] is [payment]. It learns the shop, and that the amount
  /// changes when it was another one, then closes. [undoAccept] takes it
  /// back.
  Future<ClosedPayment?> accept(Task payment, SpendingEntry expense) =>
      acceptPaid(payment, expenseId: expense.id, shop: expense.merchant, paise: expense.billPaise);

  Future<ClosedPayment?> acceptPaid(
    Task payment, {
    required String expenseId,
    required String? shop,
    required int paise,
  }) async {
    await _tasks.linkExpense(
      payment.id,
      to: expenseId,
      shopKey: SpendingEntry.shopKeyOf(shop),
      // What the bank said it will take is for this time only.
      amountVaries: paise != payment.amountPaise && paise != payment.bank?.amountPaise,
    );
    return (await closedBy([expenseId])).firstOrNull;
  }

  Future<void> undoAccept(Task before, String expenseId) => _tasks.unlinkExpense(before, expenseId);

  /// The saved expense that may have paid [payment] already, the likeliest
  /// first, for "Already paid?" (mockup 26d). Unlike [planMatches], one saved
  /// before the payment was added counts.
  Future<SpendingEntry?> alreadyPaid(Task payment) async {
    final linked = {for (final task in await _tasks.tasks()) ?task.expenseId};
    final refused = await _tasks.refusedExpenses();
    SpendingEntry? likely;
    for (final entry in await _spendingFor([payment])) {
      if (entry.isRefund || linked.contains(entry.id) || refused.contains(entry.id)) continue;
      final fit = fitOf(payment, shop: entry.merchant, paise: entry.billPaise, day: entry.occurredAt.toLocal());
      if (fit == null) continue;
      if (fit.isExact) return entry;
      likely ??= entry;
    }
    return likely;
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

/// The one question the Agenda asks now; null for none.
@riverpod
Stream<PaymentQuestion?> paymentQuestion(Ref ref) => ref.watch(paidExpensesProvider).watchQuestion();

/// The one "Repeat?" to ask on [day]; null for none, and while there is a
/// question about a payment, which comes first. Kept by day, so a new day
/// brings its own three.
@riverpod
Stream<RepeatQuestion?> repeatQuestion(Ref ref, DateTime day) async* {
  if (await ref.watch(paymentQuestionProvider.future) != null) {
    yield null;
    return;
  }
  yield* ref.watch(paidExpensesProvider).watchRepeatQuestion(day);
}
