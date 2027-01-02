import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/bank_mailboxes.dart' show mailMayTellProvider;
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'agenda_line.dart';
import 'payment_rows.dart';
import 'providers/tasks_providers.dart';
import 'task_actions.dart';
import 'task_row.dart';
import 'task_sheet.dart';
import 'task_text.dart';

/// Today's Agenda card (mockup 45): how much is left today, then at most
/// three rows on a line, the most urgent first, and "N more". The order
/// (owner, 26 Dec 2026): payments not seen yet, payments due today, overdue
/// tasks, today's tasks, then payments due tomorrow. What was paid or ticked
/// today stays as a green tick while there is room. Today shows the card only
/// while something is due or a payment is due tomorrow
/// ([TaskLists.showOnToday]), or while there is a question about one (mockup
/// 26b), which is first.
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
    final paid = TaskLists.paidToday(tasks, now);
    final toPay = [...TaskLists.notSeen(tasks, now), ...TaskLists.toPay(tasks, now)];
    final rows = [...paid, ...toPay, ...overdue, ...TaskLists.today(tasks, now), ...tomorrow];
    // What is done stays in its place while there is room.
    final room = rows.length <= TodayTasksCard.maxRows;
    if (!room) rows.removeWhere((task) => task.isDone);
    final shown = rows.take(TodayTasksCard.maxRows).toList();
    final more = due - shown.where((task) => !task.isDone && !tomorrow.contains(task)).length;
    Widget row(Task task) => task.isPayment
        ? paymentRow(
            task,
            line: todayPaymentLine(task, now, checking: checking),
            keyPrefix: 'today-task-',
            minHeight: AgendaLineRow.minHeight,
            onLine: true,
            stays: room && !tomorrow.contains(task),
          )
        : TaskRow(
            key: ValueKey('today-task-${task.id}'),
            task: task,
            line: todayLine(task, now, all: tasks),
            overdue: overdue.contains(task),
            minHeight: AgendaLineRow.minHeight,
            onLine: true,
            onToggle: () => unawaited(toggleTask(context, ref, task)),
            onOpen: () => unawaited(showTaskSheet(context, task: task, clock: clock)),
          );
    final title = due > 0
        ? '$due left today'
        : tomorrow.isEmpty
        ? 'Nothing left today'
        : '${tomorrow.length} for tomorrow';
    final under = [
      if (due == 0 && tomorrow.isNotEmpty) 'nothing left today',
      if (toPay.isNotEmpty) '${formatRupees(TaskLists.sum(toPay))} to pay',
      if (paid.isNotEmpty) '${formatRupees(TaskLists.sum(paid))} paid',
      if (overdue.isNotEmpty) '${overdue.length} late',
    ].join(', ');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      decoration: BoxDecoration(color: AgendaLine.card(c), borderRadius: BorderRadius.circular(LoopdRadius.section)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Agenda', style: LoopdType.small.copyWith(color: c.notes)),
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
                      child: Text('See all', style: LoopdType.small.copyWith(color: c.notes)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Semantics(
            header: true,
            child: Text(
              title,
              style: LoopdType.display.copyWith(
                fontSize: 32,
                letterSpacing: -0.8,
                height: 1.2,
                color: c.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (under.isNotEmpty)
            Text(
              under[0].toUpperCase() + under.substring(1),
              style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
            ),
          if (question != null) Padding(padding: const EdgeInsets.only(top: 14), child: question),
          const SizedBox(height: LoopdSpace.sm),
          for (final (i, task) in shown.indexed)
            AgendaLineRow(
              key: ValueKey('line-${task.id}'),
              above: i == 0 ? null : shown[i - 1].isDone,
              below: i == shown.length - 1 && more <= 0 ? null : task.isDone,
              child: row(task),
            ),
          if (more > 0)
            AgendaLineRow(
              above: shown.isEmpty ? null : shown.last.isDone,
              below: null,
              child: Semantics(
                container: true,
                child: LoopdPressable(
                  key: TodayTasksCard.moreKey,
                  onTap: () => widget.onOpenAll(context),
                  label: '$more more in the Agenda',
                  child: SizedBox(
                    height: AgendaLineRow.minHeight,
                    child: Row(
                      children: [
                        const AgendaMoreCircle(),
                        const SizedBox(width: LoopdSpace.md),
                        Text('$more more', style: LoopdType.body.copyWith(color: c.textSecondary)),
                      ],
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
