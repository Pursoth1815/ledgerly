import 'package:command_parser/command_parser.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/travel/travel_types.dart';
import '../../expenses/expenses.dart';
import '../domain/capture_answer.dart';
import '../domain/capture_reading.dart';
import '../domain/trip_plan.dart';

/// A spoken line as an entry ready to save (canvas 42b): what the listening
/// screen shows, and the [command] with the owner's defaults filled in, so
/// that what is saved is what was shown. [needs] says what it can't be saved
/// without; then only Edit is offered.
class VoiceEntry {
  const VoiceEntry({
    required this.command,
    required this.tone,
    required this.big,
    required this.title,
    required this.facts,
    this.needs,
  });

  final Command command;
  final CaptureTone tone;

  /// The amount, a trip's route, or a task's or note's own words.
  final String big;
  final String title;
  final List<String> facts;
  final String? needs;

  /// How what [needs] asks for joins the line once it is said (owner, 1 Jan
  /// 2027); null when saying more can't help.
  String? get joint => switch (needs) {
    _needsReason => 'for',
    _needsFriend => 'to',
    _needsCard || _needsBank => 'from',
    _needsAmount || _needsCategory || _needsBookDay || _needsTravelDay => '',
    _ => null,
  };

  static const _needsAmount = 'The amount is missing.';
  static const _needsCard = 'Pick the card.';
  static const _needsBank = 'Pick the bank account.';
  static const _needsCategory = 'Pick a category.';
  static const _needsBookDay = 'Say the day to book.';
  static const _needsTravelDay = 'Say the day of travel.';
  static const _needsFriend = 'Pick who it was lent to.';

  /// A loan always says what it was for (owner, 1 Jan 2027).
  static const _needsReason = 'Say what it was for.';

  /// Null for a question, a text tool or a choice, which save nothing.
  static VoiceEntry? of(Command command, CommandWords words, {required DateTime now}) => switch (command) {
    ExpenseCommand() => _expense(command, words, now),
    LoanCommand() => _loan(command, words, now),
    RepaymentCommand() => _repayment(command, words, now),
    TaskCommand(:final title, :final due, :final minute) => VoiceEntry(
      command: command,
      tone: CaptureTone.task,
      big: title,
      title: 'Task',
      facts: [
        switch (due) {
          final due? when due != DateTime(now.year, now.month, now.day) => CaptureAnswer.dayText(due, now),
          _ => 'Today',
        },
        if (minute != null) CaptureAnswer.timeText(minute),
      ],
      needs: title.trim().isEmpty ? 'Say what the task is.' : null,
    ),
    NoteCommand(:final text) => VoiceEntry(
      command: command,
      tone: CaptureTone.notes,
      big: text,
      title: 'Note',
      facts: const [],
      needs: text.trim().isEmpty ? 'Say what to note.' : null,
    ),
    TripCommand() => _trip(command, now),
    Question() || ToolCommand() || ChoiceCommand() || OpenCommand() || ReviewCommand() => null,
  };

  static VoiceEntry _expense(ExpenseCommand e, CommandWords words, DateTime now) {
    final method = e.method ?? PayMethod.upi;
    final account = switch (method) {
      PayMethod.cash => null,
      PayMethod.card => words.account(e.accountId) ?? words.defaultCard,
      PayMethod.upi => words.account(e.accountId) ?? words.defaultBank,
    };
    final category = words.category(e.categoryId);
    final when = _when(e.date, e.minute, now);
    return VoiceEntry(
      command: ExpenseCommand(
        amountPaise: e.amountPaise,
        method: method,
        accountId: account?.id,
        categoryId: e.categoryId,
        shop: e.shop,
        date: e.date,
        minute: e.minute,
        note: e.note,
      ),
      tone: switch (method) {
        PayMethod.upi => CaptureTone.money,
        PayMethod.card => CaptureTone.card,
        PayMethod.cash => CaptureTone.cash,
      },
      big: _amount(e.amountPaise),
      title: e.shop ?? e.note ?? category?.name ?? 'Expense',
      facts: [
        if (category != null && (e.shop ?? e.note) != null) category.name,
        whenText(when, now: now),
        switch (method) {
          PayMethod.cash => 'Cash',
          PayMethod.card => ['Credit Card', ?account?.nickname].join(', '),
          PayMethod.upi => ['UPI', ?account?.nickname].join(', '),
        },
      ],
      needs: switch (e) {
        _ when e.amountPaise == null => _needsAmount,
        _ when method != PayMethod.cash && account == null => method == PayMethod.card ? _needsCard : _needsBank,
        _ when category == null => _needsCategory,
        _ => _future(when, now),
      },
    );
  }

  static VoiceEntry _loan(LoanCommand loan, CommandWords words, DateTime now) {
    final account = loan.accountId ?? words.defaultBank?.id ?? (_noBank(words) ? SystemAccounts.cash : null);
    final when = _when(loan.date, loan.minute, now);
    return VoiceEntry(
      command: LoanCommand(
        amountPaise: loan.amountPaise,
        name: loan.name,
        personId: loan.personId,
        about: loan.about,
        accountId: account,
        date: loan.date,
        minute: loan.minute,
      ),
      tone: CaptureTone.lending,
      big: _amount(loan.amountPaise),
      title: loan.name == null ? 'Lent' : 'Lent to ${loan.name}',
      facts: [
        ?loan.about,
        whenText(when, now: now),
        ?_from(account, words),
      ],
      needs: switch (loan) {
        _ when loan.amountPaise == null => _needsAmount,
        _ when loan.name == null => _needsFriend,
        _ when loan.about == null => _needsReason,
        _ when account == null => _needsBank,
        _ => _future(when, now),
      },
    );
  }

  static VoiceEntry _repayment(RepaymentCommand back, CommandWords words, DateTime now) {
    final person = words.person(back.personId);
    final account = back.accountId ?? words.defaultBank?.id ?? (_noBank(words) ? SystemAccounts.cash : null);
    final when = _when(back.date, back.minute, now);
    final owed = person?.owedPaise ?? 0;
    return VoiceEntry(
      command: RepaymentCommand(
        name: back.name,
        amountPaise: back.amountPaise,
        personId: back.personId,
        accountId: account,
        date: back.date,
        minute: back.minute,
      ),
      tone: CaptureTone.lending,
      big: formatRupees(back.amountPaise),
      title: 'Back from ${person?.name ?? back.name}',
      facts: [
        if (owed >= back.amountPaise) '${formatRupees(owed - back.amountPaise)} left after this',
        whenText(when, now: now),
        ?_from(account, words),
      ],
      needs: switch (owed) {
        0 => '${person?.name ?? back.name} owes you nothing in Dues.',
        _ when owed < back.amountPaise => '${person!.name} owes only ${formatRupees(owed)}.',
        _ when account == null => _needsBank,
        _ => _future(when, now),
      },
    );
  }

  static VoiceEntry _trip(TripCommand trip, DateTime now) {
    final plan = tripPlan(trip, now: now);
    final minute = bookingOpensMinute(plan.kind, quota: plan.quota, tatkalClass: plan.tatkalClass);
    final opens = DateTime(plan.bookBy!.year, plan.bookBy!.month, plan.bookBy!.day, 0, minute);
    return VoiceEntry(
      command: trip,
      tone: CaptureTone.travel,
      big: plan.route,
      title: tripPlanName(plan),
      facts: [
        if (trip.day != null) ...[
          '${opens.isAfter(now) ? 'Book' : 'Opened'} ${CaptureAnswer.dayText(plan.bookBy!, now)}, '
              '${CaptureAnswer.timeText(minute)}',
          'Travel ${CaptureAnswer.dayText(plan.date, now)}',
        ],
      ],
      needs: trip.day != null
          ? null
          : trip.tatkal
          ? _needsBookDay
          : _needsTravelDay,
    );
  }

  static DateTime _when(DateTime? day, int? minute, DateTime now) => paidWhen(day, minute, now) ?? now;

  static String? _future(DateTime when, DateTime now) => when.isAfter(now) ? 'That time is still to come.' : null;

  static String _amount(int? paise) => paise == null ? '₹' : formatRupees(paise);

  static bool _noBank(CommandWords words) => words.accounts.every((account) => account.type != AccountType.bank);

  static String? _from(String? account, CommandWords words) =>
      account == SystemAccounts.cash ? 'Cash' : words.account(account)?.nickname;
}

/// The amount a line of money says; null for any other line.
int? _saidAmount(Command? command) => switch (command) {
  ExpenseCommand(:final amountPaise) || LoanCommand(:final amountPaise) => amountPaise,
  RepaymentCommand(:final amountPaise) => amountPaise,
  _ => null,
};

/// The most amounts to choose from.
const _maxAmounts = 3;

/// How much sense a reading makes: 3 for anything Loopd does, less for a trip
/// without its day, a page it only guesses, an app it may not have, and nothing at all.
int _sense(Command? command) => switch (command) {
  null => 0,
  OpenCommand(page: null) => 1,
  OpenCommand(sure: false) || TripCommand(day: null) => 2,
  _ => 3,
};

/// What was heard, out of [readings], the best first: one line, or, when they
/// say different amounts, one line for each to choose from (canvas 42d). The
/// speech app's first reading is used unless another makes more sense, as when
/// it dropped "lent" from "lent open" (owner, 1 Jan 2027).
List<String> heardLines(List<String> readings, CommandWords words, {required DateTime now}) {
  if (readings.isEmpty) return const [];
  var best = readings.first;
  for (final line in readings) {
    final sense = _sense(parseCommand(line, words, now: now));
    if (sense > _sense(parseCommand(best, words, now: now))) best = line;
  }
  final command = parseCommand(best, words, now: now);
  if (command == null || _saidAmount(command) == null) return [best];
  final amounts = <int, String>{};
  for (final line in readings) {
    if (_saidAmount(parseCommand(line, words, now: now)) case final amount?) amounts.putIfAbsent(amount, () => line);
  }
  // "300 to Arun" is also heard as 3002 Arun, "250 on" as 251 and "250 for"
  // as 254: the word is part of the number there.
  for (final MapEntry(key: paise, value: line) in amounts.entries.toList()) {
    for (final (word, digit) in const [('to', 2), ('on', 1), ('for', 4)]) {
      if (!' $line '.contains(' $word ')) continue;
      amounts
        ..remove(paise + digit * 100)
        ..remove(paise * 10 + digit * 100);
    }
  }
  return amounts.isEmpty ? [best] : amounts.values.take(_maxAmounts).toList();
}
