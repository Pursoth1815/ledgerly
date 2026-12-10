import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/planner/notes_engine.dart';
import '../../../../core/planner/planner_types.dart';

part 'notes_providers.g.dart';

/// Every note, pinned first and then by last edit, as they change.
@riverpod
Stream<List<Note>> notes(Ref ref) => ref.watch(notesEngineProvider).watchNotes();

/// Whether the Planner shows Tasks instead of Notes. Today's All tasks turns
/// it on before it opens the tab; it stays as last chosen.
@Riverpod(keepAlive: true)
class PlannerShowsTasks extends _$PlannerShowsTasks {
  @override
  bool build() => false;

  void set({required bool tasks}) => state = tasks;
}
