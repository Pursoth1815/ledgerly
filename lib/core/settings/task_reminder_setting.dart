import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../planner/planner_types.dart';
import 'settings_dao.dart';

part 'task_reminder_setting.g.dart';

/// The Task reminders page (mockup 10g, proposal section 9). These times
/// apply to tasks only; travel, payments and card bills follow their own
/// rules.
class TaskReminderSettings {
  const TaskReminderSettings({
    this.on = true,
    this.lead = TaskRemind.atTime,
    this.snooze = const Duration(minutes: 30),
    this.summary = false,
    this.summaryMinute = 8 * 60,
    this.summaryAsked = false,
    this.quietHours = false,
  });

  /// Off, no task notifies (10g: "Off · tasks won't notify you").
  final bool on;

  /// What Remind me starts at in the task sheet once a time is picked.
  final TaskRemind lead;

  /// Snooze for: 10 minutes, 30 minutes or an hour ([snoozeChoices]).
  final Duration snooze;

  /// The daily summary of overdue and today's tasks, and its time.
  final bool summary;
  final int summaryMinute;

  /// Whether the daily summary was offered with the first task reminder
  /// (proposal section 8). It is offered once.
  final bool summaryAsked;

  /// Holds task reminders from 22:00 to 07:00 until 07:00 (owner, 11 Dec
  /// 2026).
  final bool quietHours;

  static const snoozeChoices = [Duration(minutes: 10), Duration(minutes: 30), Duration(hours: 1)];

  /// 07:00, 08:00, 09:00 and 21:00 (10g).
  static const summaryChoices = [7 * 60, 8 * 60, 9 * 60, 21 * 60];

  /// Quiet hours: from 22:00 to 07:00.
  static const quietFrom = 22 * 60;
  static const quietUntil = 7 * 60;

  TaskReminderSettings copyWith({
    bool? on,
    TaskRemind? lead,
    Duration? snooze,
    bool? summary,
    int? summaryMinute,
    bool? summaryAsked,
    bool? quietHours,
  }) => TaskReminderSettings(
    on: on ?? this.on,
    lead: lead ?? this.lead,
    snooze: snooze ?? this.snooze,
    summary: summary ?? this.summary,
    summaryMinute: summaryMinute ?? this.summaryMinute,
    summaryAsked: summaryAsked ?? this.summaryAsked,
    quietHours: quietHours ?? this.quietHours,
  );

  @override
  bool operator ==(Object other) =>
      other is TaskReminderSettings &&
      other.on == on &&
      other.lead == lead &&
      other.snooze == snooze &&
      other.summary == summary &&
      other.summaryMinute == summaryMinute &&
      other.summaryAsked == summaryAsked &&
      other.quietHours == quietHours;

  @override
  int get hashCode => Object.hash(on, lead, snooze, summary, summaryMinute, summaryAsked, quietHours);
}

/// Keeps [TaskReminderSettings] in the settings table, one key each.
class TaskReminderSettingStore {
  TaskReminderSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const prefix = 'task_reminders.';

  final SettingsDao _dao;

  Future<TaskReminderSettings> load() async {
    final saved = await _dao.readAll(prefix);
    String? read(String name) => saved['$prefix$name'];
    const defaults = TaskReminderSettings();
    final snooze = int.tryParse(read('snooze') ?? '');
    final summaryMinute = int.tryParse(read('summary_at') ?? '');
    return TaskReminderSettings(
      on: read('on') != '0',
      lead: TaskRemind.values.where((remind) => remind.db == read('lead')).firstOrNull ?? defaults.lead,
      snooze:
          TaskReminderSettings.snoozeChoices.where((choice) => choice.inMinutes == snooze).firstOrNull ??
          defaults.snooze,
      summary: read('summary') == '1',
      summaryMinute: TaskReminderSettings.summaryChoices.contains(summaryMinute)
          ? summaryMinute!
          : defaults.summaryMinute,
      summaryAsked: read('summary_asked') == '1',
      quietHours: read('quiet') == '1',
    );
  }

  Future<void> save(TaskReminderSettings settings) async {
    await _dao.write('${prefix}on', settings.on ? '1' : '0');
    await _dao.write('${prefix}lead', settings.lead.db);
    await _dao.write('${prefix}snooze', '${settings.snooze.inMinutes}');
    await _dao.write('${prefix}summary', settings.summary ? '1' : '0');
    await _dao.write('${prefix}summary_at', '${settings.summaryMinute}');
    await _dao.write('${prefix}summary_asked', settings.summaryAsked ? '1' : '0');
    await _dao.write('${prefix}quiet', settings.quietHours ? '1' : '0');
  }

  /// The settings now, and again after every change to any setting. Not an
  /// `async*` stream: cancelling one of those waits on the change stream it
  /// is inside, which never ends.
  Stream<TaskReminderSettings> watch() {
    StreamSubscription<TaskReminderSettings>? changes;
    late final StreamController<TaskReminderSettings> controller;
    controller = StreamController<TaskReminderSettings>(
      onListen: () {
        unawaited(load().then(controller.add, onError: controller.addError));
        changes = _dao.watchChanges().asyncMap((_) => load()).listen(controller.add, onError: controller.addError);
      },
      onCancel: () async {
        await changes?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }
}

/// The Task reminders settings as they change.
@Riverpod(keepAlive: true)
Stream<TaskReminderSettings> taskReminderSettings(Ref ref) =>
    TaskReminderSettingStore(ref.watch(appDatabaseProvider)).watch().distinct();
