/// Notes (proposal section 8, mockups 8 and 8b). Tasks join in Phase 7,
/// part 2.
library;

/// A note's six colours, in the order the colour dots show them. The
/// design system keeps the colours themselves in the same order.
enum NoteColour {
  sand('sand'),
  mint('mint'),
  sky('sky'),
  rose('rose'),
  lilac('lilac'),
  lemon('lemon');

  const NoteColour(this.db);

  final String db;

  static NoteColour fromDb(String value) => values.firstWhere((colour) => colour.db == value, orElse: () => sand);
}

/// Plain text, or a checklist of rows to tick.
enum NoteKind {
  text('text'),
  checklist('checklist');

  const NoteKind(this.db);

  final String db;

  static NoteKind fromDb(String value) => values.firstWhere((kind) => kind.db == value, orElse: () => text);
}

/// One checklist row.
class NoteItem {
  const NoteItem(this.text, {this.done = false});

  final String text;
  final bool done;

  NoteItem copyWith({String? text, bool? done}) => NoteItem(text ?? this.text, done: done ?? this.done);

  @override
  bool operator ==(Object other) => other is NoteItem && other.text == text && other.done == done;

  @override
  int get hashCode => Object.hash(text, done);
}

/// What the note sheet saves. A text note keeps [body] and no items; a
/// checklist keeps [items] and no body.
class NoteInput {
  const NoteInput({
    this.title = '',
    this.kind = NoteKind.text,
    this.body = '',
    this.items = const [],
    this.colour = NoteColour.sand,
    this.pinned = false,
  });

  final String title;
  final NoteKind kind;
  final String body;
  final List<NoteItem> items;
  final NoteColour colour;
  final bool pinned;

  /// No title, no words and no rows with words: nothing to keep.
  bool get isEmpty =>
      title.trim().isEmpty &&
      (kind == NoteKind.text ? body.trim().isEmpty : items.every((item) => item.text.trim().isEmpty));
}

/// A saved note.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.kind,
    required this.body,
    required this.items,
    required this.colour,
    required this.pinned,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final NoteKind kind;
  final String body;
  final List<NoteItem> items;
  final NoteColour colour;
  final bool pinned;

  /// Local time.
  final DateTime createdAt;

  /// When it was last edited, in local time; pinning does not count.
  final DateTime updatedAt;

  bool get isChecklist => kind == NoteKind.checklist;

  /// The rows not ticked yet.
  int get itemsLeft => items.where((item) => !item.done).length;

  NoteInput get input => NoteInput(title: title, kind: kind, body: body, items: items, colour: colour, pinned: pinned);
}
