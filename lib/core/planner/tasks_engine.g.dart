// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tasks_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tasksEngine)
final tasksEngineProvider = TasksEngineProvider._();

final class TasksEngineProvider extends $FunctionalProvider<TasksEngine, TasksEngine, TasksEngine>
    with $Provider<TasksEngine> {
  TasksEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tasksEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tasksEngineHash();

  @$internal
  @override
  $ProviderElement<TasksEngine> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  TasksEngine create(Ref ref) {
    return tasksEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TasksEngine value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<TasksEngine>(value));
  }
}

String _$tasksEngineHash() => r'fb3585019583a3a384cc25649c9b272a0ff77a0d';
