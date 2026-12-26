import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/bank_mailboxes.dart' show mailMayTellProvider;
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'payment_rows.dart';
import 'providers/tasks_providers.dart';
import 'task_actions.dart';
import 'task_row.dart';
import 'task_sheet.dart';
import 'task_text.dart';

/// Today's Agenda card (mockups 25f and 25g): at most three rows, the most
/// urgent first, then "N more", and See all. The order (owner, 26 Dec 2026):
/// payments not seen yet, payments due today, overdue tasks, today's tasks,
/// then payments due tomorrow. Today shows it only while something is due or
/// a payment is due tomorrow ([TaskLists.showOnToday]), or while there is a
/// question about one (mockup 26b), which is first.
class TodayTasksCard extends ConsumerStatefulWidget {
  const TodayTasksCard({required this.onOpenAll, required this.onPay, this.clock = DateTime.now, super.key});

  /// Opens the Planner on the Agenda; `app/` passes it in.
  final void Function(BuildContext context) onOpenAll;

  /// Opens the expense form for a payment.
  final PayTask onPay;
  final DateTime Function() clock;

  static const allKey = ValueKey('today-all-tasks');
  static const moreKey = ValueKey('today-more-tasks');
  static const maxRows = 3;

  @override
  ConsumerState<TodayTasksCard> createState() => _TodayTasksCardState();
}

class _TodayTasksCardState extends ConsumerState<TodayTasksCard>
    with SingleTickerProviderStateMixin, PaymentRows<TodayTasksCard> {
  @override
  PayTask get onPay => widget.onPay;

  @override
  DateTime Function() get clock => widget.clock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    final now = clock();
    final checking = ref.watch(mailMayTellProvider(taskDay(now)));
    final question = questionCard(onCard: true);
    final overdue = TaskLists.overdue(tasks, now);
    final due = TaskLists.due(tasks, now);
    final tomorrow = TaskLists.toPayTomorrow(tasks, now);
    final rows = [
      ...TaskLists.notSeen(tasks, now),
      ...TaskLists.toPay(tasks, now),
      ...overdue,
      ...TaskLists.today(tasks, now),
      ...tomorrow,
    ];
    // A ticked task stays in its place while there is room.
    if (rows.length > TodayTasksCard.maxRows) rows.removeWhere((task) => task.isDone);
    final shown = rows.take(TodayTasksCard.maxRows).toList();
    final more = due - shown.where((task) => !task.isDone && !tomorrow.contains(task)).length;
    Widget row(Task task) => task.isPayment
        ? paymentRow(
            task,
            line: todayPaymentLine(task, now, checking: checking),
            keyPrefix: 'today-task-',
            minHeight: 52,
          )
        : TaskRow(
            key: ValueKey('today-task-${task.id}'),
            task: task,
            line: todayLine(task, now, all: tasks),
            overdue: overdue.contains(task),
            minHeight: 52,
            onToggle: () => unawaited(toggleTask(context, ref, task)),
            onOpen: () => unawaited(showTaskSheet(context, task: task, clock: clock)),
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(LoopdRadius.section),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    due > 0
                        ? 'Agenda · $due due'
                        : tomorrow.isEmpty
                        ? 'Agenda'
                        : 'Agenda · ${tomorrow.length} tomorrow',
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                  ),
                ),
              ),
              Semantics(
                container: true,
                child: LoopdPressable(
                  key: TodayTasksCard.allKey,
                  onTap: () => widget.onOpenAll(context),
                  label: 'See all in the Agenda',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                    child: Center(
                      widthFactor: 1,
                      child: Text('See all', style: LoopdType.small.copyWith(color: c.review)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (question != null) Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: question),
          for (final task in shown) row(task),
          if (more > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                container: true,
                child: LoopdPressable(
                  key: TodayTasksCard.moreKey,
                  onTap: () => widget.onOpenAll(context),
                  label: '$more more in the Agenda',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 48, right: LoopdSpace.md),
                      child: Center(
                        widthFactor: 1,
                        child: Text('$more more', style: LoopdType.small.copyWith(color: c.textSecondary)),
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
