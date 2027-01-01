part of 'parse.dart';

/// Words before the choices themselves: "should I walk or take the bus".
final _choiceStart = RegExp(
  r'^(?:(?:should|shall|do) (?:i|we)|(?:pick|choose|decide)(?: between)?|either)\s+',
  caseSensitive: false,
);

final _between = RegExp(r'\s*,\s*(?:(?:or|aur)\s+)?|(?:^|\s+)(?:or|aur)(?:\s+|$)', caseSensitive: false);

/// Decide for me (Phase 13): "dosa, biryani or idli". It needs the word "or"
/// and two different choices.
ChoiceCommand? _choices(String text) {
  final line = text.replaceFirst(_choiceStart, '').replaceFirst(RegExp(r'[?.!\s]+$'), '');
  // The speech app writes "or" as "aur" (owner's phone, 1 Jan 2027).
  if (!RegExp(r'\b(?:or|aur)\b', caseSensitive: false).hasMatch(line)) return null;
  final choices = <String, String>{};
  for (final choice in line.split(_between)) {
    final name = choice.trim();
    if (name.isNotEmpty) choices.putIfAbsent(name.toLowerCase(), () => _capital(name));
  }
  return choices.length < 2 ? null : ChoiceCommand(choices.values.toList());
}
