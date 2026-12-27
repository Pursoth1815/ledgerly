import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/planner/tasks_engine.dart';
import '../../../core/settings/task_reminder_setting.dart';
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
import '../../expenses/expenses.dart' show RupeeInputFormatter, amountFieldText;
import 'summary_question.dart';
import 'task_choices.dart';
import 'task_text.dart';

final _log = Logger('features.tasks');

/// How the task sheet closed: a task deleted, or a payment whose repeats
/// were stopped, for Undo, or a task saved with a reminder.
typedef _Closed = ({Task? deleted, Task? stopped, bool reminder});

/// Opens New task, or Edit task for [task] (mockup 9c). Delete in Edit task
/// closes the sheet and says so here, with Undo. The first task saved with a
/// reminder offers the daily summary once (proposal section 8).
///
/// A new task can start with a [title] and [details], such as text saved to
/// Loopd (8c) or a line of a note (8d), or as a payment with what the bank
/// told ([from], 27c). Nothing is saved until Add task.
Future<void> showTaskSheet(
  BuildContext context, {
  Task? task,
  String? title,
  String? details,
  DateTime? due,
  int? minute,
  BankDebit? from,
  DateTime Function() clock = DateTime.now,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final engine = container.read(tasksEngineProvider);
  final closed = await showLoopdSheet<_Closed>(
    context: context,
    tall: true,
    builder: (_) => TaskSheet(
      task: task,
      title: title ?? from?.name,
      details: details,
      due: due ?? from?.due,
      minute: minute,
      from: from,
      clock: clock,
    ),
  );
  if (closed == null || !context.mounted) return;
  if (closed.stopped case final stopped?) {
    showLoopdToast(
      context,
      'Stopped repeating · last one ${weekdayDate(stopped.due)}',
      action: 'Undo',
      onAction: () => unawaited(engine.undoStop(stopped)),
    );
    return;
  }
  if (closed.deleted case final deleted?) {
    showLoopdToast(
      context,
      deleted.isPayment ? 'Payment deleted' : 'Task deleted',
      action: 'Undo',
      onAction: () => unawaited(engine.restore(deleted)),
      kind: LoopdToastKind.deleted,
    );
    return;
  }
  if (!closed.reminder) return;
  final store = TaskReminderSettingStore(container.read(appDatabaseProvider));
  final settings = await store.load();
  if (settings.summaryAsked || !settings.on || !context.mounted) return;
  await showSummaryQuestion(context, settings: settings, store: store);
}

/// The task sheet (mockups 9c, 25d and 25e): the title and details on a
/// card, then Amount, Due, Remind me, Repeat and Time, and Add task.
///
/// With an amount it is a payment (owner, 26 Dec 2026): it says so, reminds
/// you on its day at 09:00 or not at all, and shows Time only with the
/// reminder on. Without one, everything is as it was: A task has no time until one is
/// picked; a reminder needs a time, so choosing one asks for it. Picking a
/// time turns on the default reminder from Task reminders (10g).
class TaskSheet extends ConsumerStatefulWidget {
  const TaskSheet({
    this.task,
    this.title,
    this.details,
    this.due,
    this.minute,
    this.from,
    this.clock = DateTime.now,
    super.key,
  });

  final Task? task;

  /// What a new task starts with.
  final String? title;
  final String? details;

  /// The day a new task is due, today when null, and its time in minutes
  /// after midnight, from a line typed in the capture sheet (Phase 10).
  final DateTime? due;
  final int? minute;

  /// The bank's debit a new payment is added from.
  final BankDebit? from;
  final DateTime Function() clock;

  static const titleKey = ValueKey('task-title');
  static const detailsKey = ValueKey('task-details');
  static const amountKey = ValueKey('task-amount');
  static const everyKey = ValueKey('task-every');
  static const stopKey = ValueKey('task-stop');
  static const timeKey = ValueKey('task-time');
  static const clearTimeKey = ValueKey('task-clear-time');
  static const saveKey = ValueKey('task-save');
  static const deleteKey = ValueKey('task-delete');

  @override
  ConsumerState<TaskSheet> createState() => _TaskSheetState();
}

enum _Due { today, tomorrow, other }

class _TaskSheetState extends ConsumerState<TaskSheet> {
  late final _title = TextEditingController(text: widget.task?.title ?? widget.title ?? '');
  late final _details = TextEditingController(text: widget.task?.details ?? widget.details ?? '');
  late DateTime _due = widget.task?.due ?? taskDay(widget.due ?? widget.clock());
  late int? _minute = widget.task?.minute ?? widget.minute;

  /// A time typed for a new task turns on the default reminder, as picking
  /// one does.
  late TaskRemind? _remind =
      widget.task?.remind ??
      (widget.task == null && widget.minute != null
          ? ref.read(taskReminderSettingsProvider).value?.lead ?? TaskRemind.atTime
          : null);
  late TaskRepeat _repeat = widget.task?.repeat ?? TaskRepeat.none;

  /// Custom's number, kept while another repeat is chosen.
  late final _every = TextEditingController(
    text: switch (widget.task) {
      final task? when task.repeat.counted => '${task.every}',
      _ => '',
    },
  );
  late final _amount = TextEditingController(
    text: switch (widget.task?.amountPaise ?? widget.from?.amountPaise) {
      null => '',
      final paise => amountFieldText(paise),
    },
  );
  final _amountFocus = FocusNode();

  /// A payment's own reminder, apart from a task's, so typing an amount and
  /// taking it away again leaves the task's choices as they were.
  late bool _payReminds = !(widget.task?.isPayment ?? false) || widget.task!.remind != null;
  late int _payMinute = widget.task?.minute ?? widget.minute ?? paymentMinute;

  int? get _amountPaise => switch (parseRupees(_amount.text)) {
    final paise? when paise > 0 => paise,
    _ => null,
  };
  bool get _isPayment => _amountPaise != null;

  /// A reminder was chosen, so picking a time keeps it as it is.
  late bool _remindChosen = widget.task != null;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    _amount.dispose();
    _amountFocus.dispose();
    _every.dispose();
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
    final start = _isPayment ? _payMinute : _minute ?? 9 * 60;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (time == null || !mounted) return false;
    setState(() {
      if (_isPayment) {
        _payMinute = time.hour * 60 + time.minute;
        return;
      }
      _minute = time.hour * 60 + time.minute;
      if (!_remindChosen) _remind = ref.read(taskReminderSettingsProvider).value?.lead ?? TaskRemind.atTime;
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

  /// Saves what the sheet says. With [stop] the payment's repeats end too.
  Future<void> _save({bool stop = false}) async {
    final payment = _isPayment;
    final input = TaskInput(
      title: _title.text,
      details: _details.text,
      due: _due,
      minute: payment ? (_payReminds ? _payMinute : null) : _minute,
      remind: payment ? (_payReminds ? TaskRemind.atTime : null) : _remind,
      repeat: _repeat,
      every: int.tryParse(_every.text) ?? 1,
      amountPaise: _amountPaise,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    final engine = ref.read(tasksEngineProvider);
    try {
      final task = widget.task;
      if (task == null) {
        await engine.add(input, from: widget.from);
      } else {
        await engine.edit(task.id, input);
      }
      final stopped = stop ? await engine.stopRepeating(task!.id) : null;
      if (!mounted) return;
      Navigator.of(context).pop<_Closed>((
        deleted: null,
        stopped: stopped,
        // The daily summary is about tasks only.
        reminder: !payment && input.minute != null && input.remind != null,
      ));
    } on PlannerException catch (error) {
      _log.warning('task_save_failed code=${error.code}');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'This ${payment ? 'payment' : 'task'} could not be saved. Try again.';
      });
    }
  }

  Future<void> _delete(Task task) async {
    setState(() => _saving = true);
    try {
      final deleted = await ref.read(tasksEngineProvider).delete(task.id);
      if (mounted) Navigator.of(context).pop<_Closed>((deleted: deleted, stopped: null, reminder: false));
    } on PlannerException catch (error) {
      // Already gone: nothing to undo.
      _log.warning('task_delete_failed code=${error.code}');
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Loaded for the default reminder, picked up when a time is picked.
    ref.watch(taskReminderSettingsProvider);
    final task = widget.task;
    final due = _dueChoice;
    final payment = _isPayment;
    final noun = payment ? 'payment' : 'task';
    // An amount is optional, but one typed must be an amount.
    final amountOk = payment || _amount.text.trim().isEmpty;
    final everyOk = !_repeat.counted || (int.tryParse(_every.text) ?? 0) > 0;
    final canStop = task != null && !task.isDone && payment && _repeat != TaskRepeat.none;
    final canSave = !_saving && _title.text.trim().isNotEmpty && amountOk && everyOk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  task == null ? 'New $noun' : 'Edit $noun',
                  style: LoopdType.title.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            if (task != null) ...[
              Semantics(
                container: true,
                child: LoopdPressable(
                  key: TaskSheet.deleteKey,
                  onTap: _saving ? null : () => _delete(task),
                  label: 'Delete $noun',
                  child: SizedBox.square(
                    dimension: LoopdSize.minTouch,
                    child: Icon(Icons.delete_outline_rounded, size: 21, color: c.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
            ],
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
                // A ticked task is not turned into a payment.
                if (task == null || task.isPayment || !task.isDone) ...[
                  const SizedBox(height: LoopdSpace.lg),
                  _amountRow(c),
                ],
                const SizedBox(height: LoopdSpace.lg),
                TaskChoices<_Due>(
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
                if (payment)
                  TaskChoices<bool>(
                    label: 'Remind me',
                    choices: const [(true, 'On the day'), (false, 'No reminder')],
                    selected: _payReminds,
                    onChanged: (reminds) {
                      FocusScope.of(context).unfocus();
                      setState(() => _payReminds = reminds);
                    },
                  )
                else
                  TaskChoices<TaskRemind?>(
                    label: 'Remind me',
                    choices: [
                      for (final remind in [...TaskRemind.values, null]) (remind, remindName(remind)),
                    ],
                    selected: _remind,
                    onChanged: (remind) => unawaited(_chooseRemind(remind)),
                  ),
                // Stop repeating's 44 px already space its line.
                SizedBox(height: canStop ? LoopdSpace.xxs : LoopdSpace.lg),
                TaskChoices<TaskRepeat>(
                  label: 'Repeat',
                  choices: [
                    for (final repeat in TaskRepeat.values)
                      if (!repeat.counted) (repeat, repeatName(repeat)),
                    (TaskRepeat.days, 'Custom'),
                  ],
                  selected: _repeat.counted ? TaskRepeat.days : _repeat,
                  onChanged: (repeat) {
                    if (repeat.counted && _repeat.counted) return;
                    FocusScope.of(context).unfocus();
                    setState(() => _repeat = repeat);
                  },
                  action: canStop ? _stopLink(c, enabled: canSave) : null,
                ),
                if (_repeat.counted) ...[const SizedBox(height: LoopdSpace.md), _everyRow(c)],
                if (!payment || _payReminds) ...[const SizedBox(height: LoopdSpace.lg), _timeRow(c)],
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
            label: task == null ? 'Add $noun' : 'Save $noun',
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
            _isPayment ? 'Payment' : 'Task',
            style: LoopdType.micro.copyWith(color: c.notes, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: LoopdSpace.xs),
        TextField(
          key: TaskSheet.titleKey,
          controller: _title,
          autofocus: widget.task == null && widget.title == null,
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
            hintStyle: LoopdType.title.copyWith(fontSize: 20, color: c.textSecondary),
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
            hintStyle: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );

  /// Optional: with one, this is a payment.
  Widget _amountRow(LoopdColors c) {
    final style = LoopdType.amount.copyWith(fontSize: 16, color: c.textPrimary);
    return GestureDetector(
      // The whole row is the field's.
      behavior: HitTestBehavior.opaque,
      onTap: _amountFocus.requestFocus,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  'Amount',
                  style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            if (_amount.text.isNotEmpty) ExcludeSemantics(child: Text('₹', style: style)),
            Semantics(
              label: 'Amount in rupees, optional',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 24, maxWidth: 180),
                child: IntrinsicWidth(
                  child: TextField(
                    key: TaskSheet.amountKey,
                    controller: _amount,
                    focusNode: _amountFocus,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: const [RupeeInputFormatter()],
                    textAlign: TextAlign.end,
                    onChanged: (_) => setState(() => _error = null),
                    style: style,
                    cursorColor: c.notes,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: LoopdSpace.md),
                      // Without it once typed, or its width stays after the ₹.
                      hintText: _amount.text.isEmpty ? 'Optional' : null,
                      hintStyle: LoopdType.label.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Custom's "Every [84] [days | months]".
  Widget _everyRow(LoopdColors c) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.only(left: LoopdSpace.lg, right: 5),
    decoration: BoxDecoration(
      border: Border.all(color: c.line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        ExcludeSemantics(
          child: Text(
            'Every',
            style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          label: 'How many ${_repeat == TaskRepeat.months ? 'months' : 'days'}',
          child: Container(
            width: 60,
            height: LoopdSize.minTouch,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.tile)),
            child: TextField(
              key: TaskSheet.everyKey,
              controller: _every,
              autofocus: _every.text.isEmpty,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
              textAlign: TextAlign.center,
              onChanged: (_) => setState(() => _error = null),
              style: LoopdType.amount.copyWith(fontSize: 17, color: c.textPrimary),
              cursorColor: c.notes,
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: LoopdSpace.md),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Smaller rather than cut off with large text.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Container(
              decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.tile)),
              child: Row(
                children: [
                  for (final (unit, name) in const [(TaskRepeat.days, 'days'), (TaskRepeat.months, 'months')])
                    Semantics(
                      container: true,
                      child: LoopdPressable(
                        onTap: () => setState(() => _repeat = unit),
                        label: name,
                        selected: _repeat == unit,
                        child: AnimatedContainer(
                          duration: LoopdMotion.of(context).standard,
                          curve: LoopdMotion.ease,
                          height: LoopdSize.minTouch,
                          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                          decoration: BoxDecoration(
                            color: _repeat == unit ? c.notes : c.notes.withValues(alpha: 0),
                            borderRadius: BorderRadius.circular(LoopdRadius.tile),
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              name,
                              style: LoopdType.small.copyWith(color: _repeat == unit ? c.onAccent : c.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  /// Ends the repeats at once, with Undo in the toast.
  Widget _stopLink(LoopdColors c, {required bool enabled}) => Semantics(
    container: true,
    child: LoopdPressable(
      key: TaskSheet.stopKey,
      onTap: enabled ? () => unawaited(_save(stop: true)) : null,
      label: 'Stop repeating',
      child: SizedBox(
        height: LoopdSize.minTouch,
        child: Center(
          widthFactor: 1,
          child: Text('Stop repeating', style: LoopdType.small.copyWith(color: c.textSecondary)),
        ),
      ),
    ),
  );

  Widget _timeRow(LoopdColors c) {
    final minute = _isPayment ? _payMinute : _minute;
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
          if (minute != null && !_isPayment)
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
