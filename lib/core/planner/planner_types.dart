/// Notes and tasks (proposal section 8, mockups 8, 8b, 9, 9b and 9c).
library;

import '../ledger/rupees.dart';

/// A note's colour: one of six, or any other picked from the wheel (owner, 1
/// Jan 2027). The design system keeps the six themselves, in the same order.
class NoteColour {
  const NoteColour._(this.db);

  /// Any colour, as 0xRRGGBB; anything above that is dropped.
  NoteColour.custom(int rgb) : db = '#${(rgb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static const sand = NoteColour._('sand');
  static const mint = NoteColour._('mint');
  static const sky = NoteColour._('sky');
  static const rose = NoteColour._('rose');
  static const lilac = NoteColour._('lilac');
  static const lemon = NoteColour._('lemon');

  /// The six, in the order the dots show them.
  static const values = [sand, mint, sky, rose, lilac, lemon];

  /// Its name, or "#22D3EE".
  final String db;

  /// The picked colour as 0xRRGGBB; null for one of the six.
  int? get rgb => _picked.hasMatch(db) ? int.parse(db.substring(1), radix: 16) : null;

  static final _picked = RegExp(r'^#[0-9A-F]{6}$');

  static NoteColour fromDb(String value) =>
      values.where((colour) => colour.db == value).firstOrNull ??
      (_picked.hasMatch(value) ? NoteColour._(value) : sand);

  @override
  bool operator ==(Object other) => other is NoteColour && other.db == db;

  @override
  int get hashCode => db.hashCode;

  @override
  String toString() => 'NoteColour($db)';
}

/// Plain text, or a checklist of rows to tick.
enum NoteKind {
  text('text'),
  checklist('checklist');

  const NoteKind(this.db);

  final String db;

  static NoteKind fromDb(String value) => values.firstWhere((kind) => kind.db == value, orElse: () => text);
}

/// One checklist row.
class NoteItem {
  const NoteItem(this.text, {this.done = false});

  final String text;
  final bool done;

  NoteItem copyWith({String? text, bool? done}) => NoteItem(text ?? this.text, done: done ?? this.done);

  @override
  bool operator ==(Object other) => other is NoteItem && other.text == text && other.done == done;

  @override
  int get hashCode => Object.hash(text, done);
}

/// What the note sheet saves. A text note keeps [body] and no items; a
/// checklist keeps [items] and no body.
class NoteInput {
  const NoteInput({
    this.title = '',
    this.kind = NoteKind.text,
    this.body = '',
    this.items = const [],
    this.colour = NoteColour.sand,
    this.pinned = false,
  });

  final String title;
  final NoteKind kind;
  final String body;
  final List<NoteItem> items;
  final NoteColour colour;
  final bool pinned;

  /// No title, no words and no rows with words: nothing to keep.
  bool get isEmpty =>
      title.trim().isEmpty &&
      (kind == NoteKind.text ? body.trim().isEmpty : items.every((item) => item.text.trim().isEmpty));
}

/// A saved note.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.kind,
    required this.body,
    required this.items,
    required this.colour,
    required this.pinned,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final NoteKind kind;
  final String body;
  final List<NoteItem> items;
  final NoteColour colour;
  final bool pinned;

  /// Local time.
  final DateTime createdAt;

  /// When it was last edited, in local time; pinning does not count.
  final DateTime updatedAt;

  bool get isChecklist => kind == NoteKind.checklist;

  /// The rows not ticked yet.
  int get itemsLeft => items.where((item) => !item.done).length;

  NoteInput get input => NoteInput(title: title, kind: kind, body: body, items: items, colour: colour, pinned: pinned);
}

/// How often a task comes back once ticked.
enum TaskRepeat {
  none('none'),
  daily('daily'),
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly'),

  /// Every so many days or months ([TaskInput.every]).
  days('days'),
  months('months');

  const TaskRepeat(this.db);

  final String db;

  /// Has a number: every 84 days, every 2 months.
  bool get counted => this == days || this == months;

  /// Falls on the same day of the month each time.
  bool get keepsDay => this == monthly || this == yearly || this == months;

  static TaskRepeat fromDb(String value) => values.firstWhere((repeat) => repeat.db == value, orElse: () => none);
}

/// When a task with a time reminds you (mockup 9c). The notification comes
/// in Phase 7, part 3.
enum TaskRemind {
  atTime('at_time', 0),
  tenMinutes('10_min', 10),
  oneHour('1_hour', 60);

  const TaskRemind(this.db, this.minutesBefore);

  final String db;
  final int minutesBefore;

  static TaskRemind? fromDb(String? value) => values.where((remind) => remind.db == value).firstOrNull;
}

/// Whole days from [from] to [to], whatever the clocks do between.
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// [day] at local midnight.
DateTime taskDay(DateTime day) => DateTime(day.year, day.month, day.day);

/// [day] of [month] in [year], or that month's last day when it is shorter.
/// [month] may run past 12.
DateTime _dayInMonth(int year, int month, int day) {
  final last = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day > last ? last : day);
}

/// The date a repeating task comes back on once ticked (owner, 10 Dec
/// 2026). It is counted from the date it was due, not the day it is ticked,
/// and is always after [today]: missed days do not pile up, and ticking it
/// early moves it on from its own date. A monthly task keeps its own day,
/// [monthDay], so the 31st falls on a shorter month's last day and comes
/// back to the 31st after. A yearly one and one every [every] months do the
/// same, so 29 Feb comes back in a leap year.
///
/// Every [every] days counts from the due date, or from [today] when that is
/// later, so a recharge paid late lasts its full days and one paid early
/// loses none (owner, 26 Dec 2026).
DateTime nextTaskDate(TaskRepeat repeat, DateTime due, DateTime today, {int? monthDay, int every = 1}) {
  assert(repeat != TaskRepeat.none, 'only a repeating task comes back');
  final now = taskDay(today);
  final start = repeat == TaskRepeat.days && now.isAfter(taskDay(due)) ? now : taskDay(due);
  final anchor = monthDay ?? start.day;
  var step = 1;
  while (true) {
    final next = switch (repeat) {
      TaskRepeat.daily => DateTime(start.year, start.month, start.day + step),
      TaskRepeat.weekly => DateTime(start.year, start.month, start.day + 7 * step),
      TaskRepeat.monthly || TaskRepeat.none => _dayInMonth(start.year, start.month + step, anchor),
      TaskRepeat.yearly => _dayInMonth(start.year, start.month + 12 * step, anchor),
      TaskRepeat.days => DateTime(start.year, start.month, start.day + every * step),
      TaskRepeat.months => _dayInMonth(start.year, start.month + every * step, anchor),
    };
    if (next.isAfter(now)) return next;
    step++;
  }
}

/// When a payment reminds you unless changed: 09:00 on its day (owner, 26
/// Dec 2026).
const paymentMinute = 9 * 60;

/// What the task sheet saves. With an [amountPaise] it is a payment.
class TaskInput {
  const TaskInput({
    required this.title,
    required this.due,
    this.details = '',
    this.minute,
    this.remind,
    this.repeat = TaskRepeat.none,
    this.every = 1,
    this.amountPaise,
  });

  final String title;
  final String details;

  /// The day it is due; only the date counts.
  final DateTime due;

  /// Minutes after midnight; null for any time that day.
  final int? minute;

  /// Kept only with a [minute].
  final TaskRemind? remind;
  final TaskRepeat repeat;

  /// How many days or months, for [TaskRepeat.days] and [TaskRepeat.months].
  final int every;

  /// What a payment is expected to cost; null for a task.
  final int? amountPaise;
}

/// A debit the bank said is still to come (Phase 12, part 1, PR C). It is
/// information, never money.
class BankDebit {
  const BankDebit({
    required this.id,
    required this.name,
    required this.shopKey,
    required this.amountPaise,
    required this.due,
    required this.toldAt,
    this.taskId,
    this.cardCode,
    this.cardLast4,
  });

  final String id;

  /// The shop as the bank writes it, and with capitals and spaces ignored.
  final String name;
  final String shopKey;
  final int amountPaise;

  /// Local midnight.
  final DateTime due;

  /// When the bank first told of it, local time.
  final DateTime toldAt;

  /// The payment the owner saved it as.
  final String? taskId;

  /// The credit card it will be taken from: its bank's SMS code and last
  /// four digits; null when the message did not say.
  final String? cardCode;
  final String? cardLast4;

  /// It stays this many days after its date when no payment comes.
  static const daysKept = 3;
}

/// The card or bank account that pays a payment (mockup 47).
typedef PaidFrom = ({String name, String? last4, bool isCard});

/// What a payment whose amount changes is expected to cost: the middle of the
/// last three paid, so one odd month does not mislead, or the last one until
/// there are three (owner, 26 Dec 2026). In whole rupees, as it is "about".
int usualPaise(List<int> paid) {
  final last = paid.length < 3 ? [paid.last] : (paid.sublist(paid.length - 3)..sort());
  final rupees = (last[last.length ~/ 2] / 100).round();
  return rupees < 1 ? 100 : rupees * 100;
}

/// A saved task or payment: open, or done.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.details,
    required this.due,
    required this.minute,
    required this.remind,
    required this.repeat,
    required this.doneAt,
    required this.repeatOf,
    required this.createdAt,
    this.monthDay,
    this.every = 1,
    this.amountPaise,
    this.categoryId,
    this.expenseId,
    this.shopKey,
    this.amountVaries = false,
    this.paidPaise,
    this.earlier = const [],
    this.bank,
    this.isFromBank = false,
    this.paidFrom,
  });

  /// The row of a [debit] that is not one of the owner's payments. It is not
  /// saved as a task: it has no Paid, Skip or Edit.
  Task.fromBank(BankDebit debit, {PaidFrom? paidFrom, String? categoryId})
    : this(
        id: 'bank-${debit.id}',
        title: debit.name,
        details: '',
        due: debit.due,
        minute: null,
        remind: null,
        repeat: TaskRepeat.none,
        doneAt: null,
        repeatOf: null,
        createdAt: debit.toldAt,
        amountPaise: debit.amountPaise,
        bank: debit,
        isFromBank: true,
        paidFrom: paidFrom,
        categoryId: categoryId,
      );

  final String id;
  final String title;
  final String details;

  /// Local midnight.
  final DateTime due;
  final int? minute;
  final TaskRemind? remind;
  final TaskRepeat repeat;

  final int every;

  /// The day of the month a monthly or yearly task keeps.
  final int? monthDay;

  /// What a payment is expected to cost; null for a task.
  final int? amountPaise;

  /// The expense category a payment was last saved with; null until then.
  final String? categoryId;

  /// The expense that closed a payment. On an open one, the expense that
  /// closes it once saved.
  final String? expenseId;

  /// The shop it is paid to, learnt from a "Yes" (Phase 12, part 1, PR B).
  final String? shopKey;

  /// Its amount changes: another amount at its shop is still this payment.
  final bool amountVaries;

  /// What a closed one was paid with, when that is not [amountPaise].
  final int? paidPaise;

  /// What was paid before it was added from "Repeat?", oldest first.
  final List<int> earlier;

  /// What the bank said it will take this time.
  final BankDebit? bank;
  final bool isFromBank;

  /// The card or account it is paid from: the one the bank named, or the one
  /// that paid it last; null when Loopd does not know.
  final PaidFrom? paidFrom;

  /// What it shows and counts for this time: what was paid once closed, and
  /// before that what the bank said, or what is expected.
  int? get shownPaise => paidPaise ?? (isDone ? null : bank?.amountPaise) ?? amountPaise;

  /// [shownPaise] in words: "₹859", or "about ₹225" for an amount that
  /// changes and is not known yet.
  String get amountText => '${!isDone && amountVaries && bank == null ? 'about ' : ''}${formatRupees(shownPaise!)}';

  /// How much more the bank will take than usual, or less when negative; 0
  /// when it is the same, not known, or the amount changes anyway.
  int get overUsualPaise =>
      isDone || amountVaries || bank == null || amountPaise == null ? 0 : bank!.amountPaise - amountPaise!;

  /// When it was ticked, local time; null while open.
  final DateTime? doneAt;

  /// The repeating task a done copy came from.
  final String? repeatOf;
  final DateTime createdAt;

  bool get isDone => doneAt != null;
  bool get isPayment => amountPaise != null;

  /// A payment closed without an expense.
  bool get isSkipped => isPayment && isDone && expenseId == null;

  /// The date it comes back on after [due], for one closed on [closedOn].
  /// A payment moves one time only, so a second missed one still shows.
  DateTime nextDate({required DateTime closedOn}) => nextTaskDate(
    repeat,
    due,
    isPayment && repeat != TaskRepeat.days ? due : closedOn,
    monthDay: monthDay,
    every: every,
  );

  TaskInput get input => TaskInput(
    title: title,
    details: details,
    due: due,
    minute: minute,
    remind: remind,
    repeat: repeat,
    every: every,
    amountPaise: amountPaise,
  );

  /// The same payment, with what the bank said about it, or what pays it and
  /// its shop's category.
  Task copyWith({BankDebit? bank, PaidFrom? paidFrom, String? categoryId}) => Task(
    id: id,
    title: title,
    details: details,
    due: due,
    minute: minute,
    remind: remind,
    repeat: repeat,
    doneAt: doneAt,
    repeatOf: repeatOf,
    createdAt: createdAt,
    monthDay: monthDay,
    every: every,
    amountPaise: amountPaise,
    categoryId: categoryId ?? this.categoryId,
    expenseId: expenseId,
    shopKey: shopKey,
    amountVaries: amountVaries,
    paidPaise: paidPaise,
    earlier: earlier,
    bank: bank ?? this.bank,
    isFromBank: isFromBank,
    paidFrom: paidFrom ?? this.paidFrom,
  );
}

/// A payment an expense closed, and the date it comes back on; null when it
/// does not repeat.
class ClosedPayment {
  const ClosedPayment(this.title, this.next);

  final String title;
  final DateTime? next;

  /// "Skytel recharge closed · next Sun 7 Feb", for a toast.
  String get line => '$title closed${next == null ? '' : ' · next ${weekdayDate(next!)}'}';

  /// The same for several, saved together.
  static String lines(List<ClosedPayment> closed) =>
      closed.length == 1 ? closed.single.line : '${closed.length} payments closed';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "15 Nov".
String shortDate(DateTime day) => '${day.day} ${_months[day.month - 1]}';

/// "Sun 15 Nov".
String weekdayDate(DateTime day) => '${_weekdays[day.weekday - 1]} ${shortDate(day)}';

/// What ticking a task did, so Undo can take it back. For a repeating task,
/// [copyId] is its done copy and [next] the date it moved to.
class TaskTick {
  const TaskTick({required this.taskId, this.copyId, this.previousDue, this.next});

  final String taskId;
  final String? copyId;
  final DateTime? previousDue;
  final DateTime? next;
}

/// The tasks and payments in the order the Agenda and Today show them
/// (mockups 25 to 25g): overdue, today and the days after; done ones in
/// Completed. A payment is never "overdue": it is not seen yet.
abstract final class TaskLists {
  /// Open tasks due before today, oldest first.
  static List<Task> overdue(List<Task> tasks, DateTime now) {
    final today = taskDay(now);
    return _sorted([
      for (final task in tasks)
        if (!task.isDone && !task.isPayment && task.due.isBefore(today)) task,
    ]);
  }

  static List<Task> _openPayments(List<Task> tasks, bool Function(DateTime due) when) => _sorted([
    for (final task in tasks)
      if (task.isPayment && !task.isDone && when(task.due)) task,
  ]);

  /// Open payments due before today, oldest first. The bank's own row goes
  /// when no payment came for [BankDebit.daysKept] days.
  static List<Task> notSeen(List<Task> tasks, DateTime now) => [
    for (final task in _openPayments(tasks, (due) => due.isBefore(taskDay(now))))
      if (!_isGone(task, now)) task,
  ];

  static bool _isGone(Task task, DateTime now) => task.isFromBank && daysBetween(task.due, now) > BankDebit.daysKept;

  /// Open payments due today.
  static List<Task> toPay(List<Task> tasks, DateTime now) => _openPayments(tasks, (due) => due == taskDay(now));

  /// Open payments due tomorrow, which Today shows a day early.
  static List<Task> toPayTomorrow(List<Task> tasks, DateTime now) =>
      _openPayments(tasks, (due) => due == DateTime(now.year, now.month, now.day + 1));

  /// Every payment of the next [days] days, today included, by day: one that
  /// repeats counts each time it comes. One not seen yet is not counted for
  /// its missed date.
  static List<(DateTime, Task)> paymentsAhead(List<Task> tasks, DateTime now, {int days = 30}) {
    final today = taskDay(now);
    final end = DateTime(today.year, today.month, today.day + days);
    final out = <(DateTime, Task)>[];
    for (final task in tasks) {
      if (!task.isPayment || task.isDone) continue;
      DateTime after(DateTime day, DateTime closedOn) =>
          nextTaskDate(task.repeat, day, closedOn, monthDay: task.monthDay, every: task.every);
      var day = task.due;
      if (task.repeat == TaskRepeat.none) {
        if (!day.isBefore(today) && day.isBefore(end)) out.add((day, task));
        continue;
      }
      while (day.isBefore(today)) {
        day = after(day, task.repeat == TaskRepeat.days ? today : day);
      }
      for (; day.isBefore(end); day = after(day, day)) {
        out.add((day, task));
      }
    }
    return out..sort((a, b) => a.$1.compareTo(b.$1));
  }

  /// Tasks due today, done ones too, so a ticked task stays in place until
  /// the day ends.
  static List<Task> today(List<Task> tasks, DateTime now) {
    final today = taskDay(now);
    return _sorted([
      for (final task in tasks)
        if (task.due == today && !task.isPayment) task,
    ]);
  }

  /// Open tasks and payments due after today, by day, each day's payments
  /// first.
  static List<Task> later(List<Task> tasks, DateTime now) {
    final today = taskDay(now);
    final open = _sorted([
      for (final task in tasks)
        if (!task.isDone && task.due.isAfter(today)) task,
    ]);
    return [
      for (final day in {for (final task in open) task.due}) ...[
        ...open.where((task) => task.due == day && task.isPayment),
        ...open.where((task) => task.due == day && !task.isPayment),
      ],
    ];
  }

  /// Done tasks, the last ticked first.
  static List<Task> completed(List<Task> tasks) => [
    for (final task in tasks)
      if (task.isDone) task,
  ]..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));

  /// How many tasks and payments are due by today and still open.
  static int due(List<Task> tasks, DateTime now) =>
      tasks.where((task) => !task.isDone && !task.due.isAfter(taskDay(now)) && !_isGone(task, now)).length;

  /// What [payments] come to: each as it shows, once.
  static int sum(Iterable<Task> payments) => payments.fold(0, (sum, payment) => sum + payment.shownPaise!);

  /// Payments paid before they were due, until that day is over: the ticks
  /// beside [paymentsAhead]. A skipped one is not paid.
  static List<Task> paidAhead(List<Task> tasks, DateTime now, {int days = 30}) {
    final today = taskDay(now);
    final end = DateTime(today.year, today.month, today.day + days);
    return [
      for (final task in tasks)
        if (task.isPayment && task.isDone && !task.isSkipped && !task.due.isBefore(today) && task.due.isBefore(end))
          task,
    ];
  }

  /// Payments due by today that were paid today: the ticks on Today's card.
  static List<Task> paidToday(List<Task> tasks, DateTime now) {
    final today = taskDay(now);
    return _sorted([
      for (final task in tasks)
        if (task.isPayment &&
            task.isDone &&
            !task.isSkipped &&
            !task.due.isAfter(today) &&
            taskDay(task.doneAt!) == today)
          task,
    ]);
  }

  /// The same for [paymentsAhead]. What the bank said is for one time only.
  static int sumAhead(List<(DateTime, Task)> ahead) =>
      ahead.fold(0, (sum, entry) => sum + (entry.$1 == entry.$2.due ? entry.$2.shownPaise! : entry.$2.amountPaise!));

  /// Whether Today has anything to show: something due, or a payment due
  /// tomorrow.
  static bool showOnToday(List<Task> tasks, DateTime now) =>
      due(tasks, now) > 0 || toPayTomorrow(tasks, now).isNotEmpty;

  /// By day, then by time with any time last, then as they were added.
  static List<Task> _sorted(List<Task> tasks) => tasks
    ..sort((a, b) {
      final day = a.due.compareTo(b.due);
      if (day != 0) return day;
      final (am, bm) = (a.minute, b.minute);
      if (am != bm) {
        if (am == null) return 1;
        if (bm == null) return -1;
        return am.compareTo(bm);
      }
      return a.createdAt.compareTo(b.createdAt);
    });
}
