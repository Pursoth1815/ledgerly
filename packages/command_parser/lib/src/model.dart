/// What the parser knows about the owner's own data, and the drafts it makes.
library;

/// How an expense was paid. Loopd shows only these three.
enum PayMethod { upi, card, cash }

/// A bank account or a credit card.
enum AccountType { bank, card }

/// A bank account or credit card, as the line may name it: by its nickname,
/// its bank, or its last three or four digits.
class KnownAccount {
  const KnownAccount({
    required this.id,
    required this.type,
    required this.nickname,
    this.bankName,
    this.digits,
    this.isDefault = false,
  });

  final String id;
  final AccountType type;
  final String nickname;
  final String? bankName;

  /// The last three or four digits.
  final String? digits;
  final bool isDefault;
}

/// An expense category, found by its name or, for the fourteen every install
/// starts with, by everyday words ("lunch" is Food).
class KnownCategory {
  const KnownCategory({required this.id, required this.name});

  final String id;
  final String name;
}

/// Someone in Lending, and what they still owe in paise.
class KnownPerson {
  const KnownPerson({required this.id, required this.name, required this.owedPaise});

  final String id;
  final String name;
  final int owedPaise;
}

/// Everything a line is matched against. [shops] maps a shop's name in lower
/// case, with spaces tidied, to the category last chosen for it.
class CommandWords {
  const CommandWords({
    this.accounts = const [],
    this.categories = const [],
    this.people = const [],
    this.shops = const {},
  });

  final List<KnownAccount> accounts;
  final List<KnownCategory> categories;
  final List<KnownPerson> people;
  final Map<String, String> shops;

  /// The default bank account, or the only one.
  KnownAccount? get defaultBank => _defaultOf(AccountType.bank);

  /// The default credit card, or the only one.
  KnownAccount? get defaultCard => _defaultOf(AccountType.card);

  KnownAccount? _defaultOf(AccountType type) {
    final all = accounts.where((account) => account.type == type).toList();
    return all.where((account) => account.isDefault).firstOrNull ?? (all.length == 1 ? all.single : null);
  }

  KnownAccount? account(String? id) => accounts.where((account) => account.id == id).firstOrNull;
  KnownCategory? category(String? id) => categories.where((category) => category.id == id).firstOrNull;
  KnownPerson? person(String? id) => people.where((person) => person.id == id).firstOrNull;
}

/// What a line was understood as: a draft for its form, never saved by
/// itself. Anything the line did not say is null, so the form's own default
/// applies.
sealed class Command {
  const Command();
}

/// When money was paid, from a line's [day] and [minute]: a past day without a
/// time is at 10:00 am, and today without one is now, which is null (owner,
/// 1 Jan 2027).
DateTime? paidWhen(DateTime? day, int? minute, DateTime now) {
  if (day == null && minute == null) return null;
  final on = day ?? now;
  final at = minute ?? 10 * 60;
  return DateTime(on.year, on.month, on.day, at ~/ 60, at % 60);
}

class ExpenseCommand extends Command {
  const ExpenseCommand({
    this.amountPaise,
    this.method,
    this.accountId,
    this.categoryId,
    this.shop,
    this.date,
    this.minute,
    this.note,
  });

  final int? amountPaise;

  /// Null when the line named no method and no account: the form's default.
  final PayMethod? method;

  /// Null for the default account or card of [method], and for Cash.
  final String? accountId;
  final String? categoryId;

  /// Who was paid: the words after "to" as typed, or a shop named before,
  /// as it was saved.
  final String? shop;

  /// The day it was paid, at midnight, when the line says one ("on 24th
  /// November", "yesterday"); null for today, the form's default.
  final DateTime? date;

  /// Minutes after midnight, when the line says a time; see [paidWhen].
  final int? minute;

  /// The rest of the line, such as "Lunch".
  final String? note;

  @override
  bool operator ==(Object other) =>
      other is ExpenseCommand &&
      other.amountPaise == amountPaise &&
      other.method == method &&
      other.accountId == accountId &&
      other.categoryId == categoryId &&
      other.shop == shop &&
      other.date == date &&
      other.minute == minute &&
      other.note == note;

  @override
  int get hashCode => Object.hash(amountPaise, method, accountId, categoryId, shop, date, minute, note);

  @override
  String toString() =>
      'ExpenseCommand(amount: $amountPaise, method: $method, account: $accountId, category: $categoryId, '
      'shop: $shop, date: $date, minute: $minute, note: $note)';
}

/// Money lent to someone.
class LoanCommand extends Command {
  const LoanCommand({this.amountPaise, this.name, this.personId, this.about, this.accountId, this.date, this.minute});

  final int? amountPaise;

  /// The name as typed, or as saved when [personId] is someone in Lending.
  final String? name;
  final String? personId;

  /// What it was for, such as "Bike repair".
  final String? about;

  /// The bank account, or Cash's id when the line says cash; null for the
  /// default.
  final String? accountId;

  /// The day and the time, as in [ExpenseCommand].
  final DateTime? date;
  final int? minute;

  @override
  bool operator ==(Object other) =>
      other is LoanCommand &&
      other.amountPaise == amountPaise &&
      other.name == name &&
      other.personId == personId &&
      other.about == about &&
      other.accountId == accountId &&
      other.date == date &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(amountPaise, name, personId, about, accountId, date, minute);

  @override
  String toString() =>
      'LoanCommand(amount: $amountPaise, name: $name, person: $personId, about: $about, account: $accountId, '
      'date: $date, minute: $minute)';
}

/// Money a friend paid back. [personId] is null when nobody in Lending has
/// that name.
class RepaymentCommand extends Command {
  const RepaymentCommand({
    required this.name,
    required this.amountPaise,
    this.personId,
    this.accountId,
    this.date,
    this.minute,
  });

  final String name;
  final int amountPaise;
  final String? personId;

  /// The bank account it came into, or Cash's id; null for the default.
  final String? accountId;

  /// The day and the time, as in [ExpenseCommand].
  final DateTime? date;
  final int? minute;

  @override
  bool operator ==(Object other) =>
      other is RepaymentCommand &&
      other.name == name &&
      other.amountPaise == amountPaise &&
      other.personId == personId &&
      other.accountId == accountId &&
      other.date == date &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(name, amountPaise, personId, accountId, date, minute);

  @override
  String toString() =>
      'RepaymentCommand(name: $name, amount: $amountPaise, person: $personId, account: $accountId, '
      'date: $date, minute: $minute)';
}

class TaskCommand extends Command {
  const TaskCommand({required this.title, this.due, this.minute});

  final String title;

  /// The day it is due, at midnight; null for the form's default, today.
  final DateTime? due;

  /// Minutes after midnight; null for no time.
  final int? minute;

  @override
  bool operator ==(Object other) =>
      other is TaskCommand && other.title == title && other.due == due && other.minute == minute;

  @override
  int get hashCode => Object.hash(title, due, minute);

  @override
  String toString() => 'TaskCommand(title: $title, due: $due, minute: $minute)';
}

class NoteCommand extends Command {
  const NoteCommand(this.text);

  final String text;

  @override
  bool operator ==(Object other) => other is NoteCommand && other.text == text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'NoteCommand($text)';
}

// --- Questions (Phase 10, part 2) --------------------------------------------

/// A question answered in place from the owner's own data. It creates
/// nothing.
sealed class Question extends Command {
  const Question();
}

/// "who owes me", or one friend: "what does Arun owe".
class OwedQuestion extends Question {
  const OwedQuestion({this.personId, this.name});

  /// Someone in Lending; null for everyone.
  final String? personId;
  final String? name;

  @override
  bool operator ==(Object other) => other is OwedQuestion && other.personId == personId && other.name == name;

  @override
  int get hashCode => Object.hash(OwedQuestion, personId, name);

  @override
  String toString() => 'OwedQuestion(person: $personId)';
}

/// "next trip": the next ticket or planned trip.
class NextTripQuestion extends Question {
  const NextTripQuestion();

  @override
  bool operator ==(Object other) => other is NextTripQuestion;

  @override
  int get hashCode => (NextTripQuestion).hashCode;

  @override
  String toString() => 'NextTripQuestion()';
}

/// "how much did I spend on food this month", "spend on HDFC card in
/// October": spending from [from] up to [to] (end excluded), local days.
class SpendQuestion extends Question {
  const SpendQuestion({
    required this.from,
    required this.to,
    required this.period,
    this.categoryId,
    this.accountId,
    this.method,
  });

  final DateTime from;
  final DateTime to;

  /// How the answer names the period: "in November", "today", "this week".
  final String period;
  final String? categoryId;
  final String? accountId;
  final PayMethod? method;

  @override
  bool operator ==(Object other) =>
      other is SpendQuestion &&
      other.from == from &&
      other.to == to &&
      other.period == period &&
      other.categoryId == categoryId &&
      other.accountId == accountId &&
      other.method == method;

  @override
  int get hashCode => Object.hash(from, to, period, categoryId, accountId, method);

  @override
  String toString() =>
      'SpendQuestion($from to $to, $period, category: $categoryId, account: $accountId, method: $method)';
}

/// "tasks today".
class TasksTodayQuestion extends Question {
  const TasksTodayQuestion();

  @override
  bool operator ==(Object other) => other is TasksTodayQuestion;

  @override
  int get hashCode => (TasksTodayQuestion).hashCode;

  @override
  String toString() => 'TasksTodayQuestion()';
}

/// "screen time today".
class ScreenTimeQuestion extends Question {
  const ScreenTimeQuestion();

  @override
  bool operator ==(Object other) => other is ScreenTimeQuestion;

  @override
  int get hashCode => (ScreenTimeQuestion).hashCode;

  @override
  String toString() => 'ScreenTimeQuestion()';
}

/// The local summaries (mockup 12c): fixed templates filled from the
/// owner's data.
enum Summary {
  weekAhead,
  monthSoFar,
  lendingByPerson,

  /// "is there anything pending in review" (owner, 1 Jan 2027).
  toReview,

  /// "how many notes do I have" (owner, 1 Jan 2027).
  notes,
}

class SummaryQuestion extends Question {
  const SummaryQuestion(this.summary);

  final Summary summary;

  @override
  bool operator ==(Object other) => other is SummaryQuestion && other.summary == summary;

  @override
  int get hashCode => Object.hash(SummaryQuestion, summary);

  @override
  String toString() => 'SummaryQuestion($summary)';
}

// --- Text tools (Phase 10, part 3) ------------------------------------------

/// A tool for text copied in another app (proposal section 10, mockup 12d).
enum TextTool {
  countWords('Count words'),
  sortLines('Sort lines'),
  removeRepeats('Remove repeats'),
  numberedList('Numbered list'),
  bullets('Bulleted list'),
  tidySpacing('Tidy spacing'),
  upperCase('UPPER CASE'),
  lowerCase('lower case'),
  titleCase('Title Case'),
  pullAmounts('Pull amounts'),
  pullDates('Pull dates'),
  pullPhones('Pull phone numbers');

  const TextTool(this.label);

  /// Its name as the sheet shows it.
  final String label;
}

/// A text tool typed on the line, such as "sort lines". It works on the
/// copied text and saves nothing.
class ToolCommand extends Command {
  const ToolCommand(this.tool);

  final TextTool tool;

  @override
  bool operator ==(Object other) => other is ToolCommand && other.tool == tool;

  @override
  int get hashCode => tool.hashCode;

  @override
  String toString() => 'ToolCommand(${tool.name})';
}

/// Loopd's pages that can be opened by name.
enum LoopdPage {
  today('Today'),
  money('Money'),
  trends('Spending trends'),
  dues('Dues'),
  tickets('Tickets'),
  shows('Shows'),
  notes('Notes'),
  agenda('Agenda'),
  review('Review Inbox'),
  vault('Vault'),
  screenTime('Screen time'),
  more('More');

  const LoopdPage(this.label);

  final String label;
}

/// "open screen time": one of Loopd's pages, or with no [page] an app on the
/// phone called [name]. Not [sure], an app of that name comes first, as the
/// page was only guessed from what was heard. Nothing is saved.
class OpenCommand extends Command {
  const OpenCommand(this.name, this.page, {this.sure = true});

  final String name;
  final LoopdPage? page;
  final bool sure;

  @override
  bool operator ==(Object other) =>
      other is OpenCommand && other.name == name && other.page == page && other.sure == sure;

  @override
  int get hashCode => Object.hash(OpenCommand, name, page, sure);

  @override
  String toString() => 'OpenCommand($name, $page, sure: $sure)';
}

/// "Tatkal ticket podanum naalaiku", "book a bus to Salem on friday": a trip to
/// book, which Loopd plans and reminds about. Null for what was not said.
class TripCommand extends Command {
  const TripCommand({this.bus = false, this.tatkal = false, this.ac = false, this.from, this.to, this.day});

  /// False for a train.
  final bool bus;
  final bool tatkal;

  /// Only with [tatkal]: AC opens an hour before the other classes.
  final bool ac;
  final String? from;
  final String? to;

  /// The day of travel. Tatkal is booked the day before.
  final DateTime? day;

  @override
  bool operator ==(Object other) =>
      other is TripCommand &&
      other.bus == bus &&
      other.tatkal == tatkal &&
      other.ac == ac &&
      other.from == from &&
      other.to == to &&
      other.day == day;

  @override
  int get hashCode => Object.hash(TripCommand, bus, tatkal, ac, from, to, day);

  @override
  String toString() => 'TripCommand(bus: $bus, tatkal: $tatkal, ac: $ac, $from, $to, $day)';
}

/// "accept the card bill": one card waiting in the Review Inbox to accept or
/// delete, by its amount, its words, such as a shop or "ticket", or its
/// category. With none of them, any card is meant.
class ReviewCommand extends Command {
  const ReviewCommand({
    required this.accept,
    this.amountPaise,
    this.named = const [],
    this.categoryId,
    this.all = false,
  });

  /// False to delete it.
  final bool accept;
  final int? amountPaise;
  final List<String> named;
  final String? categoryId;

  /// "clear the review": every waiting card is deleted. Never with [accept].
  final bool all;

  @override
  bool operator ==(Object other) =>
      other is ReviewCommand &&
      other.accept == accept &&
      other.all == all &&
      other.amountPaise == amountPaise &&
      other.named.join(' ') == named.join(' ') &&
      other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(ReviewCommand, accept, amountPaise, named.join(' '), categoryId, all);

  @override
  String toString() => 'ReviewCommand(accept: $accept, $amountPaise, $named, $categoryId, all: $all)';
}

/// A card in the Review Inbox, as a [ReviewCommand] may name it.
class WaitingCard {
  const WaitingCard({required this.id, required this.words, this.amountPaise, this.categoryId});

  final String id;

  /// Its shop or person, its account, and what it is, such as "card bill".
  final String words;
  final int? amountPaise;
  final String? categoryId;
}

/// A few things to pick one from, such as "dosa or biryani" (Decide for me,
/// Phase 13). Nothing is saved.
class ChoiceCommand extends Command {
  const ChoiceCommand(this.choices);

  /// Two or more, each once, in the order typed.
  final List<String> choices;

  @override
  bool operator ==(Object other) => other is ChoiceCommand && other.choices.join('\n') == choices.join('\n');

  @override
  int get hashCode => Object.hashAll(choices);

  @override
  String toString() => 'ChoiceCommand($choices)';
}
