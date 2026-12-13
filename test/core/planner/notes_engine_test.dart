import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/planner_types.dart';

/// Notes (proposal section 8). Every title and line is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late NotesEngine notes;
  late DateTime now;

  Matcher fails(PlannerFailure failure) =>
      throwsA(isA<PlannerException>().having((e) => e.failure, 'failure', failure));

  setUp(() {
    now = DateTime(2026, 12, 11, 9);
    db = AppDatabase(NativeDatabase.memory());
    notes = NotesEngine(db, clock: () => now);
  });
  tearDown(() => db.close());

  Future<String> later(NoteInput input) async {
    now = now.add(const Duration(minutes: 1));
    return notes.add(input);
  }

  test('saves a text note and reads it back', () async {
    final id = await notes.add(const NoteInput(title: '  Gate code ', body: 'Code is 0000.', colour: NoteColour.mint));
    final note = (await notes.note(id))!;
    expect(note.title, 'Gate code', reason: 'the title is trimmed');
    expect(note.body, 'Code is 0000.');
    expect(note.kind, NoteKind.text);
    expect(note.colour, NoteColour.mint);
    expect(note.pinned, isFalse);
    expect(note.items, isEmpty);
    expect(note.updatedAt, now);
  });

  test('a checklist keeps its rows with words, in order, and no body', () async {
    final id = await notes.add(
      const NoteInput(
        title: 'Groceries',
        kind: NoteKind.checklist,
        body: 'left over',
        items: [NoteItem('Rice', done: true), NoteItem('  '), NoteItem(' Curd ')],
      ),
    );
    final note = (await notes.note(id))!;
    expect(note.items, const [NoteItem('Rice', done: true), NoteItem('Curd')]);
    expect(note.body, isEmpty);
    expect(note.itemsLeft, 1);
  });

  test('an empty note is refused, as a new note and as an edit', () async {
    await expectLater(notes.add(const NoteInput(title: ' ', body: '\n')), fails(PlannerFailure.emptyNote));
    await expectLater(
      notes.add(const NoteInput(kind: NoteKind.checklist, items: [NoteItem(' ')])),
      fails(PlannerFailure.emptyNote),
    );
    final id = await notes.add(const NoteInput(title: 'Keep'));
    await expectLater(notes.edit(id, const NoteInput()), fails(PlannerFailure.emptyNote));
    expect((await notes.note(id))!.title, 'Keep');
  });

  test('editing replaces the rows and moves the note to the top', () async {
    final first = await later(const NoteInput(title: 'First', kind: NoteKind.checklist, items: [NoteItem('A')]));
    await later(const NoteInput(title: 'Second'));
    expect([for (final n in await notes.notes()) n.title], ['Second', 'First']);

    now = now.add(const Duration(minutes: 1));
    await notes.edit(
      first,
      const NoteInput(title: 'First', kind: NoteKind.checklist, items: [NoteItem('B', done: true), NoteItem('C')]),
    );
    final list = await notes.notes();
    expect([for (final n in list) n.title], ['First', 'Second']);
    expect(list.first.items, const [NoteItem('B', done: true), NoteItem('C')]);
  });

  test('ticking a row is not an edit: the note keeps its place (owner, 12 Dec 2026)', () async {
    final list = await later(
      const NoteInput(title: 'Packing', kind: NoteKind.checklist, items: [NoteItem('Charger'), NoteItem('Towel')]),
    );
    await later(const NoteInput(title: 'Newer'));
    final before = (await notes.note(list))!.updatedAt;

    now = now.add(const Duration(hours: 1));
    await notes.edit(
      list,
      const NoteInput(
        title: 'Packing',
        kind: NoteKind.checklist,
        items: [NoteItem('Charger', done: true), NoteItem('Towel')],
      ),
    );
    expect([for (final n in await notes.notes()) n.title], ['Newer', 'Packing']);
    expect((await notes.note(list))!.updatedAt, before);
    expect((await notes.note(list))!.items.first.done, isTrue);

    // A changed row is an edit, and moves it up.
    now = now.add(const Duration(minutes: 1));
    await notes.edit(
      list,
      const NoteInput(
        title: 'Packing',
        kind: NoteKind.checklist,
        items: [NoteItem('Charger', done: true), NoteItem('Beach towel')],
      ),
    );
    expect([for (final n in await notes.notes()) n.title], ['Packing', 'Newer']);
  });

  test('pinned notes come first; pinning is not an edit', () async {
    final old = await later(const NoteInput(title: 'Old'));
    await later(const NoteInput(title: 'Middle'));
    await later(const NoteInput(title: 'New'));
    final before = (await notes.note(old))!.updatedAt;

    now = now.add(const Duration(hours: 1));
    await notes.setPinned(old, pinned: true);
    expect([for (final n in await notes.notes()) n.title], ['Old', 'New', 'Middle']);
    expect((await notes.note(old))!.updatedAt, before);

    await notes.setPinned(old, pinned: false);
    expect([for (final n in await notes.notes()) n.title], ['New', 'Middle', 'Old']);
  });

  test('delete and restore put the note back in its place, rows included', () async {
    final id = await later(
      const NoteInput(title: 'Trip', kind: NoteKind.checklist, items: [NoteItem('ID card', done: true)]),
    );
    await later(const NoteInput(title: 'Later'));
    final deleted = await notes.delete(id);
    expect([for (final n in await notes.notes()) n.title], ['Later']);

    now = now.add(const Duration(days: 1));
    await notes.restore(deleted);
    await notes.restore(deleted);
    final list = await notes.notes();
    expect([for (final n in list) n.title], ['Later', 'Trip'], reason: 'restored once, at its old place');
    expect(list.last.items, const [NoteItem('ID card', done: true)]);
  });

  test('a deleted note cannot be edited, pinned or deleted again', () async {
    final id = await notes.add(const NoteInput(title: 'Gone'));
    await notes.delete(id);
    await expectLater(notes.edit(id, const NoteInput(title: 'Back')), fails(PlannerFailure.notFound));
    await expectLater(notes.setPinned(id, pinned: true), fails(PlannerFailure.notFound));
    await expectLater(notes.delete(id), fails(PlannerFailure.notFound));
  });

  test('turning a checklist into text drops its rows', () async {
    final id = await notes.add(const NoteInput(kind: NoteKind.checklist, items: [NoteItem('One')]));
    await notes.edit(id, const NoteInput(body: 'One'));
    final note = (await notes.note(id))!;
    expect(note.kind, NoteKind.text);
    expect(note.items, isEmpty);
    expect(note.body, 'One');
  });

  test('the list follows every change', () async {
    final seen = <List<String>>[];
    final sub = notes.watchNotes().listen((list) => seen.add([for (final n in list) n.title]));
    await pumpEventQueue();
    final id = await notes.add(const NoteInput(title: 'A'));
    await pumpEventQueue();
    await notes.edit(id, const NoteInput(title: 'B'));
    await pumpEventQueue();
    await sub.cancel();
    expect(seen.first, isEmpty);
    expect(seen.last, ['B']);
  });
}
