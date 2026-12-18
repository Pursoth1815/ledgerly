/// The text tools (proposal section 10, mockup 12d): plain rules on the
/// text copied in another app. Nothing is saved, and the text never leaves
/// the phone.
library;

import 'model.dart';

/// The words that name each tool, as the whole line.
const _names = <TextTool, Set<String>>{
  TextTool.countWords: {'count words', 'word count', 'count'},
  TextTool.sortLines: {'sort', 'sort lines', 'sort list', 'sort the lines'},
  TextTool.removeRepeats: {
    'remove repeats', 'remove duplicates', 'remove repeated lines', 'dedupe', 'unique', 'unique lines', //
  },
  TextTool.numberedList: {'numbered list', 'number lines', 'number the lines', 'numbered'},
  TextTool.bullets: {'bullets', 'bullet list', 'bulleted list', 'bullet points'},
  TextTool.tidySpacing: {'tidy', 'tidy spacing', 'tidy up', 'clean', 'clean up', 'clean spacing'},
  TextTool.upperCase: {'upper', 'upper case', 'uppercase', 'caps', 'all caps'},
  TextTool.lowerCase: {'lower', 'lower case', 'lowercase'},
  TextTool.titleCase: {'title', 'title case', 'titlecase'},
  TextTool.pullAmounts: {'amounts', 'pull amounts', 'find amounts'},
  TextTool.pullDates: {'dates', 'pull dates', 'find dates'},
  TextTool.pullPhones: {
    'phone numbers', 'pull phone numbers', 'find phone numbers', 'phones', 'pull phones', //
  },
};

/// The tool [line] names, or null. The whole line must be its name, so
/// "sort out the bills" is not a tool.
TextTool? toolOf(String line) {
  final said = line.trim().toLowerCase().replaceAll(RegExp(r'[.?!]+$'), '').replaceAll(RegExp(r'\s+'), ' ');
  for (final MapEntry(key: tool, value: names) in _names.entries) {
    if (names.contains(said)) return tool;
  }
  return null;
}

/// What a tool made of the copied text.
class TextToolResult {
  const TextToolResult({
    this.lines = const [],
    this.words = 0,
    this.lineCount = 0,
    this.characters = 0,
    this.repeats = 0,
    this.totalPaise = 0,
  });

  /// The result, a line each; empty for Count words, or when nothing was
  /// found.
  final List<String> lines;

  /// For Count words.
  final int words;
  final int lineCount;
  final int characters;

  /// For Remove repeats: how many lines were taken out.
  final int repeats;

  /// For Pull amounts: the amounts found, added up.
  final int totalPaise;
}

/// The lines of [text] with their spacing tidied: runs of spaces made one,
/// ends trimmed, empty lines left out.
List<String> tidyLines(String text) => [
  for (final line in text.split(RegExp(r'\r?\n')))
    if (line.trim().isNotEmpty) line.replaceAll(RegExp(r'\s+'), ' ').trim(),
];

final _amount = RegExp(r'(?:₹|\brs\.?|\binr)\s?(\d{1,3}(?:,\d{2,3})+|\d+)(?:\.(\d{1,2}))?', caseSensitive: false);
final _date = RegExp(
  r'\b\d{1,2}(?:st|nd|rd|th)? (?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*(?: \d{4})?\b'
  r'|\b\d{1,2}[/-]\d{1,2}[/-](?:\d{4}|\d{2})\b',
  caseSensitive: false,
);
final _phone = RegExp(r'(?<!\d)(?:\+91[ -]?)?\d{5}[ -]?\d{5}(?!\d)');

/// Runs [tool] on [text].
TextToolResult runTool(TextTool tool, String text) {
  final lines = tidyLines(text);
  List<String> found(RegExp pattern) => [for (final match in pattern.allMatches(lines.join('\n'))) match[0]!];
  return switch (tool) {
    TextTool.countWords => TextToolResult(
      words: text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length,
      lineCount: lines.length,
      characters: text.trim().length,
    ),
    TextTool.sortLines => TextToolResult(lines: [...lines]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()))),
    TextTool.removeRepeats => _withoutRepeats(lines),
    TextTool.numberedList => TextToolResult(lines: [for (final (i, line) in lines.indexed) '${i + 1}. $line']),
    TextTool.bullets => TextToolResult(lines: [for (final line in lines) '• $line']),
    TextTool.tidySpacing => TextToolResult(lines: lines),
    TextTool.upperCase => TextToolResult(lines: [for (final line in lines) line.toUpperCase()]),
    TextTool.lowerCase => TextToolResult(lines: [for (final line in lines) line.toLowerCase()]),
    TextTool.titleCase => TextToolResult(lines: [for (final line in lines) _title(line)]),
    TextTool.pullAmounts => _amounts(lines.join('\n')),
    TextTool.pullDates => TextToolResult(lines: found(_date)),
    TextTool.pullPhones => TextToolResult(lines: found(_phone)),
  };
}

TextToolResult _withoutRepeats(List<String> lines) {
  final seen = <String>{};
  final kept = [
    for (final line in lines)
      if (seen.add(line.toLowerCase())) line,
  ];
  return TextToolResult(lines: kept, repeats: lines.length - kept.length);
}

TextToolResult _amounts(String text) {
  var total = 0;
  final amounts = <String>[];
  for (final match in _amount.allMatches(text)) {
    amounts.add(match[0]!);
    total += int.parse(match[1]!.replaceAll(',', '')) * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
  }
  return TextToolResult(lines: amounts, totalPaise: total);
}

String _title(String line) =>
    line.toLowerCase().replaceAllMapped(RegExp(r'(^|\s)(\S)'), (m) => '${m[1]}${m[2]!.toUpperCase()}');
