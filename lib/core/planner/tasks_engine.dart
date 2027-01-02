import 'dart:math';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import '../ledger/ledger_types.dart';
import 'bank_debits.dart';
import 'planner_dao.dart';
import 'planner_types.dart';
import 'repeat_questions.dart';

part 'tasks_engine.g.dart';

/// Saves, changes, ticks and lists tasks (proposal section 8, mockups 9,
/// 9b and 9c). The only writer of the tasks table.
///
/// Ticking a repeating task keeps a done copy of that time for Completed
/// and moves the task to its next date ([nextTaskDate]; owner, 10 Dec
/// 2026). Unticking the copy makes the task due on that date again.
///
/// A payment is a task with an amount (Phase 12, part 1). It is never ticked:
/// it closes when its expense is saved ([linkExpense], then `PaidExpenses`
/// calls [pay]) or when it is skipped, and opens again when that expense is
/// deleted ([reopen]).
class TasksEngine {
  TasksEngine(AppDatabase db, {DateTime Function()? clock, Random? random})
    : _dao = PlannerDao(db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final PlannerDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Every task, open and done, as they change.
  Stream<List<Task>> watchTasks() => _dao.watchTaskChanges().asyncMap((_) => tasks());

  /// Every task, open and done, each payment with what the bank said about it.
  Future<List<Task>> tasks() async => (await placed()).tasks;

  /// The same, and the bank's debits that are not one of the payments.
  Future<({List<Task> tasks, List<BankDebit> alone})> placed() async => placeBankDebits(
    [for (final row in await _dao.allTasks()) _task(row)],
    [for (final row in await _dao.allBankDebits()) _debit(row)],
  );

  Future<Task?> task(String id) async => (await tasks()).where((task) => task.id == id).firstOrNull;

  /// Saves a new task and returns its id. One added from the bank's row takes
  /// that row's place.
  Future<String> add(TaskInput input, {BankDebit? from}) => _dao.inTransaction(() async {
    final id = _newId();
    final now = _now;
    final checked = _checked(input);
    final takes = from != null && checked.amountPaise != null;
    await _dao.insertTask(
      _row(checked, id: id, createdAt: now, updatedAt: now).copyWith(shopKey: takes ? Value(from.shopKey) : null),
    );
    if (takes) await _dao.changeBankDebit(from.id, BankDebitsCompanion(taskId: Value(id)));
    return id;
  });

  // --- Debits the bank tells of (PR C) --------------------------------------

  /// How long a debit is kept after its date, so its message read again does
  /// not bring it back.
  static const _keptDays = 60;

  /// Two messages about one debit can name dates a few days apart.
  static const _sameDebitDays = 3;

  /// Notes a debit the bank said is still to come. Told again, it stays one:
  /// the same shop within a few days, with the same reference, or the same
  /// amount when a message has none. The later message's amount and date count.
  Future<void> noteBankDebit({
    required String name,
    required int amountPaise,
    required DateTime due,
    required DateTime toldAt,
    String? cardCode,
    String? cardLast4,
    String? reference,
  }) => _dao.inTransaction(() async {
    final today = taskDay(_clock());
    final key = SpendingEntry.shopKeyOf(name);
    if (key == null || daysBetween(due, today) > BankDebit.daysKept) return;
    await _dao.removeBankDebitsBefore(_date(DateTime(today.year, today.month, today.day - _keptDays)));
    for (final row in await _dao.allBankDebits()) {
      final same = reference != null && row.reference != null
          ? reference == row.reference
          : amountPaise == row.amountPaise;
      if (row.shopKey != key || !same || daysBetween(_parse(row.dueDate), due).abs() > _sameDebitDays) continue;
      await _dao.changeBankDebit(
        row.id,
        BankDebitsCompanion(
          amountPaise: Value(amountPaise),
          dueDate: Value(_date(due)),
          // One told before the card was kept learns it now.
          cardCode: Value.absentIfNull(cardCode),
          cardLast4: Value.absentIfNull(cardLast4),
        ),
      );
      return;
    }
    await _dao.insertBankDebit(
      BankDebitsCompanion.insert(
        id: _newId(),
        name: name.trim(),
        shopKey: key,
        amountPaise: amountPaise,
        dueDate: _date(due),
        cardCode: Value(cardCode),
        cardLast4: Value(cardLast4),
        reference: Value(reference),
        toldAt: toldAt.toUtc().millisecondsSinceEpoch,
      ),
    );
  });

  // --- "Repeat?" (PR C) -----------------------------------------------------

  /// The shops never to ask about, and how many questions were answered today.
  Future<({Set<String> never, int today})> repeatAnswers() async {
    final today = taskDay(_clock());
    final rows = await _dao.allRepeatAnswers();
    return (
      never: {
        for (final row in rows)
          if (row.never) row.shopKey,
      },
      today: rows.where((row) {
        final at = row.answeredAt;
        return at != null && taskDay(DateTime.fromMillisecondsSinceEpoch(at)) == today;
      }).length,
    );
  }

  /// "Yes": adds the payment, due next, with its category and the reminder on
  /// its day. Returns its id, for [undoRepeat].
  Future<String> addRepeat(RepeatQuestion question) => _dao.inTransaction(() async {
    // A second tap before the question is gone adds nothing.
    final added = (await _dao.allTasks()).where((row) => row.doneAt == null && row.shopKey == question.shopKey);
    if (added.isNotEmpty) return added.first.id;
    final id = _newId();
    final now = _now;
    final input = _checked(
      TaskInput(
        title: question.name,
        due: question.next,
        remind: TaskRemind.atTime,
        repeat: question.repeat,
        every: question.every,
        amountPaise: question.amountPaise,
      ),
    );
    await _dao.insertTask(
      _row(input, id: id, createdAt: now, updatedAt: now).copyWith(
        categoryId: Value(question.categoryId),
        shopKey: Value(question.shopKey),
        amountVaries: Value(question.varies),
        earlierPaise: Value(question.varies ? question.paid.join(',') : null),
      ),
    );
    await _dao.putRepeatAnswer(_answer(question.shopKey, now, never: false));
    return id;
  });

  /// Undo after "Yes": the payment goes, and the question comes back.
  Future<void> undoRepeat(String id, String shopKey) => _dao.inTransaction(() async {
    await _dao.removeTask(id);
    await _dao.removeRepeatAnswer(shopKey);
  });

  /// "No": never ask about [shopKey] again. [undoRefuseRepeat] takes it back.
  Future<void> refuseRepeat(String shopKey) => _dao.putRepeatAnswer(_answer(shopKey, _now, never: true));

  Future<void> undoRefuseRepeat(String shopKey) => _dao.removeRepeatAnswer(shopKey);

  static RepeatAnswersCompanion _answer(String shopKey, int? at, {required bool never}) =>
      RepeatAnswersCompanion(shopKey: Value(shopKey), answeredAt: Value(at), never: Value(never));

  /// Notes that the shop of [payment], stopped or deleted, is not asked about,
  /// or may be again. An answer given today still counts towards the day's.
  Future<void> _neverRepeat(Task payment, {required bool never}) async {
    final key = payment.shopKey ?? SpendingEntry.shopKeyOf(payment.title);
    if (key == null) return;
    final before = (await _dao.allRepeatAnswers()).where((row) => row.shopKey == key).firstOrNull;
    if (!never && before?.answeredAt == null) {
      await _dao.removeRepeatAnswer(key);
    } else {
      await _dao.putRepeatAnswer(_answer(key, before?.answeredAt, never: never));
    }
  }

  /// Changes task [id]. Given a new date or repeat, a monthly task takes that
  /// date's day as its own.
  Future<void> edit(String id, TaskInput input) async {
    final checked = _checked(input);
    final existing = await _dao.taskById(id);
    if (existing == null) throw const PlannerException(PlannerFailure.notFound);
    final row = _row(checked, id: id, createdAt: existing.createdAt, updatedAt: _now);
    final sameDay = existing.dueDate == row.dueDate.value && existing.repeat == row.repeat.value;
    await _dao.changeTask(
      id,
      row.copyWith(
        repeatDay: sameDay ? Value(existing.repeatDay) : row.repeatDay,
        doneAt: Value(existing.doneAt),
        repeatOf: Value(existing.repeatOf),
        categoryId: Value(existing.categoryId),
        expenseId: Value(existing.expenseId),
        shopKey: Value(existing.shopKey),
        amountVaries: Value(existing.amountVaries),
        paidPaise: Value(existing.paidPaise),
        earlierPaise: Value(existing.earlierPaise),
      ),
    );
  }

  /// Deletes task [id] and returns it, so Undo can put it back. Deleting a
  /// repeating payment says its shop is not to be asked about.
  Future<Task> delete(String id) => _dao.inTransaction(() async {
    final existing = await task(id);
    if (existing == null) throw const PlannerException(PlannerFailure.notFound);
    await _dao.removeTask(id);
    if (_repeats(existing)) await _neverRepeat(existing, never: true);
    return existing;
  });

  static bool _repeats(Task task) => task.isPayment && task.repeat != TaskRepeat.none;

  /// Puts back a task that [delete] removed.
  Future<void> restore(Task task) => _dao.inTransaction(() async {
    if (await _dao.taskById(task.id) != null) return;
    if (_repeats(task)) await _neverRepeat(task, never: false);
    await _dao.insertTask(
      _row(task.input, id: task.id, createdAt: task.createdAt.toUtc().millisecondsSinceEpoch, updatedAt: _now).copyWith(
        repeatDay: Value(task.monthDay),
        doneAt: Value(task.doneAt?.toUtc().millisecondsSinceEpoch),
        repeatOf: Value(task.repeatOf),
        categoryId: Value(task.categoryId),
        expenseId: Value(task.expenseId),
        shopKey: Value(task.shopKey),
        amountVaries: Value(task.amountVaries),
        paidPaise: Value(task.paidPaise),
        earlierPaise: Value(task.earlier.isEmpty ? null : task.earlier.join(',')),
      ),
    );
  });

  /// Ticks task [id]. A task that repeats moves to its next date, and a
  /// done copy of this time goes to Completed.
  Future<TaskTick> tick(String id) => _dao.inTransaction(() async {
    final row = await _dao.taskById(id);
    if (row == null) throw const PlannerException(PlannerFailure.notFound);
    final task = _task(row);
    if (task.isDone) return TaskTick(taskId: id);
    if (task.isPayment) throw const PlannerException(PlannerFailure.isPayment);
    return _close(task, closedOn: _clock());
  });

  /// Closes [task] for this time. One that repeats moves to its next date and
  /// leaves a done copy. A payment whose amount changes expects the usual
  /// amount the next time ([usualPaise]).
  Future<TaskTick> _close(
    Task task, {
    required DateTime closedOn,
    String? categoryId,
    String? expenseId,
    int? paid,
  }) async {
    final now = _now;
    final id = task.id;
    final category = Value(categoryId ?? task.categoryId);
    final paidPaise = Value(paid == task.amountPaise ? null : paid);
    if (task.repeat == TaskRepeat.none) {
      await _dao.changeTask(
        id,
        TasksCompanion(
          doneAt: Value(now),
          categoryId: category,
          expenseId: Value(expenseId),
          paidPaise: paidPaise,
          updatedAt: Value(now),
        ),
      );
      return TaskTick(taskId: id);
    }
    final next = task.nextDate(closedOn: closedOn);
    final copyId = _newId();
    await _dao.insertTask(
      _row(
        TaskInput(
          title: task.title,
          details: task.details,
          due: task.due,
          minute: task.minute,
          amountPaise: task.amountPaise,
        ),
        id: copyId,
        createdAt: now,
        updatedAt: now,
      ).copyWith(
        doneAt: Value(now),
        repeatOf: Value(id),
        categoryId: category,
        expenseId: Value(expenseId),
        paidPaise: paidPaise,
      ),
    );
    await _dao.changeTask(
      id,
      TasksCompanion(
        dueDate: Value(_date(next)),
        categoryId: category,
        expenseId: const Value(null),
        amountPaise: task.amountVaries && paid != null ? Value(await _usual(task)) : const Value.absent(),
        updatedAt: Value(now),
      ),
    );
    return TaskTick(taskId: id, copyId: copyId, previousDue: task.due, next: next);
  }

  /// The usual amount of [payment], from what was paid for it so far.
  Future<int> _usual(Task payment) async {
    final paid = [
      for (final row in await _dao.allTasks())
        if (row.repeatOf == payment.id && row.doneAt != null && row.expenseId != null) row,
    ]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return usualPaise([...payment.earlier, for (final row in paid) row.paidPaise ?? row.amountPaise!]);
  }

  /// Payment [id] as it is, still open.
  Future<Task> _openPayment(String id) async {
    final payment = await task(id);
    if (payment == null || payment.isDone || !payment.isPayment) {
      throw const PlannerException(PlannerFailure.notFound);
    }
    return payment;
  }

  /// Gives payment [id] the id its expense will be saved with, and returns
  /// it. Noted before the expense is saved, so one saved is never asked for
  /// again, even if Loopd stops in between. Alone it changes nothing.
  ///
  /// With [to], a saved expense the owner said is this payment: [shopKey] and
  /// [amountVaries] are what that taught. One expense closes one payment.
  Future<String> linkExpense(String id, {String? to, String? shopKey, bool amountVaries = false}) =>
      _dao.inTransaction(() async {
        await _openPayment(id);
        if (to != null && (await _dao.allTasks()).any((task) => task.expenseId == to && task.id != id)) {
          throw const PlannerException(PlannerFailure.notFound);
        }
        final expenseId = to ?? _newId();
        await _dao.changeTask(
          id,
          TasksCompanion(
            expenseId: Value(expenseId),
            shopKey: shopKey == null ? const Value.absent() : Value(shopKey),
            amountVaries: amountVaries ? const Value(true) : const Value.absent(),
          ),
        );
        return expenseId;
      });

  /// Closes payment [id], whose expense was saved for [paidOn] in
  /// [categoryId], [paidPaise] in all. The expense is the linked one, or
  /// [expenseId], which matched it.
  Future<TaskTick> pay(
    String id, {
    required DateTime paidOn,
    required String categoryId,
    int? paidPaise,
    String? expenseId,
  }) => _dao.inTransaction(() async {
    final payment = await _openPayment(id);
    return _close(
      payment,
      closedOn: paidOn,
      categoryId: categoryId,
      expenseId: expenseId ?? payment.expenseId,
      paid: paidPaise,
    );
  });

  /// Undo after "Yes": payment [before] is as it was, and [expenseId] is not
  /// its expense. The expense stays.
  Future<void> unlinkExpense(Task before, String expenseId) => _dao.inTransaction(() async {
    for (final row in await _dao.allTasks()) {
      if (row.repeatOf == before.id && row.expenseId == expenseId) await _dao.removeTask(row.id);
    }
    await _dao.changeTask(
      before.id,
      TasksCompanion(
        dueDate: Value(_date(before.due)),
        doneAt: const Value(null),
        amountPaise: Value(before.amountPaise),
        categoryId: Value(before.categoryId),
        expenseId: const Value(null),
        shopKey: Value(before.shopKey),
        amountVaries: Value(before.amountVaries),
        paidPaise: const Value(null),
        updatedAt: Value(_now),
      ),
    );
  });

  /// "No" or "Neither": [expenseId] is not an Agenda payment.
  Future<void> refuseExpense(String expenseId) => _dao.addRefusal(expenseId, _now);

  Future<void> undoRefuse(String expenseId) => _dao.removeRefusal(expenseId);

  Future<Set<String>> refusedExpenses() => _dao.refusals();

  /// Emits once now, and again when a match or its question may change.
  Stream<void> watchMatchChanges() => _dao.watchMatchChanges();

  /// Closes payment [id] for this time without an expense. It comes back one
  /// repeat after its due date. [undoTick] takes it back.
  Future<TaskTick> skip(String id) => _dao.inTransaction(() async {
    final payment = await _openPayment(id);
    return _close(payment, closedOn: payment.due);
  });

  /// Opens closed payment [id] again, because its expense was deleted. The
  /// link stays, so the payment closes again if the expense comes back.
  ///
  /// The last time of a repeating payment moves the payment back to that
  /// date. An earlier time, or one of a payment stopped since, opens on its
  /// own. If the payment itself was deleted, it stays closed.
  Future<void> reopen(String id) => _dao.inTransaction(() async {
    final row = await _dao.taskById(id);
    if (row == null || row.doneAt == null) return;
    final now = Value(_now);
    if (row.repeatOf case final seriesId?) {
      final all = await _dao.allTasks();
      final series = all.where((task) => task.id == seriesId).firstOrNull;
      if (series == null) {
        await _dao.changeTask(id, TasksCompanion(expenseId: const Value(null), updatedAt: now));
        return;
      }
      final isLast = !all.any((task) => task.repeatOf == seriesId && task.dueDate.compareTo(row.dueDate) > 0);
      if (isLast && series.repeat != TaskRepeat.none.db && row.dueDate.compareTo(series.dueDate) < 0) {
        // The amount this time taught is taken back too, unless the owner has
        // typed another since.
        final taught = series.amountVaries && series.amountPaise == await _usual(_task(series));
        await _dao.removeTask(id);
        await _dao.changeTask(
          seriesId,
          TasksCompanion(
            dueDate: Value(row.dueDate),
            expenseId: Value(row.expenseId),
            amountPaise: taught ? Value(row.amountPaise) : const Value.absent(),
            updatedAt: now,
          ),
        );
        return;
      }
    }
    await _dao.changeTask(
      id,
      TasksCompanion(
        doneAt: const Value(null),
        repeatOf: const Value(null),
        paidPaise: const Value(null),
        updatedAt: now,
      ),
    );
  });

  /// Ends the repeats of payment [id]: it stays once, on its date, and its
  /// shop is not asked about. Returns it as it was, for [undoStop].
  Future<Task> stopRepeating(String id) => _dao.inTransaction(() async {
    final payment = await _openPayment(id);
    await _writeRepeat(id, TaskRepeat.none, null, null);
    await _neverRepeat(payment, never: true);
    return payment;
  });

  Future<void> undoStop(Task before) => _dao.inTransaction(() async {
    await _writeRepeat(before.id, before.repeat, before.repeat.counted ? before.every : null, before.monthDay);
    await _neverRepeat(before, never: false);
  });

  Future<void> _writeRepeat(String id, TaskRepeat repeat, int? every, int? day) => _dao.changeTask(
    id,
    TasksCompanion(repeat: Value(repeat.db), repeatEvery: Value(every), repeatDay: Value(day), updatedAt: Value(_now)),
  );

  /// Takes back what [tick] or [skip] did.
  Future<void> undoTick(TaskTick tick) => _dao.inTransaction(() async {
    final copyId = tick.copyId;
    if (copyId == null) {
      await _dao.changeTask(tick.taskId, TasksCompanion(doneAt: const Value(null), updatedAt: Value(_now)));
      return;
    }
    await _dao.removeTask(copyId);
    await _dao.changeTask(
      tick.taskId,
      TasksCompanion(dueDate: Value(_date(tick.previousDue!)), updatedAt: Value(_now)),
    );
  });

  /// Unticks done task [id]. The done copy of a repeating task goes, and
  /// the task is due on that date again if it had moved past it; with the
  /// task deleted, the copy becomes an open task of its own.
  Future<void> untick(String id) => _dao.inTransaction(() async {
    final row = await _dao.taskById(id);
    if (row == null) throw const PlannerException(PlannerFailure.notFound);
    final now = _now;
    final seriesId = row.repeatOf;
    final series = seriesId == null ? null : await _dao.taskById(seriesId);
    if (series == null) {
      await _dao.changeTask(
        id,
        TasksCompanion(doneAt: const Value(null), repeatOf: const Value(null), updatedAt: Value(now)),
      );
      return;
    }
    await _dao.removeTask(id);
    if (row.dueDate.compareTo(series.dueDate) < 0) {
      await _dao.changeTask(series.id, TasksCompanion(dueDate: Value(row.dueDate), updatedAt: Value(now)));
    }
  });

  /// Tidies [input] and refuses a task with no words. A reminder needs a
  /// time. A payment has a reminder on its day, at 09:00 unless changed, or
  /// none, and no time without one.
  static TaskInput _checked(TaskInput input) {
    final title = input.title.trim();
    if (title.isEmpty) throw const PlannerException(PlannerFailure.emptyTask);
    final paise = input.amountPaise;
    final isPayment = paise != null && paise > 0;
    final reminds = input.remind != null;
    final minute = isPayment ? (reminds ? input.minute ?? paymentMinute : null) : input.minute;
    return TaskInput(
      title: title,
      details: input.details.trim(),
      due: taskDay(input.due),
      minute: minute,
      remind: minute == null ? null : (isPayment ? TaskRemind.atTime : input.remind),
      repeat: input.repeat,
      every: max(1, input.every),
      amountPaise: isPayment ? paise : null,
    );
  }

  static TasksCompanion _row(TaskInput input, {required String id, required int createdAt, required int updatedAt}) =>
      TasksCompanion(
        id: Value(id),
        title: Value(input.title),
        details: Value(input.details),
        dueDate: Value(_date(input.due)),
        dueMinute: Value(input.minute),
        remind: Value(input.remind?.db),
        repeat: Value(input.repeat.db),
        repeatEvery: Value(input.repeat.counted ? input.every : null),
        repeatDay: Value(input.repeat.keepsDay ? input.due.day : null),
        amountPaise: Value(input.amountPaise),
        doneAt: const Value(null),
        repeatOf: const Value(null),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
      );

  static String _date(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  static DateTime _parse(String date) {
    final [year, month, day] = [for (final part in date.split('-')) int.parse(part)];
    return DateTime(year, month, day);
  }

  static Task _task(TaskRow row) => Task(
    id: row.id,
    title: row.title,
    details: row.details,
    due: _parse(row.dueDate),
    minute: row.dueMinute,
    remind: TaskRemind.fromDb(row.remind),
    repeat: TaskRepeat.fromDb(row.repeat),
    every: row.repeatEvery ?? 1,
    monthDay: row.repeatDay,
    amountPaise: row.amountPaise,
    categoryId: row.categoryId,
    expenseId: row.expenseId,
    shopKey: row.shopKey,
    amountVaries: row.amountVaries,
    paidPaise: row.paidPaise,
    earlier: [for (final paise in row.earlierPaise?.split(',') ?? const <String>[]) int.parse(paise)],
    doneAt: row.doneAt == null ? null : DateTime.fromMillisecondsSinceEpoch(row.doneAt!, isUtc: true).toLocal(),
    repeatOf: row.repeatOf,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true).toLocal(),
  );
}

BankDebit _debit(BankDebitRow row) => BankDebit(
  id: row.id,
  name: row.name,
  shopKey: row.shopKey,
  amountPaise: row.amountPaise,
  due: TasksEngine._parse(row.dueDate),
  toldAt: DateTime.fromMillisecondsSinceEpoch(row.toldAt, isUtc: true).toLocal(),
  taskId: row.taskId,
  cardCode: row.cardCode,
  cardLast4: row.cardLast4,
);

@Riverpod(keepAlive: true)
TasksEngine tasksEngine(Ref ref) => TasksEngine(ref.watch(appDatabaseProvider));
