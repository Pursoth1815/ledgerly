part of 'parse.dart';

// "accept the card bill", "ரிவ்யூல card bill accept பண்ணிடு" (owner, 1 Jan
// 2027): one card waiting in the Review Inbox, named by its amount, its shop or
// what it is. The words are those the owner's phone wrote for 30 such lines
// said by a computer's voice.

const _accepts = {
  'accept',
  'accepted',
  'accepting',
  'except',
  'excepted',
  'approve',
  'approved',
  'approves',
  'confirm',
};
const _deletes = {'delete', 'deleted', 'reject', 'rejected', 'dismiss', 'dismissed'};

/// These also start an expense or end a line, so they count only when it is
/// clear that a waiting card is meant.
const _softly = {'save': true, 'ok': true, 'okay': true, 'remove': false};

/// They point at one card, not at all of them.
const _oneCard = {'this', 'that', 'one', 'last', 'latest', 'first', 'new'};

const _pannu = {'pannu', 'panu', 'pannunga', 'pan', 'bannu', 'pannidu', 'panidu', 'pannidunga', 'panniru', 'pannudu'};

/// Said around what is meant: they name no card.
final _anyCard = {
  ..._filler, ..._aside, ..._pannu, 'review', 'reviews', 'inbox', 'it', 'this', 'that', 'one', 'payment', 'payments', //
  'transaction',
  'expense',
  'last',
  'latest',
  'new',
  'first',
  'all',
  'everything',
  'anything',
  'any',
  'them',
  'pls',
  'waiting',
  'pending',
  'item',
  'credit',
  'can',
  'could',
  'you',
  'i',
  'want',
  'now',
  'there',
  'is',
  'irukku',
  'iruku',
  'irukura',
  'irukkura',
  'ok',
  'okay',
  'atha',
  'adha',
};

/// What a card is. Said, one that is something else is never meant.
const _cardKinds = {'bill', 'card', 'ticket', 'train', 'bus', 'show', 'refund', 'transfer', 'atm', 'upi'};

const _sameKind = {
  'bills': 'bill', 'tickets': 'ticket', 'refunds': 'refund', 'shows': 'show', 'movie': 'show', 'movies': 'show', //
  'film': 'show', 'cinema': 'show', 'trains': 'train', 'buses': 'bus', 'interview': 'review', 'cards': 'card',
};

ReviewCommand? _review(String text, CommandWords words) {
  final line = text.replaceFirstMapped(
    RegExp(r'\b(?:call|car|cut|guard) (bills?)\b', caseSensitive: false),
    (m) => 'card ${m[1]}',
  );
  final l = _Line(line);
  final said = [for (final word in l.low) _sameKind[word] ?? word];
  // "don't accept it" must never accept it.
  const not = {"don't", 'don’t', 'dont', 'not', 'never', 'or', 'pannatha', 'pannadha', 'panatha', 'venam', 'vendam'};
  const others = {
    'note',
    'notes',
    'task',
    'tasks',
    'reminder',
    'agenda',
    'vault',
    'document',
    'documents',
    'photo',
    'photos',
    'app', //
  };
  const asks = {..._questionWords, 'did', 'do', 'does', 'should', 'is', 'was', 'have', 'has', 'are', 'am'};
  final paying = {..._spendVerbs, ..._lendVerbs, ..._gotVerbs};
  if (said.isEmpty || said.any((word) => not.contains(word) || others.contains(word))) return null;
  // "is there anything in review, please clear it": told after the question.
  // "is there anything to clear" only asks.
  final end = said.indexWhere((word) => word == 'clear' || _deletes.contains(word));
  final told =
      end > 0 &&
      end < said.length - 1 &&
      said[end - 1] != 'to' &&
      said
          .skip(end + 1)
          .every((word) => _pannu.contains(word) || const {'it', 'them', 'all', 'everything'}.contains(word)) &&
      said.take(end).every(_anyCard.contains);
  if ((asks.contains(said.first) && !told) || paying.contains(said.first)) return null;

  // The first word that matters, or the last one: "accept the bill", "bill
  // accept pannu".
  bool stands(int at) =>
      said.take(at).every(_anyCard.contains) || said.skip(at + 1).where((word) => !_pannu.contains(word)).length <= 1;
  final clear =
      said.contains('review') ||
      said.contains('inbox') ||
      (said.any(const {'payment', 'bill', 'ticket', 'refund', 'transaction'}.contains) && !said.any(paying.contains));
  ({int at, bool accept})? action;
  for (final (i, word) in said.indexed) {
    final accept = _accepts.contains(word)
        ? true
        : _deletes.contains(word) ||
              (word == 'clear' && (clear || said.every((one) => one == word || _anyCard.contains(one))))
        ? false
        : clear || (word.startsWith('ok') && i + 1 < said.length && _pannu.contains(said[i + 1]))
        ? _softly[word]
        : null;
    if (accept == null || !stands(i)) continue;
    action = (at: i, accept: accept);
    // A soft word can come before the real one: "ok, delete it".
    if (!_softly.containsKey(word)) break;
  }
  if (action == null) return null;

  final amount = _amount(l, words);
  final named = [
    for (final (i, word) in said.indexed)
      if (i != action.at && !l.used.contains(i) && !_anyCard.contains(word) && !_softly.containsKey(word)) word,
  ];
  // "bill" is also an everyday word of Bills, but a card bill is none.
  final kind = named.any(const {'card', 'ticket', 'refund', 'transfer'}.contains);
  final what = _Line(named.join(' '));
  return ReviewCommand(
    accept: action.accept,
    amountPaise: amount,
    named: named,
    all:
        !action.accept &&
        amount == null &&
        named.isEmpty &&
        !said.any(_oneCard.contains) &&
        (told || said[action.at] == 'clear' || said.any(const {'all', 'everything', 'them'}.contains)),
    categoryId: kind ? null : _categoryByName(what, words) ?? _categoryByKeyword(what, words),
  );
}

/// The cards of [waiting] that [readings] of one line mean, the speech app's
/// best first. [sure] is true only for one card that fits all that was said;
/// else they are to choose from.
({List<WaitingCard> cards, bool sure}) cardsSaid(List<ReviewCommand> readings, List<WaitingCard> waiting) {
  if (readings.isEmpty) return (cards: const [], sure: false);
  bool bare(ReviewCommand said) => said.amountPaise == null && said.named.isEmpty;
  // A reading that lost the name fits every card.
  final full = readings.where((said) => said.accept == readings.first.accept && !bare(said)).toList();
  final used = full.isEmpty ? [readings.first] : full;
  final exact = [
    for (final said in used)
      {
        for (final card in waiting)
          if (_fits(said, card)) card,
      },
  ];
  final every = {for (final cards in exact) ...cards};
  if (every.length == 1 && exact.first.isNotEmpty) return (cards: [every.single], sure: true);
  final near = every.isNotEmpty
      ? every
      : {
          for (final card in waiting)
            if (used.any((said) => _mayFit(said, card))) card,
        };
  return (
    cards: [
      for (final card in waiting)
        if (near.contains(card)) card,
    ],
    sure: false,
  );
}

bool _fits(ReviewCommand said, WaitingCard card) =>
    _sameAmount(said, card) &&
    (said.named.every((word) => _isCalled(word, card, 0.2)) ||
        (said.categoryId != null && said.categoryId == card.categoryId));

/// The amount or the name was heard, but not both.
bool _mayFit(ReviewCommand said, WaitingCard card) {
  if (said.amountPaise != null && _sameAmount(said, card)) return true;
  final kinds = said.named.where(_cardKinds.contains);
  final names = said.named.where((word) => !_cardKinds.contains(word));
  return said.named.isNotEmpty &&
      kinds.every((word) => _isCalled(word, card, 0)) &&
      (names.isEmpty || names.any((word) => _isCalled(word, card, 0.34)));
}

/// The paise are not said.
bool _sameAmount(ReviewCommand said, WaitingCard card) =>
    said.amountPaise == null || (card.amountPaise != null && said.amountPaise! ~/ 100 == card.amountPaise! ~/ 100);

/// Whether [word] is one of [card]'s, with at most [far] of it heard wrong.
bool _isCalled(String word, WaitingCard card, double far) => _words(card.words).any((name) {
  if (word == name) return true;
  if (_cardKinds.contains(word) || word.length < 4 || name.length < 4) return false;
  if (name.startsWith(word)) return true;
  final (from, to) = (_sound(word).replaceAll('y', 'i'), _sound(name).replaceAll('y', 'i'));
  return _edits(from, to) <= far * (from.length > to.length ? from.length : to.length);
});
