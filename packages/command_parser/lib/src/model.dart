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

class ExpenseCommand extends Command {
  const ExpenseCommand({this.amountPaise, this.method, this.accountId, this.categoryId, this.shop, this.note});

  final int? amountPaise;

  /// Null when the line named no method and no account: the form's default.
  final PayMethod? method;

  /// Null for the default account or card of [method], and for Cash.
  final String? accountId;
  final String? categoryId;

  /// A shop named before, as it was saved.
  final String? shop;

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
      other.note == note;

  @override
  int get hashCode => Object.hash(amountPaise, method, accountId, categoryId, shop, note);

  @override
  String toString() =>
      'ExpenseCommand(amount: $amountPaise, method: $method, account: $accountId, category: $categoryId, '
      'shop: $shop, note: $note)';
}

/// Money lent to someone.
class LoanCommand extends Command {
  const LoanCommand({this.amountPaise, this.name, this.personId, this.about, this.accountId});

  final int? amountPaise;

  /// The name as typed, or as saved when [personId] is someone in Lending.
  final String? name;
  final String? personId;

  /// What it was for, such as "Bike repair".
  final String? about;

  /// The bank account, or Cash's id when the line says cash; null for the
  /// default.
  final String? accountId;

  @override
  bool operator ==(Object other) =>
      other is LoanCommand &&
      other.amountPaise == amountPaise &&
      other.name == name &&
      other.personId == personId &&
      other.about == about &&
      other.accountId == accountId;

  @override
  int get hashCode => Object.hash(amountPaise, name, personId, about, accountId);

  @override
  String toString() =>
      'LoanCommand(amount: $amountPaise, name: $name, person: $personId, about: $about, account: $accountId)';
}

/// Money a friend paid back. [personId] is null when nobody in Lending has
/// that name.
class RepaymentCommand extends Command {
  const RepaymentCommand({required this.name, required this.amountPaise, this.personId, this.accountId});

  final String name;
  final int amountPaise;
  final String? personId;

  /// The bank account it came into, or Cash's id; null for the default.
  final String? accountId;

  @override
  bool operator ==(Object other) =>
      other is RepaymentCommand &&
      other.name == name &&
      other.amountPaise == amountPaise &&
      other.personId == personId &&
      other.accountId == accountId;

  @override
  int get hashCode => Object.hash(name, amountPaise, personId, accountId);

  @override
  String toString() => 'RepaymentCommand(name: $name, amount: $amountPaise, person: $personId, account: $accountId)';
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
