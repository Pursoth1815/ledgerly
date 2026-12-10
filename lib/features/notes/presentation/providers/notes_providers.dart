import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/planner/notes_engine.dart';
import '../../../../core/planner/planner_types.dart';

part 'notes_providers.g.dart';

/// Every note, pinned first and then by last edit, as they change.
@riverpod
Stream<List<Note>> notes(Ref ref) => ref.watch(notesEngineProvider).watchNotes();
