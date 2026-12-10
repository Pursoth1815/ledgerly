// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notes_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every note, pinned first and then by last edit, as they change.

@ProviderFor(notes)
final notesProvider = NotesProvider._();

/// Every note, pinned first and then by last edit, as they change.

final class NotesProvider extends $FunctionalProvider<AsyncValue<List<Note>>, List<Note>, Stream<List<Note>>>
    with $FutureModifier<List<Note>>, $StreamProvider<List<Note>> {
  /// Every note, pinned first and then by last edit, as they change.
  NotesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notesHash();

  @$internal
  @override
  $StreamProviderElement<List<Note>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<Note>> create(Ref ref) {
    return notes(ref);
  }
}

String _$notesHash() => r'6493d6d69bbb43ec439b9ea72cac120fdc0c9275';

/// Whether the Planner shows Tasks instead of Notes. Today's All tasks turns
/// it on before it opens the tab; it stays as last chosen.

@ProviderFor(PlannerShowsTasks)
final plannerShowsTasksProvider = PlannerShowsTasksProvider._();

/// Whether the Planner shows Tasks instead of Notes. Today's All tasks turns
/// it on before it opens the tab; it stays as last chosen.
final class PlannerShowsTasksProvider extends $NotifierProvider<PlannerShowsTasks, bool> {
  /// Whether the Planner shows Tasks instead of Notes. Today's All tasks turns
  /// it on before it opens the tab; it stays as last chosen.
  PlannerShowsTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerShowsTasksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerShowsTasksHash();

  @$internal
  @override
  PlannerShowsTasks create() => PlannerShowsTasks();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<bool>(value));
  }
}

String _$plannerShowsTasksHash() => r'ab07a27faf7866eebaa4ff15d4aad74779020565';

/// Whether the Planner shows Tasks instead of Notes. Today's All tasks turns
/// it on before it opens the tab; it stays as last chosen.

abstract class _$PlannerShowsTasks extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
