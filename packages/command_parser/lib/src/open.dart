part of 'parse.dart';

// "open screen time", "screen time open pannu", "go to agenda" (owner, 1 Jan
// 2027): one of Loopd's pages, else an app on the phone. It saves nothing.
//
// The speech app often hears a page's name as another word, so a page is found
// by its name first and by what it is known to be heard as second. Those come
// from 48 lines said by a computer's voice on the owner's phone, and from the
// owner's own tests. They count only after "open" or in a question: juice is
// juice in a payment.

/// The most exact first: "spend trends in the money tab" is the trends.
const _pageNames = {
  LoopdPage.trends: ['spending trends', 'spend trends', 'spent trends', 'trends', 'trend'],
  LoopdPage.screenTime: ['screen time', 'screen timer', 'screen times', 'screentime'],
  LoopdPage.review: ['review inbox', 'review', 'reviews', 'inbox'],
  LoopdPage.agenda: ['agenda', 'tasks', 'task', 'to do'],
  LoopdPage.notes: ['notes', 'note', 'planner'],
  LoopdPage.vault: ['vault', 'documents', 'document'],
  LoopdPage.shows: ['shows', 'show', 'show tickets'],
  LoopdPage.tickets: ['tickets', 'ticket', 'trips', 'trip', 'travel'],
  LoopdPage.dues: ['dues', 'due', 'lent', 'lend', 'lending', 'loans', 'loan'],
  LoopdPage.more: ['more', 'mor', 'settings', 'setting'],
  LoopdPage.money: ['money', 'expenses', 'expense', 'spending'],
  LoopdPage.today: ['today', 'home'],
};

const _misheard = {
  'green': 'screen',
  'kirin': 'screen',
  'trains': 'trends',
  'friends': 'trends',
  'pirands': 'trends',
  'prends': 'trends', //
  'brands': 'trends', 'ayanda': 'agenda', 'aiyanda': 'agenda', 'ayantha': 'agenda', 'addenda': 'agenda',
  'noodles': 'notes', 'nuduls': 'notes', 'nuds': 'notes', 'nodes': 'notes', 'world': 'vault', 'volt': 'vault',
  'walt': 'vault', 'wall': 'vault', 'ball': 'vault', 'milk': 'vault', 'walls': 'vault', 'shoes': 'shows',
  'shoe': 'shows', 'juice': 'shows', 'chose': 'shows', 'shus': 'shows', 'land': 'lent', 'length': 'lent',
  'learnt': 'lent', 'rent': 'lent', 'lens': 'lent', 'theos': 'dues', 'news': 'dues', 'juices': 'dues',
  'mode': 'more', 'mood': 'more', 'moor': 'more', 'maur': 'more', 'nul': 'more', 'das': 'tasks', 'dask': 'tasks',
};

/// Said around a page's name; "pannu" is "do it", as the English speech
/// writes it.
const _aside = {
  'the', 'my', 'a', 'me', 'to', 'in', 'into', 'inside', 'please', 'app', 'page', 'sheet', 'sheets', 'screen', 'tab', //
  'section', 'list', 'up', 'open', 'pannu', 'panu', 'pannunga', 'pan', 'bannu', 'la', 'ulla', 'oru', 'namma', 'kitta',
  'kita', 'loopd', 'and',
};

/// The page [said] names. [sure] is false when it was heard as another word or
/// other words are left, so that it may be an app.
({LoopdPage page, bool sure})? _pageOf(List<String> said) {
  LoopdPage? find(List<String> words) {
    for (final MapEntry(key: page, value: names) in _pageNames.entries) {
      for (final name in names) {
        if (' ${words.join(' ')} '.contains(' $name ')) return page;
      }
    }
    return null;
  }

  final words = [for (final word in said) word.toLowerCase()];
  final guess = find([for (final word in words) _misheard[word] ?? word]);
  if (find(words) case final page?) {
    // "spending trains" is the trends, not the money tab.
    if (page == LoopdPage.money && guess != null && guess != page) return (page: guess, sure: false);
    final names = {..._aside, for (final names in _pageNames.values) ...names.join(' ').split(' ')};
    return (page: page, sure: words.every(names.contains));
  }
  final page = guess ?? _near(words);
  return page == null ? null : (page: page, sure: false);
}

/// A page whose name sounds close to a longer word said: "trins" is trends.
LoopdPage? _near(List<String> words) {
  for (final MapEntry(key: page, value: names) in _pageNames.entries) {
    for (final name
        in names.expand((name) => name.split(' ')).where((name) => name.length > 4 && !_aside.contains(name))) {
      for (final word in words.where((word) => word.length > 4)) {
        final (from, to) = (_sound(word), _sound(name));
        if (_edits(from, to) * 3 <= to.length) return page;
      }
    }
  }
  return null;
}

final _openStart = RegExp(
  r'^(?:please )?(?:(open|launch)|go to|show(?: me)?|take me to)\s+(.+)$',
  caseSensitive: false,
);

/// "screen time open", with a word such as "pannu" after it.
final _openEnd = RegExp(r'^(.+?)\s+open(?:\s+[a-z]+)?$', caseSensitive: false);

OpenCommand? _open(String text) {
  final line = text.replaceAll(RegExp(r'[.?!]+$'), '');
  final start = _openStart.firstMatch(line);
  final said = start?.group(2) ?? _openEnd.firstMatch(line)?.group(1);
  if (said == null || _hasAmount(_Line(said))) return null;
  // "show me how much I spent" asks; "open show" is a page.
  if (_words(said).any((word) => word != 'show' && _questionWords.contains(word))) return null;
  final words = _Line(said).raw;
  final page = _pageOf(words);
  final name = [
    for (final word in words)
      if (!_aside.contains(word.toLowerCase())) word,
  ].join(' ');
  if (page != null) {
    return OpenCommand(page.sure || name.isEmpty ? page.page.label : _capital(name), page.page, sure: page.sure);
  }
  // "go to the gym" is no app.
  if (name.isEmpty || (start != null && start.group(1) == null)) return null;
  return OpenCommand(_capital(name), null);
}

/// The one of [names] that [said] means, such as "whats app" for WhatsApp or
/// "maps" for Google Maps; null when none is close.
String? closestName(String said, Iterable<String> names) {
  String plain(String name) => name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  final want = switch (plain(said)) {
    'gpay' => 'googlepay',
    'insta' => 'instagram',
    final name => name,
  };
  if (want.isEmpty) return null;
  // The shortest first: "Maps" before "Maps Go".
  final sorted = names.where((name) => plain(name).isNotEmpty).toList()..sort((a, b) => a.length.compareTo(b.length));
  return sorted.where((name) => plain(name) == want).firstOrNull ??
      sorted.where((name) => want.length > 2 && plain(name).startsWith(want)).firstOrNull ??
      sorted.where((name) => _words(name).contains(want)).firstOrNull ??
      sorted.where((name) => want.length > 4 && _Tamil._apart(want, plain(name)) != null).firstOrNull;
}
