import 'package:flutter/material.dart';

import '../../../core/settings/task_reminder_setting.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'task_choices.dart';
import 'task_text.dart';

/// Offers the daily summary once, after the first task saved with a
/// reminder (proposal section 8): the time, Turn on or Not now. Either way
/// it is not offered again; Task reminders in More changes it later.
Future<void> showSummaryQuestion(
  BuildContext context, {
  required TaskReminderSettings settings,
  required TaskReminderSettingStore store,
}) async {
  final minute = await showLoopdSheet<int>(
    context: context,
    builder: (_) => SummaryQuestion(start: settings.summaryMinute),
  );
  await store.save(
    settings.copyWith(summaryAsked: true, summary: minute != null, summaryMinute: minute ?? settings.summaryMinute),
  );
}

/// The question itself: closes with the chosen time, or nothing for Not now.
class SummaryQuestion extends StatefulWidget {
  const SummaryQuestion({required this.start, super.key});

  final int start;

  @override
  State<SummaryQuestion> createState() => _SummaryQuestionState();
}

class _SummaryQuestionState extends State<SummaryQuestion> {
  late int _minute = widget.start;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text('A daily summary too?', style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          'One notification a day with your overdue and today’s tasks. You can change this in More, Task reminders.',
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        TaskChoices<int>(
          label: 'Daily summary at',
          choices: [for (final minute in TaskReminderSettings.summaryChoices) (minute, taskTime(minute))],
          selected: _minute,
          onChanged: (minute) => setState(() => _minute = minute),
        ),
        const SizedBox(height: LoopdSpace.xl),
        Semantics(
          container: true,
          child: LoopdButton(label: 'Turn on', onTap: () => Navigator.of(context).pop(_minute)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Semantics(
          container: true,
          child: LoopdButton(
            label: 'Not now',
            style: LoopdButtonStyle.outlined,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}
