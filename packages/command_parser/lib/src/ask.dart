part of 'parse.dart';

// Questions (proposal section 10, "What it does"): answered in place, they
// create nothing. A line with an amount is never a question.

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', //
  'November', 'December',
];

/// The question [l] asks, or null when it asks none this part knows.
Question? _question(_Line l, CommandWords words, DateTime now) {
  if (_hasAmount(l)) return null;
  final joined = l.low.join(' ');
  bool has(Set<String> any) => l.low.any(any.contains);

  if (RegExp(r'^(my |the |your )?week( ahead)?$').hasMatch(joined) ||
      joined.contains('week ahead') ||
      joined.contains('coming up')) {
    return const SummaryQuestion(Summary.weekAhead);
  }
  if (RegExp(r'^(my |the |this )?month( so far)?$').hasMatch(joined) || joined.contains('month so far')) {
    return const SummaryQuestion(Summary.monthSoFar);
  }
  if (RegExp(r'^(lending|loans|lent)( by (person|friend|people))?$').hasMatch(joined) ||
      joined.contains('lending by person')) {
    return const SummaryQuestion(Summary.lendingByPerson);
  }
  if (has(const {'owe', 'owes', 'owed', 'owing'})) {
    final person = _knownPerson(l, words, from: 0);
    return OwedQuestion(personId: person?.id, name: person?.name);
  }
  if (joined.contains('screen time') || has(const {'screentime', 'screen-time'})) return const ScreenTimeQuestion();
  if (has(const {'tasks', 'task', 'todo', 'todos'}) || joined.contains('to do') || joined.contains('due today')) {
    return const TasksTodayQuestion();
  }
  if (has(const {'trip', 'trips', 'train', 'bus', 'journey', 'travel', 'ticket', 'tickets'}) &&
      has(const {'next', 'when', 'upcoming', 'my', 'coming'})) {
    return const NextTripQuestion();
  }
  if (has(const {'notes', 'note'}) &&
      has(const {'many', 'much', 'count', 'any', 'evlo', 'evalo', 'iruku', 'irukku', 'iruka', 'irukka'})) {
    return const SummaryQuestion(Summary.notes);
  }
  if (has(const {'pending', 'waiting'}) ||
      RegExp(r'^(my |the )?reviews?( inbox)?$').hasMatch(joined) ||
      has(const {'review', 'confirm'}) && has(const {'anything', 'any', 'what', 'whats', 'what\'s', 'many', 'left'})) {
    return const SummaryQuestion(Summary.toReview);
  }
  if (has(const {'spend', 'spent', 'spending', 'spends', 'expense', 'expenses'})) return _spend(l, words, now);
  return null;
}

SpendQuestion _spend(_Line l, CommandWords words, DateTime now) {
  final period = _period(l, now);
  final method = _method(l);
  final candidates = switch (method) {
    PayMethod.cash => const <KnownAccount>[],
    PayMethod.card => words.accounts.where((account) => account.type == AccountType.card).toList(),
    PayMethod.upi => words.accounts.where((account) => account.type == AccountType.bank).toList(),
    null => words.accounts,
  };
  final account = _findAccount(l, candidates, prefer: method == PayMethod.card ? AccountType.card : AccountType.bank);
  final categoryId = _categoryByName(l, words) ?? _categoryByKeyword(l, words);
  return SpendQuestion(
    from: period.from,
    to: period.to,
    period: period.name,
    categoryId: categoryId,
    accountId: account?.account.id,
    // A named account says the method already.
    method: account == null ? method : null,
  );
}

/// The period a spending question asks about; this month when it says none.
({DateTime from, DateTime to, String name}) _period(_Line l, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime day(int offset) => DateTime(today.year, today.month, today.day + offset);
  ({DateTime from, DateTime to, String name}) month(int year, int month) => (
    from: DateTime(year, month),
    to: DateTime(year, month + 1),
    name: 'in ${_monthNames[month - 1]}${year == now.year ? '' : ' $year'}',
  );
  final monday = day(-(today.weekday - DateTime.monday));

  for (var i = 0; i < l.length; i++) {
    final word = l.low[i];
    final next = i + 1 < l.length ? l.low[i + 1] : '';
    void use(int count) =>
        l.useRange(i > 0 && const {'in', 'for', 'during', 'of'}.contains(l.low[i - 1]) ? i - 1 : i, i + count);
    switch ((word, next)) {
      case ('today', _):
        use(1);
        return (from: today, to: day(1), name: 'today');
      case ('yesterday', _):
        use(1);
        return (from: day(-1), to: today, name: 'yesterday');
      case ('this', 'week'):
        use(2);
        return (from: monday, to: day(1), name: 'this week');
      case ('last', 'week'):
        use(2);
        return (from: DateTime(monday.year, monday.month, monday.day - 7), to: monday, name: 'last week');
      case ('last', 'month'):
        use(2);
        return month(now.month == 1 ? now.year - 1 : now.year, now.month == 1 ? 12 : now.month - 1);
      case ('this', 'month'):
        use(2);
        return month(now.year, now.month);
      case ('this', 'year'):
        use(2);
        return (from: DateTime(now.year), to: day(1), name: 'this year');
    }
    if (monthNumber(word) case final number?) {
      final year = int.tryParse(next);
      final said = year != null && year >= 2000 && year < 2100 ? year : null;
      use(said == null ? 1 : 2);
      // A month without a year is the last one, this month included.
      return month(said ?? (number > now.month ? now.year - 1 : now.year), number);
    }
  }
  return month(now.year, now.month);
}

/// Whether a word is an amount; a year after a month ("October 2026") is
/// not.
bool _hasAmount(_Line l) {
  for (var i = 0; i < l.length; i++) {
    if (_amountOf(l.low[i]) == null) continue;
    final year = int.tryParse(l.low[i]);
    if (year != null && year >= 2000 && year < 2100 && i > 0 && monthNumber(l.low[i - 1]) != null) continue;
    return true;
  }
  return false;
}
