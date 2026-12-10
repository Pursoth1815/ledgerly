// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_reminders.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(taskReminders)
final taskRemindersProvider = TaskRemindersProvider._();

final class TaskRemindersProvider extends $FunctionalProvider<TaskReminders, TaskReminders, TaskReminders>
    with $Provider<TaskReminders> {
  TaskRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskRemindersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskRemindersHash();

  @$internal
  @override
  $ProviderElement<TaskReminders> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  TaskReminders create(Ref ref) {
    return taskReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskReminders value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<TaskReminders>(value));
  }
}

String _$taskRemindersHash() => r'84b311f70846824b8ea1f7de16cab5f4a1996f1d';
