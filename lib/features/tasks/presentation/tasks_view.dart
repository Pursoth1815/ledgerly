import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/planner/planner_types.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/tasks_providers.dart';
import 'task_actions.dart';
import 'task_row.dart';
import 'task_sheet.dart';
import 'task_text.dart';

/// The Tasks segment of the Planner (mockups 9 and 9b): Today, Upcoming and
/// Completed. Today holds what is overdue and due today, ticked ones too
/// until the day ends; Upcoming holds the days after, with planned trips'
/// Book by days from Travel (owner, 10 Dec 2026).
class TasksView extends ConsumerStatefulWidget {
  const TasksView({this.clock = DateTime.now, super.key});

  /// The empty Today or Upcoming box, which adds a task.
  static const emptyKey = ValueKey('tasks-empty');

  final DateTime Function() clock;

  @override
  ConsumerState<TasksView> createState() => _TasksViewState();
}

enum _View { today, upcoming, completed }

/// One titled card of rows.
typedef _Group = ({String name, bool red, List<Widget> rows});

class _TasksViewState extends ConsumerState<TasksView> {
  _View _view = _View.today;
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

  Widget _row(Task task, DateTime now, {required bool overdue}) => TaskRow(
    key: ValueKey('task-${task.id}'),
    task: task,
    line: taskLine(task, now, repeat: repeatOf(task, _all)),
    overdue: overdue,
    onToggle: () => unawaited(toggleTask(context, ref, task)),
    onOpen: () => _open(task),
  );

  Widget _bookBy(Trip trip) => BookByRow(
    key: ValueKey('book-by-${trip.id}'),
    title: bookByTitle(trip),
    onOpen: () => context.go(RoutePaths.plannedTrip(trip.id)),
  );

  List<_Group> _groups(List<Task> tasks, List<Trip> trips, DateTime now) {
    _all = tasks;
    final today = taskDay(now);
    final bookBy = [
      for (final trip in trips)
        if (showsBookBy(trip, now)) trip,
    ]..sort((a, b) => a.bookBy!.compareTo(b.bookBy!));
    switch (_view) {
      case _View.today:
        final overdue = TaskLists.overdue(tasks, now);
        final dueToday = [
          for (final task in TaskLists.today(tasks, now)) _row(task, now, overdue: false),
          for (final trip in bookBy)
            if (taskDay(trip.bookBy!) == today) _bookBy(trip),
        ];
        return [
          if (overdue.isNotEmpty)
            (name: 'Overdue', red: true, rows: [for (final task in overdue) _row(task, now, overdue: true)]),
          if (dueToday.isNotEmpty) (name: dayTitle(today, now), red: false, rows: dueToday),
        ];
      case _View.upcoming:
        final days = <DateTime, List<Widget>>{
          for (final (day, list) in TaskLists.upcoming(tasks, now))
            day: [for (final task in list) _row(task, now, overdue: false)],
        };
        for (final trip in bookBy) {
          final day = taskDay(trip.bookBy!);
          if (day.isAfter(today)) (days[day] ??= []).add(_bookBy(trip));
        }
        final order = days.keys.toList()..sort();
        return [for (final day in order) (name: dayTitle(day, now), red: false, rows: days[day]!)];
      case _View.completed:
        final done = TaskLists.completed(tasks);
        return [
          if (done.isNotEmpty)
            (name: 'Completed', red: false, rows: [for (final task in done) _row(task, now, overdue: false)]),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tasksAsync = ref.watch(tasksProvider);
    final tripsAsync = ref.watch(taskTripsProvider);
    final now = widget.clock();
    final Widget body;
    if (tasksAsync.hasError) {
      body = const LoopdErrorNote('Tasks could not be loaded. Switch tabs and come back.');
    } else if (tasksAsync.value case final tasks?) {
      // Without the trips, the tasks still show.
      final groups = _groups(tasks, tripsAsync.value ?? const [], now);
      body = groups.isEmpty
          ? _Empty(
              switch (_view) {
                _View.today => 'Nothing due today. Tap here to add a task.',
                _View.upcoming => 'Nothing coming up. Tap here to add a task.',
                _View.completed => 'Nothing here yet. Tick a task to see it in Completed.',
              },
              // Tapping the empty box adds a task (owner, 12 Dec 2026).
              onTap: _view == _View.completed ? null : () => unawaited(showTaskSheet(context, clock: widget.clock)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, group) in groups.indexed) ...[
                  if (i > 0) const SizedBox(height: 18),
                  _GroupCard(group: group),
                ],
              ],
            );
    } else {
      body = const LoopdSkeletonRows(label: 'Loading tasks');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A wrap, so large text never cuts a chip off.
        Wrap(
          spacing: LoopdSpace.sm,
          children: [
            for (final (view, name) in [
              (_View.today, 'Today'),
              (_View.upcoming, 'Upcoming'),
              (_View.completed, 'Completed'),
            ])
              _ViewChip(label: name, selected: _view == view, onTap: () => setState(() => _view = view), colors: c),
          ],
        ),
        const SizedBox(height: 18),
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
