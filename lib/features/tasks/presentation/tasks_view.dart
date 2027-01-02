import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/capture_inbox/bank_mailboxes.dart' show mailMayTellProvider;
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_throw.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../expenses/expenses.dart' show expenseCategoriesProvider;
import 'payment_rows.dart';
import 'payments_total.dart';
import 'providers/tasks_providers.dart';
import 'task_actions.dart';
import 'task_row.dart';
import 'task_sheet.dart';
import 'task_text.dart';

/// The Agenda segment of the Planner (mockups 25 to 25c): tasks and
/// payments in Today, Later and Completed. Today holds payments not seen
/// yet, overdue tasks and what is due today, ticked tasks too until the day
/// ends. Later holds the days after, with the next 30 days' payments added
/// up and planned trips' Book by days from Tickets (owner, 10 Dec 2026).
class TasksView extends ConsumerStatefulWidget {
  const TasksView({required this.onPay, this.clock = DateTime.now, super.key});

  /// Opens the expense form for a payment.
  final PayTask onPay;

  /// The empty Today or Later box, which adds a task.
  static const emptyKey = ValueKey('tasks-empty');

  final DateTime Function() clock;

  @override
  ConsumerState<TasksView> createState() => _TasksViewState();
}

enum _View { today, later, completed }

/// One titled card of rows.
typedef _Group = ({String name, bool red, List<Widget> rows});

class _TasksViewState extends ConsumerState<TasksView> with SingleTickerProviderStateMixin, PaymentRows<TasksView> {
  @override
  PayTask get onPay => widget.onPay;

  @override
  DateTime Function() get clock => widget.clock;

  /// The view shown. It opens on Today, or on Later when Today is empty and
  /// Later is not (owner, 31 Dec 2026): chosen once, when the lists are read,
  /// so the view never changes by itself after that.
  _View? _picked;
  _View get _view => _picked ?? _View.today;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // HiOS keeps Loopd frozen overnight: a new day shows on opening it.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _open(Task task) => unawaited(showTaskSheet(context, task: task, clock: widget.clock));

  /// Every task, for a ticked copy to find how its series repeats.
  List<Task> _all = const [];

  Widget _row(Task task, DateTime now, {bool overdue = false, String? line}) {
    final text = line ?? taskLine(task, now, all: _all);
    final row = task.isPayment
        ? paymentRow(task, line: text, keyPrefix: 'task-')
        : TaskRow(
            key: ValueKey('task-${task.id}'),
            task: task,
            line: text,
            overdue: overdue,
            onToggle: () => unawaited(toggleTask(context, ref, task)),
            onOpen: () => _open(task),
          );
    // The bank's own debit is not in the Agenda, so it can't be deleted.
    if (task.isFromBank) return row;
    return LoopdThrow.row(
      key: ValueKey('throw-${task.id}'),
      onSurface: true,
      onLeft: () => deleteTask(context, ref, task),
      child: row,
    );
  }

  Widget _bookBy(Trip trip, {String line = 'Book-by date from Tickets'}) => BookByRow(
    key: ValueKey('book-by-${trip.id}'),
    title: bookByTitle(trip),
    line: line,
    onOpen: () => context.push(RoutePaths.plannedTripOver(trip.id)),
  );

  List<_Group> _groups(_View view, List<Task> tasks, List<Trip> trips, DateTime now) {
    _all = tasks;
    final today = taskDay(now);
    final bookBy = [
      for (final trip in trips)
        if (showsBookBy(trip, now)) trip,
    ]..sort((a, b) => a.bookBy!.compareTo(b.bookBy!));
    switch (view) {
      case _View.today:
        final notSeen = TaskLists.notSeen(tasks, now);
        final overdue = TaskLists.overdue(tasks, now);
        final dueToday = [
          for (final task in TaskLists.toPay(tasks, now)) _row(task, now, line: paymentLine(task, now)),
          for (final task in TaskLists.today(tasks, now)) _row(task, now),
          for (final trip in bookBy)
            if (taskDay(trip.bookBy!) == today) _bookBy(trip),
        ];
        return [
          if (notSeen.isNotEmpty)
            (
              // Not said while Gmail may still tell of it.
              name: ref.watch(mailMayTellProvider(taskDay(now))) ? 'Due earlier' : 'Not seen yet',
              red: false,
              rows: [for (final task in notSeen) _row(task, now, line: paymentLine(task, now))],
            ),
          if (overdue.isNotEmpty)
            (name: 'Overdue', red: true, rows: [for (final task in overdue) _row(task, now, overdue: true)]),
          if (dueToday.isNotEmpty) (name: dayTitle(today, now), red: false, rows: dueToday),
        ];
      case _View.later:
        final days = <DateTime, List<Widget>>{};
        for (final task in TaskLists.later(tasks, now)) {
          (days[task.due] ??= []).add(_row(task, now, line: laterLine(task)));
        }
        for (final trip in bookBy) {
          final day = taskDay(trip.bookBy!);
          if (day.isAfter(today)) {
            (days[day] ??= []).add(_bookBy(trip, line: '${weekdayDate(day)} · from Tickets'));
          }
        }
        final groups = <String, List<Widget>>{};
        for (final day in days.keys.toList()..sort()) {
          (groups[laterGroup(day, now)] ??= []).addAll(days[day]!);
        }
        return [for (final group in groups.entries) (name: group.key, red: false, rows: group.value)];
      case _View.completed:
        final done = TaskLists.completed(tasks);
        return [
          if (done.isNotEmpty) (name: 'Completed', red: false, rows: [for (final task in done) _row(task, now)]),
        ];
    }
  }

  /// "₹859 to pay today" in Today, or the next 30 days' card in Later.
  /// Nothing when there is nothing to pay.
  Widget? _toPay(List<Task> tasks, DateTime now, LoopdColors c) {
    final today = taskDay(now);
    if (_view == _View.today) {
      final due = TaskLists.sum(TaskLists.toPay(tasks, now));
      if (due == 0) return null;
      return countDown(
        due,
        counts: (paid) => paid.due == today,
        build: (paise) => Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: formatRupees(paise),
                style: LoopdType.amount.copyWith(fontSize: 14, color: c.textPrimary),
              ),
              const TextSpan(text: ' to pay today'),
            ],
          ),
          style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
        ),
      );
    }
    if (_view != _View.later) return null;
    final ahead = TaskLists.paymentsAhead(tasks, now);
    final paid = TaskLists.paidAhead(tasks, now);
    if (ahead.isEmpty && paid.isEmpty) return null;
    final categories = ref.watch(expenseCategoriesProvider).value ?? const [];
    return countDown(
      TaskLists.sumAhead(ahead),
      counts: (paid) => ahead.any((entry) => entry.$2.id == paid.id && entry.$1 == paid.due),
      build: (paise) => PaymentsTotal(ahead: ahead, paid: paid, leftPaise: paise, categories: categories, now: now),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tasksAsync = ref.watch(tasksProvider);
    final tripsAsync = ref.watch(taskTripsProvider);
    final now = widget.clock();
    final question = _view == _View.today ? questionCard() : null;
    if (_picked == null) {
      // Without the trips, the tasks still say which.
      if (tasksAsync.value case final tasks? when !tripsAsync.isLoading) {
        final trips = tripsAsync.value ?? const <Trip>[];
        bool empty(_View view) => _groups(view, tasks, trips, now).isEmpty;
        _picked = question == null && empty(_View.today) && !empty(_View.later) ? _View.later : _View.today;
      }
    }
    final Widget body;
    if (tasksAsync.hasError) {
      body = const LoopdErrorNote('The Agenda could not be loaded. Switch tabs and come back.');
    } else if (tasksAsync.value case final tasks? when _picked != null) {
      // Without the trips, the tasks still show.
      final groups = _groups(_view, tasks, tripsAsync.value ?? const [], now);
      final toPay = _toPay(tasks, now, c);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Later still says "All paid" with nothing else coming up.
          if (toPay != null) ...[toPay, const SizedBox(height: 18)],
          if (groups.isEmpty)
            _Empty(
              switch (_view) {
                _View.today => 'Nothing due today. Tap here to add a task.',
                _View.later => 'Nothing coming up. Tap here to add a task.',
                _View.completed => 'Nothing here yet. Tick a task to see it in Completed.',
              },
              // Tapping the empty box adds a task (owner, 12 Dec 2026).
              onTap: _view == _View.completed ? null : () => unawaited(showTaskSheet(context, clock: widget.clock)),
            ),
          for (final (i, group) in groups.indexed) ...[if (i > 0) const SizedBox(height: 18), _GroupCard(group: group)],
        ],
      );
    } else {
      body = const LoopdSkeletonRows(label: 'Loading the Agenda');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A wrap, so large text never cuts a chip off.
        Wrap(
          spacing: LoopdSpace.sm,
          children: [
            for (final (view, name) in [(_View.today, 'Today'), (_View.later, 'Later'), (_View.completed, 'Completed')])
              _ViewChip(label: name, selected: _view == view, onTap: () => setState(() => _picked = view), colors: c),
          ],
        ),
        const SizedBox(height: 18),
        // Asked only in Today, above everything.
        if (question != null) ...[question, const SizedBox(height: 18)],
        body,
      ],
    );
  }
}

/// A view chip (mockup 9): 36 px, the notes colour when chosen.
class _ViewChip extends StatelessWidget {
  const _ViewChip({required this.label, required this.selected, required this.onTap, required this.colors});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final LoopdColors colors;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        label: label,
        selected: selected,
        child: SizedBox(
          height: LoopdSize.minTouch,
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: LoopdMotion.of(context).standard,
              curve: LoopdMotion.ease,
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: selected ? c.notesTint : const Color(0x00000000),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: selected ? c.notes : c.line, width: selected ? 1.5 : 1),
              ),
              child: Center(
                widthFactor: 1,
                child: Text(label, style: LoopdType.small.copyWith(color: selected ? c.notes : c.textSecondary)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final _Group group;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(group.name, style: LoopdType.small.copyWith(color: group.red ? c.danger : c.textMuted)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.xs),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(LoopdRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, row) in group.rows.indexed) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
                row,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A view with nothing in it: a dashed box (mockup 9). With [onTap], the
/// box adds a task.
class _Empty extends StatelessWidget {
  const _Empty(this.text, {this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = CustomPaint(
      painter: LoopdDashedBorder(onTap == null ? c.line : c.notes, 22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.xl, vertical: 44),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: LoopdType.label.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
        ),
      ),
    );
    final tap = onTap;
    if (tap == null) return box;
    return Semantics(
      container: true,
      child: LoopdPressable(
        key: TasksView.emptyKey,
        onTap: tap,
        label: '$text New task',
        pressedScale: 0.98,
        child: box,
      ),
    );
  }
}
