/// How much of the owner's name a message has.
enum NameMatch {
  none,

  /// At least one word is the same, such as "Asha" and "ASHA KUMAR". Someone
  /// else can share it, so the owner always confirms (owner, 30 Nov 2026).
  part,

  /// Every word is the same, in any order.
  full,
}

/// Compares the owner's name with who a message says was paid.
NameMatch matchOwnName(String? own, String? payee) => matchName(own, payee);

/// Compares a [name] with the one in a message: a name, or the part of a UPI
/// id before the @. Whole words only, ignoring case, order, titles and
/// initials.
NameMatch matchName(String? name, String? payee) {
  if (name == null || payee == null) return NameMatch.none;
  final mine = _words(name);
  final theirs = _words(payee.split('@').first);
  if (mine.intersection(theirs).isEmpty) return NameMatch.none;
  return mine.length == theirs.length && mine.containsAll(theirs) ? NameMatch.full : NameMatch.part;
}

/// Whether a name can be matched: bank SMS use English letters, and a single
/// initial is in too many names.
bool isUsableName(String name) => !RegExp(r"[^A-Za-z .'-]").hasMatch(name) && _words(name).isNotEmpty;

/// What Today calls the owner: the first word that is not an initial.
String greetingName(String name) {
  final words = name.split(' ').where((word) => word.isNotEmpty).toList();
  return words.where((word) => _words(word).isNotEmpty).firstOrNull ?? words.firstOrNull ?? '';
}

const _titles = {'mr', 'mrs', 'ms', 'miss', 'dr', 'shri', 'sri', 'smt'};

/// The words that tell people apart: three letters or more, or two when a
/// name has nothing longer.
Set<String> _words(String text) {
  final words = text.toLowerCase().split(RegExp('[^a-z]+')).where((word) => !_titles.contains(word));
  final long = {...words.where((word) => word.length >= 3)};
  return long.isNotEmpty ? long : {...words.where((word) => word.length == 2)};
}
