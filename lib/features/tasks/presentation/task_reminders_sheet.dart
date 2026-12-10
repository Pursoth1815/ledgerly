import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/settings/task_reminder_setting.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_switch.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'task_choices.dart';
import 'task_text.dart';

/// Opens Task reminders (mockup 10g), from More.
Future<void> showTaskRemindersSheet(BuildContext context) =>
    showLoopdSheet<void>(context: context, builder: (_) => const TaskRemindersSheet());

/// "On · At the time", or "Off · tasks won't notify you" (10g), also More's
/// line under Task reminders.
String taskRemindersState(TaskReminderSettings settings) =>
    settings.on ? 'On · ${remindName(settings.lead)}' : 'Off · tasks won’t notify you';

/// "10 min", "30 min" or "1 hour".
String snoozeName(Duration snooze) => snooze.inMinutes % 60 == 0
    ? (snooze.inHours == 1 ? '1 hour' : '${snooze.inHours} hours')
    : '${snooze.inMinutes} min';

/// Task reminders (mockup 10g): the switch for all of them, the default
/// reminder, the snooze, the daily summary and its time, quiet hours, and how
/// a reminder looks. Each change is saved at once. These times apply to
/// tasks only.
class TaskRemindersSheet extends ConsumerWidget {
  const TaskRemindersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final settingsAsync = ref.watch(taskReminderSettingsProvider);
    final settings = settingsAsync.value;
    final store = TaskReminderSettingStore(ref.read(appDatabaseProvider));
    void save(TaskReminderSettings changed) => unawaited(store.save(changed));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text('Task reminders', style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          'Only tasks use these times. Travel and payment alerts follow their own rules.',
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              if (settingsAsync.hasError)
                const LoopdErrorNote('Task reminders could not be loaded. Close this and open it again.')
              else if (settings != null)
                ..._content(context, settings, save),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _content(BuildContext context, TaskReminderSettings settings, void Function(TaskReminderSettings) save) {
    final c = context.colors;
    final on = settings.on;
    return [
      Container(
        padding: const EdgeInsets.all(LoopdSpace.lg),
        decoration: BoxDecoration(
          color: Color.alphaBlend(c.notesTint, c.surface),
          borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        ),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Task reminders', style: LoopdType.heading.copyWith(fontSize: 16, color: c.textPrimary)),
                    const SizedBox(height: LoopdSpace.xxs),
                    Text(
                      taskRemindersState(settings),
                      style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
            LoopdSwitch(
              label: 'Task reminders',
              value: on,
              activeColor: c.notes,
              onChanged: (value) => save(settings.copyWith(on: value)),
            ),
          ],
        ),
      ),
      const SizedBox(height: LoopdSpace.xl),
      // Faded while reminders are off, and not changeable (10g).
      AnimatedOpacity(
        opacity: on ? 1 : 0.4,
        duration: LoopdMotion.of(context).standard,
        child: IgnorePointer(
          ignoring: !on,
          child: ExcludeSemantics(
            excluding: !on,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TaskChoices<TaskRemind>(
                  label: 'Remind me by default',
                  choices: [for (final remind in TaskRemind.values) (remind, remindName(remind))],
                  selected: settings.lead,
                  onChanged: (lead) => save(settings.copyWith(lead: lead)),
                ),
                const SizedBox(height: LoopdSpace.lg),
                TaskChoices<Duration>(
                  label: 'Snooze for',
                  choices: [for (final snooze in TaskReminderSettings.snoozeChoices) (snooze, snoozeName(snooze))],
                  selected: settings.snooze,
                  onChanged: (snooze) => save(settings.copyWith(snooze: snooze)),
                ),
                const SizedBox(height: LoopdSpace.lg),
                TaskChoices<int>(
                  label: 'Daily summary at',
                  choices: [for (final minute in TaskReminderSettings.summaryChoices) (minute, taskTime(minute))],
                  selected: settings.summaryMinute,
                  onChanged: (minute) => save(settings.copyWith(summaryMinute: minute)),
                ),
                const SizedBox(height: LoopdSpace.xl),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
                  ),
                  child: Column(
                    children: [
                      _SwitchLine(
                        label: 'Daily task summary',
                        hint: 'Overdue and today’s tasks in one notification at ${taskTime(settings.summaryMinute)}',
                        value: settings.summary,
                        onChanged: (value) => save(settings.copyWith(summary: value, summaryAsked: true)),
                      ),
                      Divider(height: 1, thickness: 1, color: c.line),
                      _SwitchLine(
                        label: 'Quiet hours',
                        hint: '22:00 to 07:00 · tasks only; travel and payment alerts still come',
                        value: settings.quietHours,
                        onChanged: (value) => save(settings.copyWith(quietHours: value)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: LoopdSpace.xl),
                _Preview(settings: settings),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

class _SwitchLine extends StatelessWidget {
  const _SwitchLine({required this.label, required this.hint, required this.value, required this.onChanged});

  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: LoopdSpace.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: LoopdType.body.copyWith(color: c.textPrimary)),
                    const SizedBox(height: LoopdSpace.xxs),
                    Text(
                      hint,
                      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          LoopdSwitch(label: label, value: value, activeColor: c.notes, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// How a reminder looks (10g): "Call electrician", due at 18:00, coming at
/// the default reminder's time, with Done and Snooze.
class _Preview extends StatelessWidget {
  const _Preview({required this.settings});

  final TaskReminderSettings settings;

  static const _due = 18 * 60;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final comes = taskTime(_due - settings.lead.minutesBefore);
    return Semantics(
      container: true,
      label:
          'How a reminder looks: Call electrician, due today at 18:00, '
          'comes at $comes, with Done and Snooze ${snoozeName(settings.snooze)}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('How a reminder looks', style: LoopdType.small.copyWith(color: c.textMuted)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
              decoration: BoxDecoration(
                color: c.surfaceRaised,
                borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(color: c.notes, borderRadius: BorderRadius.circular(6)),
                      ),
                      const SizedBox(width: LoopdSpace.sm),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Loopd',
                              style: TextStyle(color: c.textSecondary, fontWeight: FontWeight.w700),
                            ),
                            TextSpan(text: ' · Task · $comes'),
                          ],
                        ),
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Call electrician', style: LoopdType.heading.copyWith(fontSize: 16, color: c.textPrimary)),
                  const SizedBox(height: LoopdSpace.xxs),
                  Text(
                    'Due today at 18:00',
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: c.money, borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            'Done',
                            style: LoopdType.label.copyWith(color: c.onAccent, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(width: LoopdSpace.sm),
                      Expanded(
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border.all(color: c.line, width: 1.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Snooze ${snoozeName(settings.snooze)}',
                            style: LoopdType.label.copyWith(color: c.textPrimary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
