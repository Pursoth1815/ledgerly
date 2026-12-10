// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_reminder_setting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Task reminders settings as they change.

@ProviderFor(taskReminderSettings)
final taskReminderSettingsProvider = TaskReminderSettingsProvider._();

/// The Task reminders settings as they change.

final class TaskReminderSettingsProvider
    extends $FunctionalProvider<AsyncValue<TaskReminderSettings>, TaskReminderSettings, Stream<TaskReminderSettings>>
    with $FutureModifier<TaskReminderSettings>, $StreamProvider<TaskReminderSettings> {
  /// The Task reminders settings as they change.
  TaskReminderSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskReminderSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskReminderSettingsHash();

  @$internal
  @override
  $StreamProviderElement<TaskReminderSettings> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<TaskReminderSettings> create(Ref ref) {
    return taskReminderSettings(ref);
  }
}

String _$taskReminderSettingsHash() => r'89337ff29129bbf6d216143030aa9815050ba3a8';
