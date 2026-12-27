// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tasks_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every task, open and done, and the bank's rows, as they change.

@ProviderFor(tasks)
final tasksProvider = TasksProvider._();

/// Every task, open and done, and the bank's rows, as they change.

final class TasksProvider extends $FunctionalProvider<AsyncValue<List<Task>>, List<Task>, Stream<List<Task>>>
    with $FutureModifier<List<Task>>, $StreamProvider<List<Task>> {
  /// Every task, open and done, and the bank's rows, as they change.
  TasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tasksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tasksHash();

  @$internal
  @override
  $StreamProviderElement<List<Task>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<Task>> create(Ref ref) {
    return tasks(ref);
  }
}

String _$tasksHash() => r'1a60d2edcf89a9ba3a5bedb229d2d884585c60ab';

/// Every trip, for the planned trips' Book by days in Tasks (owner, 10 Dec
/// 2026).

@ProviderFor(taskTrips)
final taskTripsProvider = TaskTripsProvider._();

/// Every trip, for the planned trips' Book by days in Tasks (owner, 10 Dec
/// 2026).

final class TaskTripsProvider extends $FunctionalProvider<AsyncValue<List<Trip>>, List<Trip>, Stream<List<Trip>>>
    with $FutureModifier<List<Trip>>, $StreamProvider<List<Trip>> {
  /// Every trip, for the planned trips' Book by days in Tasks (owner, 10 Dec
  /// 2026).
  TaskTripsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskTripsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskTripsHash();

  @$internal
  @override
  $StreamProviderElement<List<Trip>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<Trip>> create(Ref ref) {
    return taskTrips(ref);
  }
}

String _$taskTripsHash() => r'bb0238fb26c20832d57dbca2b89c64e61b1f2228';
