import 'package:command_parser/command_parser.dart';

import '../../../core/ledger/rupees.dart';
import '../../../core/travel/travel_types.dart';
import 'capture_answer.dart';
import 'trip_plan.dart';

/// Whose colour a chip or the button takes: one accent per module.
enum CaptureTone { money, card, cash, lending, travel, task, notes, wellbeing, parking }

/// One labelled chip under the line, such as AMOUNT ₹250.
class CaptureChip {
  const CaptureChip(this.label, this.value, this.tone);

  final String label;
  final String value;
  final CaptureTone tone;

  @override
  bool operator ==(Object other) =>
      other is CaptureChip && other.label == label && other.value == value && other.tone == tone;

  @override
  int get hashCode => Object.hash(label, value, tone);

  @override
  String toString() => '$label $value';
}

/// The examples a line it doesn't understand shows (mockup 12b), each in
/// the colour its reading takes. Tapping one fills the line.
const captureExamples = [
  ('spent 250 on lunch', CaptureTone.money),
  ('lent 600 to Arun', CaptureTone.lending),
  ('Arun paid 2000', CaptureTone.lending),
  ('task call plumber 6pm', CaptureTone.task),
  ('note gate code 4471', CaptureTone.notes),
  ('who owes me', CaptureTone.lending),
  ('week ahead', CaptureTone.travel),
  ('sort lines', CaptureTone.notes),
  ('dosa or biryani', CaptureTone.parking),
];

/// What the capture sheet shows for a typed line (mockups 12, 12d and
/// 12e): the chips, a line under them, and the button with the draft it
/// opens. The button is null when there is nothing to open, such as money
/// back from someone who owes nothing, or a question: its answer is shown
/// in place (Phase 10, part 2). A text tool shows its result and copies it
/// (part 3).
class CaptureReading {
  const CaptureReading({
    required this.tone,
    required this.chips,
    this.line,
    this.button,
    this.short,
    this.draft,
    this.answer,
    this.result,
    this.copy,
  });

  final CaptureTone tone;
  final List<CaptureChip> chips;
  final String? line;

  /// What the button does, in full, as a screen reader says it.
  final String? button;

  /// The few words on the button inside the line (round 44): "Add ₹250".
  final String? short;

  /// What the button opens, ready for its form.
  final Command? draft;

  /// An answer given in place, such as Count words'.
  final CaptureAnswer? answer;

  /// A text tool's result, a line each (mockup 12d).
  final List<String>? result;

  /// What Copy result puts on the clipboard.
  final String? copy;

  /// Reads [command] for the sheet. Anything the line did not say falls
  /// back to the owner's defaults, as the form will. [copied] is the text
  /// copied in another app, for a text tool: null until it is read, empty
  /// when nothing is copied.
  static CaptureReading of(Command command, CommandWords words, {required DateTime now, String? copied}) =>
      switch (command) {
        ExpenseCommand() => _expense(command, words, now),
        LoanCommand() => _loan(command, words, now),
        RepaymentCommand() => _repayment(command, words, now),
        TaskCommand() => _task(command, now),
        TripCommand() => _trip(command, now),
        Question() => CaptureReading(tone: toneOf(command), chips: const []),
        ToolCommand(:final tool) => _tool(tool, copied),
        OpenCommand(:final name) => CaptureReading(
          tone: CaptureTone.wellbeing,
          chips: [CaptureChip('Open', name, CaptureTone.wellbeing)],
          button: 'Open $name',
          short: 'Open',
          draft: command,
        ),
        ReviewCommand(all: true) => CaptureReading(
          tone: CaptureTone.money,
          chips: const [CaptureChip('Review', 'Clear all', CaptureTone.money)],
          button: 'Clear the Review Inbox',
          short: 'Clear all',
          draft: command,
        ),
        ReviewCommand(:final accept, :final amountPaise, :final named) => CaptureReading(
          tone: CaptureTone.money,
          chips: [
            CaptureChip('Review', accept ? 'Accept' : 'Delete', CaptureTone.money),
            if (amountPaise != null) CaptureChip('Amount', formatRupees(amountPaise), CaptureTone.money),
            if (named.isNotEmpty) CaptureChip('Card', _short(named.join(' ')), CaptureTone.money),
          ],
          button: accept ? 'Accept in Review Inbox' : 'Delete in Review Inbox',
          short: accept ? 'Accept' : 'Delete',
          draft: command,
        ),
        // In Parked here's colour (owner, 30 Dec 2026). The deck shows the rest.
        ChoiceCommand() => const CaptureReading(
          tone: CaptureTone.parking,
          chips: [],
          button: 'Pick one',
          short: 'Pick one',
        ),
        NoteCommand(:final text) => CaptureReading(
          tone: CaptureTone.notes,
          chips: [if (text.isNotEmpty) CaptureChip('Note', _short(text), CaptureTone.notes)],
          button: 'Save note',
          short: 'Save note',
          draft: command,
        ),
      };

  /// A text tool on the copied text (mockup 12d), in the notes' sand colour
  /// (owner, 18 Dec 2026).
  static CaptureReading _tool(TextTool tool, String? copied) {
    final chip = CaptureChip('Tool', tool.label, CaptureTone.notes);
    if (copied == null) return CaptureReading(tone: CaptureTone.notes, chips: [chip]);
    final lines = tidyLines(copied);
    if (lines.isEmpty) {
      return CaptureReading(
        tone: CaptureTone.notes,
        chips: [chip],
        line:
            'Nothing is copied. Copy some text in another app, then come back and type '
            '“${tool.label.toLowerCase()}” again.',
      );
    }
    final chips = [chip, CaptureChip('Text', 'Copied · ${_count(lines.length, 'line')}', CaptureTone.notes)];
    final run = runTool(tool, copied);
    if (tool == TextTool.countWords) {
      return CaptureReading(
        tone: CaptureTone.notes,
        chips: chips,
        answer: CaptureAnswer(
          big: _count(run.words, 'word'),
          small: '${_count(run.lineCount, 'line')} · ${_count(run.characters, 'character')}',
        ),
      );
    }
    final note = switch (tool) {
      TextTool.removeRepeats =>
        run.repeats == 0 ? 'No line was repeated.' : '${_count(run.repeats, 'repeated line')} taken out.',
      TextTool.pullAmounts when run.lines.isNotEmpty =>
        '${_count(run.lines.length, 'amount')} · total ${formatRupees(run.totalPaise)}',
      TextTool.pullAmounts ||
      TextTool.pullDates ||
      TextTool.pullPhones when run.lines.isEmpty => 'None found in the copied text.',
      _ => null,
    };
    if (run.lines.isEmpty) return CaptureReading(tone: CaptureTone.notes, chips: chips, line: note);
    return CaptureReading(
      tone: CaptureTone.notes,
      chips: chips,
      result: run.lines,
      line: note,
      button: 'Copy result',
      short: 'Copy result',
      copy: run.lines.join('\n'),
    );
  }

  static String _count(int count, String thing) => '$count $thing${count == 1 ? '' : 's'}';

  /// A question takes the colour of the module it asks about.
  static CaptureTone toneOf(Question question) => switch (question) {
    OwedQuestion() || SummaryQuestion(summary: Summary.lendingByPerson) => CaptureTone.lending,
    NextTripQuestion() || SummaryQuestion(summary: Summary.weekAhead) => CaptureTone.travel,
    SpendQuestion() || SummaryQuestion(summary: Summary.monthSoFar || Summary.toReview) => CaptureTone.money,
    SummaryQuestion(summary: Summary.notes) => CaptureTone.notes,
    TasksTodayQuestion() => CaptureTone.task,
    ScreenTimeQuestion() => CaptureTone.wellbeing,
  };

  static CaptureReading _trip(TripCommand trip, DateTime now) {
    final plan = tripPlan(trip, now: now);
    CaptureChip chip(String label, String value) => CaptureChip(label, value, CaptureTone.travel);
    return CaptureReading(
      tone: CaptureTone.travel,
      chips: [
        chip('Trip', tripPlanName(plan)),
        if (plan.from.isNotEmpty) chip('From', _short(plan.from)),
        if (plan.to.isNotEmpty) chip('To', _short(plan.to)),
        if (trip.day != null) ...[
          chip(
            'Book',
            '${_dayName(plan.bookBy!, now)} ${_time(bookingOpensMinute(plan.kind, quota: plan.quota, tatkalClass: plan.tatkalClass))}',
          ),
          chip('Travel', _dayName(plan.date, now)),
        ],
      ],
      button: 'Plan a trip',
      short: 'Plan trip',
      draft: trip,
    );
  }

  static CaptureReading _expense(ExpenseCommand e, CommandWords words, DateTime now) {
    final method = e.method ?? PayMethod.upi;
    final account = switch (method) {
      PayMethod.cash => null,
      PayMethod.card => words.account(e.accountId) ?? words.defaultCard,
      PayMethod.upi => words.account(e.accountId) ?? words.defaultBank,
    };
    final tone = switch (method) {
      PayMethod.upi => CaptureTone.money,
      PayMethod.card => CaptureTone.card,
      PayMethod.cash => CaptureTone.cash,
    };
    final amount = e.amountPaise;
    return CaptureReading(
      tone: CaptureTone.money,
      chips: [
        if (amount != null) CaptureChip('Amount', formatRupees(amount), CaptureTone.money),
        if (words.category(e.categoryId) case final category?)
          CaptureChip('Category', category.name, CaptureTone.money),
        if (e.shop case final shop?) CaptureChip('To', _short(shop), CaptureTone.money),
        ..._whenChips(e.date, e.minute, now, CaptureTone.money),
        CaptureChip('Paid with', _methodName(method), tone),
        if (account != null) CaptureChip('From', account.nickname, tone),
      ],
      button: amount == null ? 'Add expense' : 'Add expense · ${formatRupees(amount)}',
      short: amount == null ? 'Add' : 'Add ${formatRupees(amount)}',
      draft: e,
    );
  }

  static CaptureReading _loan(LoanCommand loan, CommandWords words, DateTime now) {
    final amount = loan.amountPaise;
    return CaptureReading(
      tone: CaptureTone.lending,
      chips: [
        if (amount != null) CaptureChip('Amount', formatRupees(amount), CaptureTone.lending),
        if (loan.name case final name?) CaptureChip('Friend', name, CaptureTone.lending),
        if (loan.about case final about?) CaptureChip('For', _short(about), CaptureTone.lending),
        ..._whenChips(loan.date, loan.minute, now, CaptureTone.lending),
        if (_accountName(loan.accountId, words) case final from?) CaptureChip('From', from, CaptureTone.lending),
      ],
      button: amount == null ? 'Record loan' : 'Record loan · ${formatRupees(amount)}',
      short: amount == null ? 'Lend' : 'Lend ${formatRupees(amount)}',
      draft: loan,
    );
  }

  static CaptureReading _repayment(RepaymentCommand back, CommandWords words, DateTime now) {
    final person = words.person(back.personId);
    final chips = [
      CaptureChip('Friend', back.name, CaptureTone.lending),
      CaptureChip('Amount', formatRupees(back.amountPaise), CaptureTone.lending),
      ..._whenChips(back.date, back.minute, now, CaptureTone.lending),
    ];
    final owed = person?.owedPaise ?? 0;
    if (person == null || owed == 0) {
      final rupees = formatRupees(back.amountPaise).substring(1).replaceAll(',', '');
      return CaptureReading(
        tone: CaptureTone.lending,
        chips: chips,
        line: '${back.name} owes you nothing in Dues. To record money you gave, type “lent $rupees to ${back.name}”.',
      );
    }
    final into = _accountName(back.accountId, words) ?? words.defaultBank?.nickname ?? 'Cash';
    final paid = back.amountPaise > owed ? owed : back.amountPaise;
    return CaptureReading(
      tone: CaptureTone.lending,
      chips: [...chips, CaptureChip('Into', into, CaptureTone.lending)],
      line: back.amountPaise > owed
          ? '${person.name} owes only ${formatRupees(owed)}, so that much is received and nothing is left.'
          : '${person.name} owes ${formatRupees(owed)}. After this, ${formatRupees(owed - paid)} is left. '
                'The oldest loan is paid first.',
      button: 'Mark received · ${formatRupees(paid)}',
      short: 'Received ${formatRupees(paid)}',
      draft: RepaymentCommand(
        name: back.name,
        amountPaise: paid,
        personId: back.personId,
        accountId: back.accountId,
        date: back.date,
        minute: back.minute,
      ),
    );
  }

  static CaptureReading _task(TaskCommand task, DateTime now) => CaptureReading(
    tone: CaptureTone.task,
    chips: [
      if (task.due case final due?) CaptureChip('Due', _dayName(due, now), CaptureTone.task),
      if (task.minute case final minute?) CaptureChip('Time', _time(minute), CaptureTone.task),
    ],
    button: 'Add task',
    short: 'Add task',
    draft: task,
  );

  static String? _accountName(String? id, CommandWords words) =>
      id == cashAccountId ? 'Cash' : words.account(id)?.nickname;

  static String _methodName(PayMethod method) => switch (method) {
    PayMethod.upi => 'UPI',
    PayMethod.card => 'Credit Card',
    PayMethod.cash => 'Cash',
  };

  /// A chip stays short: 24 characters, then "…".
  static String _short(String text) => text.length <= 24 ? text : '${text.substring(0, 23).trimRight()}…';

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// "Today", "Tomorrow" or "Sat 5 Dec".
  static String _dayName(DateTime day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return 'Today';
    if (day == DateTime(today.year, today.month, today.day + 1)) return 'Tomorrow';
    return '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';
  }

  /// The day and the time money was paid, when the line says them.
  static List<CaptureChip> _whenChips(DateTime? day, int? minute, DateTime now, CaptureTone tone) => [
    if (day != null) CaptureChip('Date', _pastDayName(day, now), tone),
    if (minute != null) CaptureChip('Time', _time(minute), tone),
  ];

  /// "Yesterday", "Tue 24 Nov", or "Mon 24 Nov 2025" in another year.
  static String _pastDayName(DateTime day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (day == DateTime(today.year, today.month, today.day - 1)) return 'Yesterday';
    final name = '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';
    return day.year == now.year ? name : '$name ${day.year}';
  }

  /// "18:00": tasks use the 24-hour clock, as in Tickets.
  static String _time(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
}
