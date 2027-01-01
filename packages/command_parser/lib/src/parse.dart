/// The capture line's rules (proposal section 10): the type from the first
/// word, the amount, the category from everyday words and shops named
/// before, the account from the owner's banks, nicknames and last digits,
/// and the method. Plain pattern matching, no language model.
library;

import 'keywords.dart';
import 'model.dart';
import 'tools.dart';
import 'when.dart';

part 'ask.dart';
part 'choose.dart';
part 'open.dart';
part 'review.dart';
part 'tamil.dart';
part 'trip.dart';

/// The id Cash has in the ledger: a loan or repayment typed with "cash".
const cashAccountId = 'cash';

/// Reads [line] into a draft or a [Question], or null when it is neither:
/// a question this part can't answer, or words with no amount and no type.
Command? parseCommand(String line, CommandWords words, {required DateTime now}) {
  final typed = line.trim();
  final said = _fromTamil(_corrected(typed), words);
  if (said == null || said.isEmpty) return null;
  // "notes open pannu" and "notes count" are about the notes, not one of them.
  if (RegExp(r'^notes?\b', caseSensitive: false).hasMatch(typed)) {
    if (_openEnd.hasMatch(typed) && _words(typed).length <= 4) return _open(typed);
    if (RegExp(r'^notes? count$', caseSensitive: false).hasMatch(typed)) return const SummaryQuestion(Summary.notes);
  }
  final note = RegExp(r'^notes?\b\s*[:\-]?\s*', caseSensitive: false);
  if (note.firstMatch(typed) case final start?) return NoteCommand(typed.substring(start.end).trim());
  if (note.firstMatch(said) case final start?) return NoteCommand(said.substring(start.end).trim());
  final text = said;

  final l = _Line(text);
  if (l.length == 0) return null;
  // Each kind reads its own copy, so words one tried are free for the next.
  // A task comes first: "task check screen time" makes a task.
  if (_task(_Line(text), now) case final task?) return task;
  if (_trip(text, now) case final trip?) return trip;
  if (_review(text, words) case final review?) return review;
  if (_open(text) case final open?) return open;
  if (toolOf(text) case final tool?) return ToolCommand(tool);
  if (_question(_Line(text), words, now) case final question?) return question;
  // "pick" or "should I" says it is a choice, whatever else is in it.
  final asked = _choiceStart.hasMatch(text);
  if (asked) return _choices(text);
  if (_questionWords.contains(l.low[0])) return null;
  if (text.endsWith('?')) return _choices(text);
  // Money first: "spent 250 on tea or coffee" is an expense.
  return _loan(_lentTo(text, words), words, now) ??
      _repayment(_Line(text), words, now) ??
      _expense(_Line(text), words, now) ??
      _choices(text);
}

/// [line] with [more] said after it, for what [line] leaves out: the reason of
/// a loan, [joint] "for", or who it was for, "to". A whole entry, a question
/// or anything else that stands by itself takes the place of [line].
String addToLine(String line, String more, String joint, CommandWords words, {required DateTime now}) {
  final alone = parseCommand(more, words, now: now);
  final whole = switch (alone) {
    null || ChoiceCommand() => false,
    ExpenseCommand(:final categoryId, :final note, :final shop) => (categoryId ?? note ?? shop) != null,
    _ => true,
  };
  if (whole) return more;
  final before = _fromTamil(_corrected(line.trim()), words) ?? line;
  final after = _tamilLetter.hasMatch(more) ? _Tamil(more, words).phrase : more.trim();
  final lead = RegExp('^$joint\\s+', caseSensitive: false);
  final end = RegExp('\\s+$joint\$', caseSensitive: false);
  return [before.replaceFirst(end, ''), joint, after.replaceFirst(lead, '')].where((part) => part.isNotEmpty).join(' ');
}

/// The line as it was meant: speech writes "9:00 a.m.", and in "paid 250 for
/// tea sorry 350" the amount is 350. "I" before what was done says nothing, and
/// "lent" is often heard as "length" or "learnt" (owner's voice, 1 Jan 2027).
String _corrected(String line) => line
    .replaceAllMapped(RegExp(r'(?<![a-z])([ap])\.\s?m\b\.?', caseSensitive: false), (m) => '${m[1]!.toLowerCase()}m')
    .replaceFirstMapped(
      RegExp(
        r'(?<![\w:/.,])((?:₹|rs\.? ?)?\d[\d,.]*)(?![\w:/])(.*?)\s(?:sorry|சாரி|ஸாரி)\s+((?:₹|rs\.? ?)?\d[\d,.]*)(?![\w:/])',
        caseSensitive: false,
      ),
      (m) => '${m[3]}${m[2]}',
    )
    .replaceFirst(_iDid, '')
    .replaceFirst(_heardAsLent, 'lent');

final _iDid = RegExp(
  "^i(?:['’]ve| have)?\\s+(?=(?:${{..._lendVerbs, ..._spendVerbs, ..._gotVerbs}.join('|')}|$_likeLent)\\b)",
  caseSensitive: false,
);
const _likeLent = 'length|learnt|learned|learn|land|len|lint|island(?: and)?';

/// Only with an amount, and "to" or "for", after it, as in "learnt 500 to
/// Arun". "Island" is "I lent".
final _heardAsLent = RegExp('^(?:$_likeLent)(?=\\s.*\\d)(?=.*\\s(?:to|for)\\s)', caseSensitive: false);

const _questionWords = {'how', 'what', 'who', 'whom', 'when', 'where', 'which', 'why', 'show'};

// --- Tasks ------------------------------------------------------------------

const _taskStarts = [
  ['remind', 'me', 'to'],
  ['reminder', 'to'],
  ['remind', 'me'],
  ['to', 'do'],
  ['remind'],
  ['reminder'],
  ['task'],
  ['todo'],
  ['to-do'],
];

TaskCommand? _task(_Line l, DateTime now) {
  final start = _taskStarts.where(l.startsWith).firstOrNull;
  if (start == null) return null;
  l.useRange(0, start.length);
  DateTime? due;
  int? minute;
  for (var i = start.length; i < l.length; i++) {
    if (l.used.contains(i)) continue;
    final day = due == null ? dayAt(l.low, i, now) : null;
    final time = day == null && minute == null ? timeAt(l.low, i) : null;
    if (day == null && time == null) continue;
    final used = day?.used ?? time!.used;
    if (i > start.length && const {'on', 'at', 'by', 'before', 'from'}.contains(l.low[i - 1])) l.use(i - 1);
    l.useRange(i, i + used);
    due = day?.day ?? due;
    minute = time?.minute ?? minute;
    i += used - 1;
  }
  if (minute != null && due == null) {
    // A time alone is today's, or tomorrow's once it has passed.
    final today = DateTime(now.year, now.month, now.day);
    due = minute > now.hour * 60 + now.minute ? today : DateTime(today.year, today.month, today.day + 1);
  }
  return TaskCommand(
    title: _sentence(l.rest(trim: const {'to', 'and'})),
    due: due,
    minute: minute,
  );
}

/// "Aage 500 to Arun": the verb was heard as a word that means nothing here,
/// and the money went to someone in Lending, so it was lent.
_Line _lentTo(String text, CommandWords words) {
  final l = _Line(text);
  final first = l.low[0];
  if (l.length < 4 || _amountOf(first) != null || _amountOf(l.low[1]) == null) return l;
  if ({..._lendVerbs, ..._spendVerbs, ..._gotVerbs, ..._filler}.contains(first) || isEverydayWord(first)) return l;
  final named = [...words.categories.map((one) => one.name), ...words.shops.keys];
  if (named.any((name) => _words(name).contains(first))) return l;
  final to = l.indexOf('to');
  if (to == null || _knownPerson(_Line(text), words, from: to + 1, onlyAt: true) == null) return l;
  return _Line(text.replaceFirst(RegExp(r'^\S+'), 'lent'));
}

// --- Lending ----------------------------------------------------------------

const _lendVerbs = {'lent', 'lend', 'loaned', 'loan', 'gave', 'give', 'given'};
const _backVerbs = {'paid', 'gave', 'returned', 'sent', 'repaid', 'transferred', 'gpayed', 'paying'};
const _gotVerbs = {'got', 'received', 'recd', 'recieved', 'collected'};

LoanCommand? _loan(_Line l, CommandWords words, DateTime now) {
  if (!_lendVerbs.contains(l.low[0])) return null;
  l.use(0);
  final date = _paidOn(l, now);
  final minute = _paidAt(l);
  final account = _moneyInAccount(l, words);
  final amount = _amount(l, words);
  final known = _knownPerson(l, words, from: 1);
  String? name = known?.name;
  if (name == null) {
    final to = l.indexOf('to', from: 1);
    // "lent 250 Ravi": the "to" is often not heard.
    var next = 1;
    while (next < l.length && !l.isFree(next)) {
      next++;
    }
    final at = to != null && to + 1 < l.length ? to + 1 : (next < l.length ? next : null);
    if (at != null && l.isFree(at) && _amountOf(l.low[at]) == null && !_filler.contains(l.low[at])) {
      l.use(at);
      if (to != null) l.use(to);
      name = _capital(l.raw[at]);
    }
  } else {
    final to = l.indexOf('to', from: 1);
    if (to != null && l.used.contains(to + 1)) l.use(to);
  }
  final forAt = l.indexOf('for', from: 1);
  String? about;
  if (forAt != null) {
    l.use(forAt);
    about = _sentence(l.rest(from: forAt + 1));
  }
  return LoanCommand(
    amountPaise: amount,
    name: name,
    personId: known?.id,
    about: about == null || about.isEmpty ? null : about,
    accountId: account,
    date: _past(date, now),
    minute: minute,
  );
}

RepaymentCommand? _repayment(_Line l, CommandWords words, DateTime now) {
  // "got 2000 from Arun", "received 450 back from Divya".
  if (_gotVerbs.contains(l.low[0])) {
    final from = l.indexOf('from', from: 1);
    if (from == null || from + 1 >= l.length) return null;
    l.use(0);
    l.use(from);
    final date = _paidOn(l, now);
    final minute = _paidAt(l);
    final account = _moneyInAccount(l, words);
    final amount = _amount(l, words);
    if (amount == null) return null;
    final known = _knownPerson(l, words, from: from + 1);
    return RepaymentCommand(
      name: known?.name ?? _capital(l.raw[from + 1]),
      amountPaise: amount,
      personId: known?.id,
      accountId: account,
      date: _past(date, now),
      minute: minute,
    );
  }
  // "Arun paid 2000", "Arun paid back 550", "Divya returned 700".
  final known = _knownPerson(l, words, from: 0, onlyAt: true);
  final after = known == null ? 1 : l.used.length;
  if (after >= l.length || !_backVerbs.contains(l.low[after])) return null;
  if (known == null) {
    // Someone not in Lending: only a name that is not an everyday word.
    final first = l.low[0];
    if (_amountOf(first) != null ||
        _filler.contains(first) ||
        isEverydayWord(first) ||
        words.shops.containsKey(first)) {
      return null;
    }
  }
  l.useRange(0, after + 1);
  for (final word in const ['back', 'me']) {
    if (l.indexOf(word, from: after + 1) case final at?) l.use(at);
  }
  final date = _paidOn(l, now);
  final minute = _paidAt(l);
  final account = _moneyInAccount(l, words);
  final amount = _amount(l, words);
  if (amount == null) return null;
  return RepaymentCommand(
    name: known?.name ?? _capital(l.raw[0]),
    amountPaise: amount,
    personId: known?.id,
    accountId: account,
    date: _past(date, now),
    minute: minute,
  );
}

/// Someone in Lending named in the line, by their whole name or first name.
KnownPerson? _knownPerson(_Line l, CommandWords words, {required int from, bool onlyAt = false}) {
  for (final person in words.people) {
    final full = _words(person.name);
    if (full.isEmpty) continue;
    for (final phrase in [
      full,
      if (full.length > 1) [full.first],
    ]) {
      final at = onlyAt ? (l.hasPhraseAt(phrase, from) ? from : null) : l.findPhrase(phrase, from: from);
      if (at != null) {
        l.useRange(at, at + phrase.length);
        return person;
      }
    }
  }
  return null;
}

/// The bank account or Cash money went out of or came into: Cash's id, a
/// bank account's id, or null for the default.
String? _moneyInAccount(_Line l, CommandWords words) {
  if (l.indexOf('cash') case final at?) {
    l.use(at);
    if (at > 0 && const {'in', 'by', 'as', 'via'}.contains(l.low[at - 1])) l.use(at - 1);
    return cashAccountId;
  }
  final banks = words.accounts.where((account) => account.type == AccountType.bank).toList();
  final found = _findAccount(l, banks, prefer: AccountType.bank);
  if (found != null && found.at > 0 && const {'in', 'into', 'to', 'from', 'via'}.contains(l.low[found.at - 1])) {
    l.use(found.at - 1);
  }
  if (l.indexOf('upi') case final at?) l.use(at);
  return found?.account.id;
}

// --- Expenses ---------------------------------------------------------------

const _spendVerbs = {'spent', 'spend', 'paid', 'pay', 'bought', 'buy', 'expense', 'purchased'};

ExpenseCommand? _expense(_Line l, CommandWords words, DateTime now) {
  if (_spendVerbs.contains(l.low[0])) l.use(0);
  // The day and who was paid come out first, so "24" in "on 24 nov" is not
  // the amount and "to Swiggy" is not an account.
  final date = _paidOn(l, now);
  final minute = _paidAt(l);
  final payee = _payee(l);
  final saidMethod = _method(l);
  final candidates = switch (saidMethod) {
    PayMethod.cash => const <KnownAccount>[],
    PayMethod.card => words.accounts.where((account) => account.type == AccountType.card).toList(),
    PayMethod.upi => words.accounts.where((account) => account.type == AccountType.bank).toList(),
    null => words.accounts,
  };
  final found = _findAccount(l, candidates, prefer: saidMethod == PayMethod.card ? AccountType.card : AccountType.bank);
  final amount = _amount(l, words);
  if (amount == null) return null;
  if (found != null &&
      found.at > 0 &&
      const {'from', 'on', 'with', 'via', 'using', 'by'}.contains(l.low[found.at - 1])) {
    l.use(found.at - 1);
  }
  final method =
      saidMethod ??
      switch (found?.account.type) {
        AccountType.card => PayMethod.card,
        AccountType.bank => PayMethod.upi,
        null => null,
      };
  final shop = payee == null ? _shop(l, words) : null;
  final categoryId =
      (payee == null ? null : _payeeCategory(payee, words)) ??
      shop?.categoryId ??
      _categoryByName(l, words) ??
      _categoryByKeyword(l, words);
  final note = _sentence(l.rest());
  return ExpenseCommand(
    amountPaise: amount,
    method: method,
    accountId: method == PayMethod.cash ? null : found?.account.id,
    categoryId: categoryId,
    shop: payee ?? shop?.name,
    date: _past(date, now),
    minute: minute,
    // "spent 305 on Swiggy to Swiggy" says the shop twice.
    note: note.isEmpty || note.toLowerCase() == payee?.toLowerCase() ? null : note,
  );
}

/// The day the line says it was paid: "on 24th November", "24/11",
/// "yesterday". Null when it says none.
DateTime? _paidOn(_Line l, DateTime now) {
  for (var i = 0; i < l.length; i++) {
    if (l.used.contains(i)) continue;
    final found = pastDayAt(l.low, i, now);
    if (found == null || [for (var j = i; j < i + found.used; j++) l.used.contains(j)].contains(true)) continue;
    l.useRange(i, i + found.used);
    if (i > 0 && const {'on', 'dated', 'date'}.contains(l.low[i - 1])) l.use(i - 1);
    return found.day;
  }
  return null;
}

/// [day], or null for today, the forms' default.
DateTime? _past(DateTime? day, DateTime now) => day == DateTime(now.year, now.month, now.day) ? null : day;

/// The time it was paid, when the line says one: "at 6 pm", "18:30".
int? _paidAt(_Line l) {
  for (var i = 1; i < l.length; i++) {
    final found = timeAt(l.low, i);
    if (found == null || [for (var j = i; j < i + found.used; j++) l.used.contains(j)].contains(true)) continue;
    l.useRange(i, i + found.used);
    if (const {'at', 'by'}.contains(l.low[i - 1])) l.use(i - 1);
    return found.minute;
  }
  return null;
}

/// Who was paid: the words after "to", up to the next word that starts
/// another part ("on", "from", "via"…), as typed. "to" with nothing after
/// it is left alone.
String? _payee(_Line l) {
  const ends = {'on', 'from', 'via', 'using', 'with', 'by', 'for', 'through', 'in', 'to'};
  for (var i = 1; i < l.length; i++) {
    if (l.used.contains(i) || l.low[i] != 'to') continue;
    var end = i + 1;
    while (end < l.length && !l.used.contains(end) && !ends.contains(l.low[end])) {
      end++;
    }
    if (end == i + 1) continue;
    l.useRange(i, end);
    return l.raw.sublist(i + 1, end).join(' ');
  }
  return null;
}

/// The category for who was paid: the one used last time for that shop,
/// else from its everyday words ("Swiggy" is Food).
String? _payeeCategory(String payee, CommandWords words) {
  final low = payee.toLowerCase();
  for (final MapEntry(key: shop, value: categoryId) in words.shops.entries) {
    if (shop.toLowerCase() == low) return categoryId;
  }
  final parts = _words(payee);
  for (var i = 0; i < parts.length; i++) {
    final name = categoryNameFor(parts[i], i + 1 < parts.length ? parts[i + 1] : null);
    if (name == null) continue;
    final category = words.categories.where((category) => category.name.toLowerCase() == name).firstOrNull;
    if (category != null) return category.id;
  }
  return null;
}

PayMethod? _method(_Line l) {
  PayMethod? method;
  void take(int at, int count, PayMethod said) {
    l.useRange(at, at + count);
    method ??= said;
  }

  for (var i = 0; i < l.length; i++) {
    if (l.used.contains(i)) continue;
    final word = l.low[i];
    final next = i + 1 < l.length ? l.low[i + 1] : '';
    if ((word == 'credit' || word == 'debit') && next == 'card') {
      take(i, 2, word == 'credit' ? PayMethod.card : PayMethod.upi);
    } else if (const {'upi', 'gpay', 'googlepay', 'phonepe', 'paytm', 'bhim'}.contains(word)) {
      take(i, 1, PayMethod.upi);
    } else if (word == 'cash') {
      take(i, 1, PayMethod.cash);
    } else if (word == 'card' || word == 'cc') {
      take(i, 1, PayMethod.card);
    } else {
      continue;
    }
    if (i > 0 && const {'by', 'via', 'with', 'using', 'in', 'on', 'through'}.contains(l.low[i - 1])) l.use(i - 1);
  }
  return method;
}

({String name, String categoryId})? _shop(_Line l, CommandWords words) {
  final shops = words.shops.entries.toList()..sort((a, b) => b.key.length.compareTo(a.key.length));
  for (final MapEntry(key: key, value: categoryId) in shops) {
    final phrase = _words(key);
    if (phrase.isEmpty) continue;
    if (l.findPhrase(phrase) case final at?) {
      final name = l.raw.sublist(at, at + phrase.length).join(' ');
      l.useRange(at, at + phrase.length);
      return (name: name, categoryId: categoryId);
    }
  }
  return null;
}

String? _categoryByName(_Line l, CommandWords words) {
  for (final category in words.categories) {
    final phrase = _words(category.name);
    if (phrase.isEmpty) continue;
    if (l.findPhrase(phrase) case final at?) {
      l.useRange(at, at + phrase.length);
      return category.id;
    }
  }
  return null;
}

/// Everyday words of the default categories. They stay in the note, as they
/// say what it was ("Lunch").
String? _categoryByKeyword(_Line l, CommandWords words) {
  for (var i = 0; i < l.length; i++) {
    if (l.used.contains(i)) continue;
    final name = categoryNameFor(l.low[i], i + 1 < l.length ? l.low[i + 1] : null);
    if (name == null) continue;
    final category = words.categories.where((category) => category.name.toLowerCase() == name).firstOrNull;
    if (category != null) return category.id;
  }
  return null;
}

// --- Accounts and amounts ---------------------------------------------------

const _generic = {
  'bank', 'card', 'credit', 'debit', 'savings', 'saving', 'salary', 'account', 'acct', 'acc', 'primary', //
  'main', 'my', 'of', 'the', 'and', 'ltd', 'limited', 'co', 'a/c',
};

/// The account the line names, from [accounts]: by its last digits, its
/// nickname or its bank. When two fit as well, [prefer]'s type wins, then
/// the default.
({KnownAccount account, int at})? _findAccount(_Line l, List<KnownAccount> accounts, {required AccountType prefer}) {
  ({KnownAccount account, int at, int score, List<int> used})? best;
  final numbers = [
    for (var i = 0; i < l.length; i++)
      if (!l.used.contains(i) && _amountOf(l.low[i]) != null) i,
  ];
  for (final account in accounts) {
    final hits = <({int at, int score, int length})>[];
    final digits = account.digits;
    // Digits are the account's only when another number is the amount.
    if (digits != null && numbers.length > 1) {
      for (final i in numbers) {
        if (l.low[i] == digits) hits.add((at: i, score: 3, length: 1));
      }
    }
    final nick = _words(account.nickname).where((word) => !_generic.contains(word)).toList();
    if (nick.isNotEmpty) {
      var at = l.findPhrase(nick);
      // "for emergency" is the reason, also with an account of that name
      // (owner, 1 Jan 2027).
      while (at != null && at > 0 && l.low[at - 1] == 'for') {
        at = l.findPhrase(nick, from: at + 1);
      }
      if (at != null) hits.add((at: at, score: 2, length: nick.length));
    }
    for (final word in _bankWords(account.bankName)) {
      if (l.findPhrase([word]) case final at?) {
        hits.add((at: at, score: 1, length: 1));
        break;
      }
    }
    if (hits.isEmpty) continue;
    hits.sort((a, b) => b.score.compareTo(a.score));
    final top = hits.first;
    final candidate = (
      account: account,
      at: top.at,
      score: top.score,
      used: [
        for (final hit in hits)
          for (var i = hit.at; i < hit.at + hit.length; i++) i,
      ],
    );
    final current = best;
    if (current == null || _better(candidate, current, prefer)) best = candidate;
  }
  final chosen = best;
  if (chosen == null) return null;
  chosen.used.forEach(l.use);
  return (account: chosen.account, at: chosen.at);
}

bool _better(
  ({KnownAccount account, int at, int score, List<int> used}) a,
  ({KnownAccount account, int at, int score, List<int> used}) b,
  AccountType prefer,
) {
  if (a.score != b.score) return a.score > b.score;
  if (a.used.length != b.used.length) return a.used.length > b.used.length;
  final aType = a.account.type == prefer;
  if (aType != (b.account.type == prefer)) return aType;
  return a.account.isDefault && !b.account.isDefault;
}

/// A bank's name as it is typed: "HDFC Bank" is "hdfc"; "State Bank of
/// India" is "state", "sbi" or "sboi"; "Bank of Baroda" is "baroda" or "bob".
List<String> _bankWords(String? bankName) {
  final all = _words(bankName ?? '');
  if (all.isEmpty) return const [];
  final named = all.where((word) => !_generic.contains(word)).toList();
  return {
    if (named.isNotEmpty) named.first,
    if (all.length > 2) all.where((word) => word != 'of' && word != 'and').map((word) => word[0]).join(),
    if (all.length > 2) all.map((word) => word[0]).join(),
  }.toList();
}

/// The first amount still free in the line, in paise.
int? _amount(_Line l, CommandWords words) {
  for (var i = 0; i < l.length; i++) {
    if (l.used.contains(i)) continue;
    final paise = _amountOf(l.low[i]);
    if (paise == null || paise == 0) continue;
    l.use(i);
    if (i > 0 && const {'rs', '₹', 'inr'}.contains(l.low[i - 1])) l.use(i - 1);
    if (i + 1 < l.length && const {'rs', 'rupees', 'rupee', '₹', 'inr', '/-'}.contains(l.low[i + 1])) l.use(i + 1);
    return paise;
  }
  return null;
}

/// "250", "₹250", "rs250", "1,200", "40.50", "2k", "2.5k" as paise.
int? _amountOf(String word) {
  final match = RegExp(r'^(?:₹|rs\.?|inr)?(\d{1,3}(?:,\d{2,3})+|\d{1,9})(?:\.(\d{1,2}))?(k)?(?:/-|rs)?$')
      .firstMatch(word);
  if (match == null) return null;
  final rupees = int.parse(match.group(1)!.replaceAll(',', ''));
  final paise = int.parse((match.group(2) ?? '').padRight(2, '0'));
  final total = (rupees * 100 + paise) * (match.group(3) == null ? 1 : 1000);
  return total > 0 && total < 100000000000 ? total : null;
}

// --- Words ------------------------------------------------------------------

const _filler = {
  'on', 'at', 'for', 'to', 'from', 'with', 'via', 'by', 'using', 'in', 'of', 'the', 'a', 'an', 'my', 'and', //
  'rs', '₹', 'rupees', 'inr', 'through', 'today',
};

List<String> _words(String text) =>
    text.toLowerCase().split(RegExp(r'\s+')).map(_trimWord).where((word) => word.isNotEmpty).toList();

String _trimWord(String word) => word.replaceAll(RegExp(r'^[,.!?;:"()\[\]]+|[,!?;:"()\[\]]+$|(?<!\d)\.+$'), '');

String _capital(String word) => word.isEmpty ? word : word[0].toUpperCase() + word.substring(1);

/// Words joined as a sentence, the first letter in capitals.
String _sentence(List<String> words) => _capital(words.join(' '));

/// One line split into words, with the ones the rules have used.
class _Line {
  _Line(String text) {
    for (final word in text.split(RegExp(r'\s+'))) {
      final trimmed = _trimWord(word);
      if (trimmed.isEmpty) continue;
      raw.add(trimmed);
      low.add(trimmed.toLowerCase());
    }
  }

  final raw = <String>[];
  final low = <String>[];
  final used = <int>{};

  int get length => low.length;

  bool isFree(int i) => i < length && !used.contains(i);
  void use(int i) => used.add(i);
  void useRange(int from, int to) {
    for (var i = from; i < to && i < length; i++) {
      used.add(i);
    }
  }

  bool startsWith(List<String> words) => hasPhraseAt(words, 0);

  bool hasPhraseAt(List<String> words, int at) {
    if (at + words.length > length) return false;
    for (var i = 0; i < words.length; i++) {
      if (used.contains(at + i) || low[at + i] != words[i]) return false;
    }
    return true;
  }

  int? findPhrase(List<String> words, {int from = 0}) {
    for (var at = from; at + words.length <= length; at++) {
      if (hasPhraseAt(words, at)) return at;
    }
    return null;
  }

  int? indexOf(String word, {int from = 0}) {
    for (var i = from; i < length; i++) {
      if (!used.contains(i) && low[i] == word) return i;
    }
    return null;
  }

  /// The words not used, from [from], with [trim] words (and filler) taken
  /// off both ends.
  List<String> rest({int from = 0, Set<String> trim = const {}}) {
    final words = [
      for (var i = from; i < length; i++)
        if (!used.contains(i)) (raw[i], low[i]),
    ];
    bool edge((String, String) word) => _filler.contains(word.$2) || trim.contains(word.$2);
    while (words.isNotEmpty && edge(words.first)) {
      words.removeAt(0);
    }
    while (words.isNotEmpty && edge(words.last)) {
      words.removeLast();
    }
    return [for (final (raw, _) in words) raw];
  }
}
