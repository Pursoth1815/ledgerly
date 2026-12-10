import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/planner/tasks_engine.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'task_text.dart';

final _log = Logger('features.tasks');

/// Opens New task, or Edit task for [task] (mockup 9c). Delete in Edit task
/// closes the sheet and says so here, with Undo.
Future<void> showTaskSheet(BuildContext context, {Task? task, DateTime Function() clock = DateTime.now}) async {
  final engine = ProviderScope.containerOf(context, listen: false).read(tasksEngineProvider);
  final deleted = await showLoopdSheet<Task>(
    context: context,
    tall: true,
    builder: (_) => TaskSheet(task: task, clock: clock),
  );
  if (deleted == null || !context.mounted) return;
  showLoopdToast(context, 'Task deleted', action: 'Undo', onAction: () => unawaited(engine.restore(deleted)));
}

/// The task sheet (mockup 9c): the title and details on a card, then Due,
/// Remind me, Repeat and Time, and Add task. A task has no time until one is
/// picked; a reminder needs a time, so choosing one asks for it. Saved
/// reminders ring from Phase 7, part 3.
class TaskSheet extends ConsumerStatefulWidget {
  const TaskSheet({this.task, this.clock = DateTime.now, super.key});

  final Task? task;
  final DateTime Function() clock;

  static const titleKey = ValueKey('task-title');
  static const detailsKey = ValueKey('task-details');
  static const timeKey = ValueKey('task-time');
  static const clearTimeKey = ValueKey('task-clear-time');
  static const saveKey = ValueKey('task-save');
  static const deleteKey = ValueKey('task-delete');

  @override
  ConsumerState<TaskSheet> createState() => _TaskSheetState();
}

enum _Due { today, tomorrow, other }

class _TaskSheetState extends ConsumerState<TaskSheet> {
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late final _details = TextEditingController(text: widget.task?.details ?? '');
  late DateTime _due = widget.task?.due ?? taskDay(widget.clock());
  late int? _minute = widget.task?.minute;
  late TaskRemind? _remind = widget.task?.remind;
  late TaskRepeat _repeat = widget.task?.repeat ?? TaskRepeat.none;

  /// A reminder was chosen, so picking a time keeps it as it is.
  late bool _remindChosen = widget.task != null;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  DateTime get _today => taskDay(widget.clock());

  _Due get _dueChoice {
    final today = _today;
    if (_due == today) return _Due.today;
    if (_due == DateTime(today.year, today.month, today.day + 1)) return _Due.tomorrow;
    return _Due.other;
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final today = _today;
    final date = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: _due.isBefore(today) ? _due : today,
      lastDate: DateTime(today.year + 5, today.month, today.day),
    );
    if (date == null || !mounted) return;
    setState(() => _due = taskDay(date));
  }

  /// The 24-hour time picker, as Travel's.
  Future<bool> _pickTime() async {
    FocusScope.of(context).unfocus();
    final start = _minute ?? 9 * 60;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (time == null || !mounted) return false;
    setState(() {
      _minute = time.hour * 60 + time.minute;
      if (!_remindChosen) _remind = TaskRemind.atTime;
    });
    return true;
  }

  Future<void> _chooseRemind(TaskRemind? remind) async {
    FocusScope.of(context).unfocus();
    if (remind != null && _minute == null && !await _pickTime()) return;
    setState(() {
      _remind = remind;
      _remindChosen = true;
    });
  }

  void _clearTime() => setState(() {
    _minute = null;
    _remind = null;
    _remindChosen = false;
  });

  Future<void> _save() async {
    final input = TaskInput(
      title: _title.text,
      details: _details.text,
      due: _due,
      minute: _minute,
      remind: _remind,
      repeat: _repeat,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    final engine = ref.read(tasksEngineProvider);
    try {
      final task = widget.task;
      if (task == null) {
        await engine.add(input);
      } else {
        await engine.edit(task.id, input);
      }
      if (mounted) Navigator.of(context).pop();
    } on PlannerException catch (error) {
      _log.warning('task_save_failed code=${error.code}');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'This task could not be saved. Try again.';
      });
    }
  }

  Future<void> _delete(Task task) async {
    setState(() => _saving = true);
    try {
      final deleted = await ref.read(tasksEngineProvider).delete(task.id);
      if (mounted) Navigator.of(context).pop(deleted);
    } on PlannerException catch (error) {
      // Already gone: nothing to undo.
      _log.warning('task_delete_failed code=${error.code}');
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final task = widget.task;
    final due = _dueChoice;
    final canSave = !_saving && _title.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  task == null ? 'New task' : 'Edit task',
                  style: LoopdType.title.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            Semantics(
              container: true,
              child: LoopdRoundButton(
                icon: Icons.close_rounded,
                iconSize: 18,
                size: 40,
                label: 'Close',
                background: c.surfaceRaised,
                foreground: c.textPrimary,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
        const SizedBox(height: LoopdSpace.lg),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _card(c),
                const SizedBox(height: LoopdSpace.lg),
                _Choices<_Due>(
                  label: 'Due',
                  choices: [
                    (_Due.today, 'Today'),
                    (_Due.tomorrow, 'Tomorrow'),
                    (_Due.other, due == _Due.other ? weekdayDate(_due) : 'Pick a date'),
                  ],
                  selected: due,
                  onChanged: (choice) {
                    final today = _today;
                    switch (choice) {
                      case _Due.today:
                        setState(() => _due = today);
                      case _Due.tomorrow:
                        setState(() => _due = DateTime(today.year, today.month, today.day + 1));
                      case _Due.other:
                        unawaited(_pickDate());
                    }
                  },
                ),
                const SizedBox(height: LoopdSpace.lg),
                _Choices<TaskRemind?>(
                  label: 'Remind me',
                  choices: [
                    for (final remind in [...TaskRemind.values, null]) (remind, remindName(remind)),
                  ],
                  selected: _remind,
                  onChanged: (remind) => unawaited(_chooseRemind(remind)),
                ),
                const SizedBox(height: LoopdSpace.lg),
                _Choices<TaskRepeat>(
                  label: 'Repeat',
                  choices: [for (final repeat in TaskRepeat.values) (repeat, repeatName(repeat))],
                  selected: _repeat,
                  onChanged: (repeat) => setState(() => _repeat = repeat),
                ),
                const SizedBox(height: LoopdSpace.lg),
                _timeRow(c),
                if (task != null) ...[
                  const SizedBox(height: LoopdSpace.xl),
                  Semantics(
                    container: true,
                    child: LoopdButton(
                      key: TaskSheet.deleteKey,
                      label: 'Delete task',
                      style: LoopdButtonStyle.danger,
                      onTap: _saving ? null : () => _delete(task),
                    ),
                  ),
                ],
                const SizedBox(height: LoopdSpace.lg),
              ],
            ),
          ),
        ),
        if (_error case final message?) ...[LoopdErrorNote(message), const SizedBox(height: LoopdSpace.md)],
        Semantics(
          container: true,
          child: LoopdButton(
            key: TaskSheet.saveKey,
            label: task == null ? 'Add task' : 'Save task',
            onTap: canSave ? _save : null,
          ),
        ),
      ],
    );
  }

  Widget _card(LoopdColors c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
    decoration: BoxDecoration(
      color: Color.alphaBlend(c.notesTint, c.surface),
      borderRadius: BorderRadius.circular(LoopdRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            'Task',
            style: LoopdType.micro.copyWith(color: c.notes, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: LoopdSpace.xs),
        TextField(
          key: TaskSheet.titleKey,
          controller: _title,
          autofocus: widget.task == null,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _error = null),
          style: LoopdType.title.copyWith(fontSize: 20, color: c.textPrimary),
          cursorColor: c.notes,
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: 'What needs doing?',
            hintStyle: LoopdType.title.copyWith(fontSize: 20, color: c.textMuted),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: TaskSheet.detailsKey,
          controller: _details,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          cursorColor: c.notes,
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: 'Add details (optional)',
            hintStyle: LoopdType.label.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );

  Widget _timeRow(LoopdColors c) {
    final minute = _minute;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.only(left: LoopdSpace.lg, right: LoopdSpace.xs),
      decoration: BoxDecoration(
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: Text(
                'Time',
                style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          if (minute != null)
            Semantics(
              container: true,
              child: LoopdPressable(
                key: TaskSheet.clearTimeKey,
                onTap: _clearTime,
                label: 'Clear the time',
                child: SizedBox.square(
                  dimension: LoopdSize.minTouch,
                  child: Icon(Icons.close_rounded, size: 18, color: c.textMuted),
                ),
              ),
            ),
          Semantics(
            container: true,
            child: LoopdPressable(
              key: TaskSheet.timeKey,
              onTap: () => unawaited(_pickTime()),
              label: minute == null ? 'Time: any time. Pick a time' : 'Time: ${taskTime(minute)}. Change',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      '${minute == null ? 'Any time' : taskTime(minute)} ›',
                      style: LoopdType.bodyStrong.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: minute == null ? c.textSecondary : c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled row of chips with one chosen (mockup 9c).
class _Choices<T> extends StatelessWidget {
  const _Choices({required this.label, required this.choices, required this.selected, required this.onChanged});

  final String label;
  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(label, style: LoopdType.caption.copyWith(color: c.textMuted)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Wrap(
          spacing: 6,
          // The 44 px touch height already spaces the rows.
          runSpacing: 0,
          children: [
            for (final (value, name) in choices)
              Semantics(
                container: true,
                child: LoopdPressable(
                  onTap: () => onChanged(value),
                  label: '$label: $name',
                  selected: value == selected,
                  child: SizedBox(
                    height: LoopdSize.minTouch,
                    child: Center(
                      widthFactor: 1,
                      child: AnimatedContainer(
                        duration: motion.standard,
                        curve: LoopdMotion.ease,
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: value == selected ? c.notesTint : const Color(0x00000000),
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(
                            color: value == selected ? c.notes : c.line,
                            width: value == selected ? 1.5 : 1,
                          ),
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            name,
                            style: LoopdType.small.copyWith(color: value == selected ? c.notes : c.textSecondary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
