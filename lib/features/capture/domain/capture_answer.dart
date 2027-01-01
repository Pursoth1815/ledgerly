import 'package:command_parser/command_parser.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/card_bills/card_bills.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/travel/travel_types.dart';
import '../../../core/wellbeing/screen_time.dart';
import 'capture_reading.dart';

/// One line of an answer's list (mockup 12c): a dot in [tone]'s colour, a
/// title and a line under it, and a figure or time on the right.
class CaptureAnswerRow {
  const CaptureAnswerRow(this.left, this.sub, this.right, this.tone);

  final String left;
  final String sub;
  final String right;
  final CaptureTone tone;

  @override
  bool operator ==(Object other) =>
      other is CaptureAnswerRow && other.left == left && other.sub == sub && other.right == right && other.tone == tone;

  @override
  int get hashCode => Object.hash(left, sub, right, tone);

  @override
  String toString() => '$left | $sub | $right';
}

/// A question's answer, shown inside the input card (mockups 12 and 12c):
/// a big line, a small line and, for the summaries, a short list. Worked
/// out from the owner's data by fixed rules; nothing is saved.
class CaptureAnswer {
  const CaptureAnswer({required this.big, required this.small, this.rows = const []});

  final String big;
  final String small;
  final List<CaptureAnswerRow> rows;

  /// The most friends listed by name in the small line.
  static const _named = 3;

  /// The most rows a summary lists; the small line still counts them all.
  static const maxRows = 6;

  /// Who owes money and how much (proposal section 10: "Who owes me?"), or
  /// one friend's balance when [question] names them.
  static CaptureAnswer owed(LendingReport lending, OwedQuestion question, {required DateTime now}) {
    if (lending.person(question.personId) case final person?) {
      if (person.owedPaise == 0) {
        return CaptureAnswer(big: '${person.name} owes nothing', small: 'Everything lent is paid back.');
      }
      return CaptureAnswer(big: '${person.name} owes ${formatRupees(person.owedPaise)}', small: _loanLine(person, now));
    }
    final owing = lending.owing;
    if (owing.isEmpty) return const CaptureAnswer(big: 'Nobody owes you', small: 'Everything lent is paid back.');
    final names = [for (final person in owing.take(_named)) '${person.name} ${formatRupees(person.owedPaise)}'];
    final more = owing.length - _named;
    return CaptureAnswer(
      big: '${formatRupees(lending.owedPaise)} with ${_count(owing.length, 'friend')}',
      small: [...names, if (more > 0) '$more more'].join(' · '),
    );
  }

  /// The next ticket or planned trip (proposal section 10: "Next trip").
  static CaptureAnswer nextTrip(List<Trip> trips, {required DateTime now}) {
    final next = splitTrips(trips, now).upcoming.firstOrNull;
    if (next == null) {
      return const CaptureAnswer(big: 'No trips coming up', small: 'Trips you add in Tickets show here.');
    }
    final day = dayText(next.date, now);
    return CaptureAnswer(
      big: [day, if (next.departMinute case final minute?) timeText(minute)].join(' · '),
      small: [_tripName(next), _route(next), ?_place(next)].join(' · '),
    );
  }

  /// What was spent in [question]'s period, on its category, account or
  /// method when it names one (proposal section 10: "How much did I spend on
  /// food this month?").
  static CaptureAnswer spend(SpendingReport report, SpendQuestion question, CommandWords words) {
    final filter = <String>[
      if (words.category(question.categoryId) case final category?) category.name,
      if (words.account(question.accountId) case final account?) account.nickname,
      if (question.method case final method?) _methodName(method),
    ];
    final shown = SpendingReport([
      for (final e in report.entries)
        if ((question.categoryId == null || e.categoryId == question.categoryId) &&
            (question.accountId == null || e.accountId == question.accountId) &&
            (question.method == null || e.method == _paymentMethod(question.method!)))
          e,
    ]);
    final count = _expenses(shown.entries);
    final what = filter.join(' · ');
    final String small;
    if (count == 0) {
      small = filter.isEmpty ? 'No expenses' : 'No $what expenses';
    } else if (filter.isEmpty && shown.byMethod.length > 1) {
      small = _split(shown);
    } else {
      small = [if (filter.isNotEmpty) what, _count(count, 'expense')].join(' · ');
    }
    return CaptureAnswer(big: '${formatRupees(shown.totalPaise)} ${question.period}', small: small);
  }

  /// Today's open tasks, overdue ones first (proposal section 10: "Tasks
  /// today").
  static CaptureAnswer tasksToday(List<Task> tasks, {required DateTime now}) {
    final overdue = TaskLists.overdue(tasks, now);
    final today = TaskLists.today(tasks, now);
    final open = [...overdue, ...today.where((task) => !task.isDone)];
    final done = today.where((task) => task.isDone).length;
    final small = [if (overdue.isNotEmpty) '${overdue.length} overdue', if (done > 0) '$done done'];
    if (open.isEmpty) {
      return CaptureAnswer(
        big: 'Nothing left today',
        small: done > 0 ? '${_count(done, 'task')} done today' : 'No tasks due today.',
      );
    }
    return CaptureAnswer(
      big: '${_count(open.length, 'task')} left today',
      small: small.isEmpty ? 'Nothing done yet' : small.join(' · '),
      rows: [
        for (final task in open.take(maxRows))
          CaptureAnswerRow(
            task.title,
            overdue.contains(task) ? 'Overdue · ${dayText(task.due, now)}' : 'Today · task',
            _taskTime(task),
            CaptureTone.task,
          ),
      ],
    );
  }

  /// "How many notes do I have" (owner, 1 Jan 2027), the newest listed.
  static CaptureAnswer notes(List<Note> notes, {required DateTime now}) => CaptureAnswer(
    big: notes.isEmpty ? 'No notes yet' : _count(notes.length, 'note'),
    small: notes.isEmpty ? 'Say “note” and your words to keep one.' : 'The latest first',
    rows: [
      for (final note in ([...notes]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt))).take(maxRows))
        CaptureAnswerRow(
          [
            note.title,
            note.body.split('\n').first,
            ?note.items.firstOrNull?.text,
            'Note',
          ].firstWhere((text) => text.trim().isNotEmpty),
          dayText(note.updatedAt, now),
          '',
          CaptureTone.notes,
        ),
    ],
  );

  /// What waits in the Review Inbox (owner, 1 Jan 2027).
  static CaptureAnswer toReview(InboxView inbox, {required DateTime now}) {
    if (inbox.isEmpty) return const CaptureAnswer(big: 'Nothing to review', small: 'No payment or ticket is waiting.');
    final payments = inbox.items.length + inbox.pairs.length + inbox.same.length;
    final tickets = inbox.tickets.length + inbox.shows.length;
    return CaptureAnswer(
      big: '${inbox.count} waiting for review',
      small: [if (payments > 0) _count(payments, 'payment'), if (tickets > 0) _count(tickets, 'ticket')].join(' · '),
      rows: [
        for (final item in inbox.items.take(maxRows))
          CaptureAnswerRow(
            switch (item.kind) {
              InboxKind.spend => item.payee ?? 'Payment',
              InboxKind.moneyIn => 'From ${item.payee ?? 'Unknown'}',
              InboxKind.atm => 'Cash from an ATM',
              InboxKind.cardPayment => 'Card bill payment',
            },
            dayText(item.occurredAt, now),
            formatRupees(item.amountPaise),
            CaptureTone.money,
          ),
      ],
    );
  }

  /// Today's screen time; [time] is null while usage access is off, and on
  /// iOS.
  static CaptureAnswer screenTime(ScreenTime? time) {
    if (time == null) {
      return const CaptureAnswer(big: 'Screen time is off', small: 'Turn on usage access in More, Screen time.');
    }
    final today = time.today;
    final unlocks = today.unlocks;
    return CaptureAnswer(
      big: '${screenTimeText(today.total)} today',
      small: [
        _count(unlocks, 'unlock'),
        if (time.dailyAverage case final average?) 'Daily average ${screenTimeText(average)}',
      ].join(' · '),
    );
  }

  /// The next seven days, today included (mockup 12c, "week ahead"): open
  /// tasks, tickets and card bills to pay, by day and time.
  static CaptureAnswer weekAhead({
    required List<Task> tasks,
    required List<Trip> trips,
    required List<CardBill> bills,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(today.year, today.month, today.day + 7);
    bool inWeek(DateTime day) => !day.isBefore(today) && day.isBefore(end);
    // Each with when it sorts: its day, then its time, any time last.
    final things = <(DateTime, int, CaptureAnswerRow)>[
      for (final task in tasks)
        if (!task.isDone && inWeek(task.due))
          (
            task.due,
            task.isPayment ? _anyTime : task.minute ?? _anyTime,
            CaptureAnswerRow(
              task.title,
              '${_dayOrToday(task.due, now)} · ${task.isPayment ? 'payment' : 'task'}',
              task.isPayment ? task.amountText : _taskTime(task),
              CaptureTone.task,
            ),
          ),
      for (final trip in tripsThisWeek(trips, now))
        (
          trip.date,
          trip.departMinute ?? _anyTime,
          CaptureAnswerRow(
            '${_tripName(trip)} · ${_route(trip)}',
            [_dayOrToday(trip.date, now), ?_place(trip)].join(' · '),
            switch (trip.departMinute) {
              final minute? => timeText(minute),
              null => 'Any time',
            },
            CaptureTone.travel,
          ),
        ),
      for (final bill in bills)
        if (!bill.isPaid && inWeek(bill.payBy))
          (
            bill.payBy,
            _anyTime + 1,
            CaptureAnswerRow(
              '${bill.card.nickname} bill',
              '${_dayOrToday(bill.payBy, now)} · due',
              formatRupees(bill.leftPaise),
              CaptureTone.card,
            ),
          ),
    ]..sort((a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
    final last = DateTime(end.year, end.month, end.day - 1);
    final span =
        '${_weekday(today)} ${today.day}'
        '${today.month == last.month ? '' : ' ${_months[today.month - 1]}'} to ${dayText(last, now)}';
    return CaptureAnswer(
      big: 'Your week ahead',
      small: '$span · ${things.isEmpty ? 'nothing planned' : _count(things.length, 'thing')}',
      rows: [for (final thing in things.take(maxRows)) thing.$3],
    );
  }

  /// This month's spending so far (mockup 12c, "month so far"): the
  /// total by method, then the three largest categories and the rest.
  static CaptureAnswer monthSoFar(SpendingReport report, CommandWords words, {required DateTime now}) {
    final month = 'in ${_longMonths[now.month - 1]}';
    final days = _count(now.day, 'day');
    if (_expenses(report.entries) == 0) {
      return CaptureAnswer(big: '${formatRupees(0)} $month', small: '$days so far · nothing spent yet');
    }
    final counts = <String, int>{};
    for (final e in report.entries) {
      if (!e.isRefund && e.countedPaise > 0) counts[e.categoryId] = (counts[e.categoryId] ?? 0) + 1;
    }
    final categories = report.byCategory;
    final top = categories.length <= 4 ? categories : categories.take(3).toList();
    final rest = categories.skip(top.length).toList();
    String name(String id) => words.category(id)?.name ?? 'Other';
    return CaptureAnswer(
      big: '${formatRupees(report.totalPaise)} $month',
      small: '$days so far · ${_split(report)}',
      rows: [
        for (final (id, paise) in top)
          CaptureAnswerRow(name(id), _count(counts[id] ?? 0, 'expense'), formatRupees(paise), CaptureTone.money),
        if (rest.isNotEmpty)
          CaptureAnswerRow(
            'Everything else',
            _count(rest.fold(0, (sum, c) => sum + (counts[c.$1] ?? 0)), 'expense'),
            formatRupees(rest.fold(0, (sum, c) => sum + c.$2)),
            CaptureTone.money,
          ),
      ],
    );
  }

  /// Each friend who owes money, the largest first (mockup 12c, "lending by
  /// person").
  static CaptureAnswer lendingByPerson(LendingReport lending, {required DateTime now}) {
    final owing = lending.owing;
    if (owing.isEmpty) return const CaptureAnswer(big: 'Nobody owes you', small: 'Everything lent is paid back.');
    final loans = owing.fold(0, (sum, person) => sum + person.open.length);
    return CaptureAnswer(
      big: '${formatRupees(lending.owedPaise)} with ${_count(owing.length, 'friend')}',
      small: '${_count(loans, 'loan')} still open',
      rows: [
        for (final person in owing.take(maxRows))
          CaptureAnswerRow(person.name, _loanLine(person, now), formatRupees(person.owedPaise), CaptureTone.lending),
      ],
    );
  }

  /// "2 loans · last paid 10 Nov", "Paid back ₹800 of ₹1,500" or "Lent 2
  /// Nov · nothing back yet".
  static String _loanLine(LendingPerson person, DateTime now) {
    final last = person.lastRepayment;
    if (person.open.length > 1) {
      return '${_count(person.open.length, 'loan')} · '
          '${last == null ? 'nothing back yet' : 'last paid ${_shortDay(last.occurredAt, now)}'}';
    }
    final loan = person.open.single;
    if (loan.backPaise > 0) return 'Paid back ${formatRupees(loan.backPaise)} of ${formatRupees(loan.lentPaise)}';
    return 'Lent ${_shortDay(loan.entry.occurredAt, now)} · nothing back yet';
  }

  /// "UPI ₹4,180 · Credit Card ₹14,240": each method with something spent.
  static String _split(SpendingReport report) =>
      [for (final (method, paise) in report.byMethod) '${_paymentName(method)} ${formatRupees(paise)}'].join(' · ');

  static int _expenses(List<SpendingEntry> entries) => entries.where((e) => !e.isRefund && e.countedPaise > 0).length;

  static String _tripName(Trip trip) {
    final kind = switch (trip.kind) {
      TripKind.train => 'Train',
      TripKind.bus => 'Bus',
    };
    final name = [kind, ?trip.number].join(' ');
    return trip.planned ? 'Planned ${name.toLowerCase()}' : name;
  }

  static String _route(Trip trip) => '${trip.from} → ${trip.to}';

  /// "S7 / 80" for a train, "Seat 14" for a bus; null when not known.
  static String? _place(Trip trip) {
    if (trip.kind == TripKind.bus) return trip.seat == null ? null : 'Seat ${trip.seat}';
    final place = [?trip.coach, ?trip.seat, ?trip.berth].join(' / ');
    return place.isEmpty ? null : place;
  }

  static String _taskTime(Task task) => switch (task.minute) {
    final minute? => timeText(minute),
    null => 'Any time',
  };

  /// Sorts a thing with no time after those with one.
  static const _anyTime = 24 * 60;

  static String _methodName(PayMethod method) => switch (method) {
    PayMethod.upi => 'UPI',
    PayMethod.card => 'Credit Card',
    PayMethod.cash => 'Cash',
  };

  static PaymentMethod _paymentMethod(PayMethod method) => switch (method) {
    PayMethod.upi => PaymentMethod.upi,
    PayMethod.card => PaymentMethod.creditCard,
    PayMethod.cash => PaymentMethod.cash,
  };

  /// As the Money tab shows it: the bank-only methods count as UPI there.
  static String _paymentName(PaymentMethod method) => switch (method) {
    PaymentMethod.creditCard => 'Credit Card',
    PaymentMethod.cash => 'Cash',
    _ => 'UPI',
  };

  static String _count(int count, String thing) => '$count $thing${count == 1 ? '' : 's'}';

  static String _dayOrToday(DateTime day, DateTime now) =>
      day == DateTime(now.year, now.month, now.day) ? 'Today' : dayText(day, now);

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _longMonths = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', //
    'November', 'December',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static String _weekday(DateTime day) => _weekdays[day.weekday - 1];

  /// "Thu 19 Nov", or "Thu 19 Nov 2027" in another year than [now]'s.
  static String dayText(DateTime day, DateTime now) => '${_weekday(day)} ${_shortDay(day, now)}';

  /// "10 Nov", or "10 Nov 2025" in another year than [now]'s.
  static String _shortDay(DateTime day, DateTime now) =>
      '${day.day} ${_months[day.month - 1]}${day.year == now.year ? '' : ' ${day.year}'}';

  /// "23:30": the 24-hour clock, as in Tickets.
  static String timeText(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
}
