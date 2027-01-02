import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/planner/paid_expenses.dart';
import '../../../core/planner/payment_matches.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/planner/repeat_questions.dart';
import '../../../core/planner/tasks_engine.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../expenses/expenses.dart' show expenseCategoriesProvider;
import 'payment_question.dart';
import 'payment_row.dart';
import 'task_sheet.dart';
import 'task_text.dart';

final _log = Logger('features.tasks');

/// Opens the expense form filled in for a payment, and says whether it was
/// saved. `app/` passes it in, as it joins the features.
typedef PayTask = Future<bool> Function(BuildContext context, Task payment);

/// The payment rows and what they do, for the Agenda and Today's card alike.
mixin PaymentRows<W extends ConsumerStatefulWidget> on ConsumerState<W>, SingleTickerProviderStateMixin<W> {
  PayTask get onPay;
  DateTime Function() get clock;

  /// Runs the Paid moment. It keeps its length with reduce motion on, so the
  /// tick can still be seen.
  late final AnimationController _moment;

  /// The row whose actions are open, and the one that was just paid.
  String? _expanded;
  Task? _paid;

  @override
  void initState() {
    super.initState();
    _moment = AnimationController(
      vsync: this,
      duration: PaidMoment.duration,
      animationBehavior: AnimationBehavior.preserve,
    );
  }

  @override
  void dispose() {
    _moment.dispose();
    super.dispose();
  }

  Widget paymentRow(
    Task payment, {
    required String line,
    required String keyPrefix,
    double minHeight = 60,
    bool onLine = false,
    bool stays = false,
  }) {
    final now = clock();
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    return PaymentRow(
      key: ValueKey('$keyPrefix${payment.id}'),
      payment: payment,
      category: categories.where((category) => category.id == payment.categoryId).firstOrNull,
      line: line,
      lineColor: isLongUnseen(payment, now) ? context.colors.review : null,
      isDue: !payment.isDone && !payment.isFromBank && !payment.due.isAfter(taskDay(now)),
      expanded: !payment.isDone && _expanded == payment.id && _paid == null,
      minHeight: minHeight,
      paid: _paid?.id == payment.id ? _moment : null,
      onLine: onLine,
      stays: stays,
      // A closed one opens its sheet, as a done task does. The bank's row
      // opens New payment filled in.
      onTap: payment.isFromBank
          ? () => unawaited(showTaskSheet(context, from: payment.bank, clock: clock))
          : payment.isDone
          ? () => _edit(payment)
          : () => setState(() => _expanded = _expanded == payment.id ? null : payment.id),
      onPay: () => unawaited(_pay(payment)),
      onSkip: () => unawaited(_skip(payment)),
      onEdit: () => _edit(payment),
    );
  }

  /// [before] paise, counting down by the payment just paid when [counts]
  /// says it is part of the amount.
  Widget countDown(int before, {required bool Function(Task payment) counts, required Widget Function(int) build}) {
    final paid = _paid;
    if (paid == null || !counts(paid)) return build(before);
    final due = paid.shownPaise!;
    return AnimatedBuilder(
      animation: _moment,
      builder: (context, _) {
        final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        final off = still ? 0 : (due / 100 * PaidMoment.count.transform(_moment.value)).round() * 100;
        return build(off >= due ? before - due : before - off);
      },
    );
  }

  /// The one question to ask now; null for none. "Was this it?" or "Which one
  /// was it?" (mockups 26b and 26c) comes before "Repeat?" (27 and 27b).
  Widget? questionCard({bool onCard = false}) {
    final now = clock();
    final question = ref.watch(paymentQuestionProvider).value;
    final repeat = ref.watch(repeatQuestionProvider(taskDay(now))).value;
    if (_paid != null) return null;
    if (question != null) {
      final only = question.only;
      return PaymentQuestionCard(
        title: only == null ? 'Which one was it?' : 'Was this ${only.title}?',
        line: questionLine(question, now),
        onCard: onCard,
        answers: [
          for (final payment in question.payments)
            (label: only == null ? payment.title : 'Yes', onTap: () => _accept(question, payment).ignore(), yes: true),
          (label: only == null ? 'Neither' : 'No', onTap: () => _refuse(question).ignore(), yes: false),
        ],
      );
    }
    if (repeat == null) return null;
    return PaymentQuestionCard(
      title: repeatTitle(repeat),
      line: repeatLine(repeat, now),
      onCard: onCard,
      answers: [
        (label: 'Yes', onTap: () => _repeat(repeat).ignore(), yes: true),
        (label: 'No', onTap: () => _neverRepeat(repeat).ignore(), yes: false),
      ],
    );
  }

  /// "Yes" adds the payment to the Agenda, and Undo asks again.
  Future<void> _repeat(RepeatQuestion question) async {
    final engine = ref.read(tasksEngineProvider);
    final page = ModalRoute.of(context)?.subtreeContext ?? context;
    final id = await engine.addRepeat(question);
    if (!page.mounted) return;
    showLoopdToast(
      page,
      '${question.name} added · next ${weekdayDate(question.next)}',
      action: 'Undo',
      onAction: () => unawaited(engine.undoRepeat(id, question.shopKey)),
    );
  }

  Future<void> _neverRepeat(RepeatQuestion question) async {
    final engine = ref.read(tasksEngineProvider);
    final page = ModalRoute.of(context)?.subtreeContext ?? context;
    await engine.refuseRepeat(question.shopKey);
    if (!page.mounted) return;
    showLoopdToast(
      page,
      'Won\'t ask about ${question.name} again',
      action: 'Undo',
      onAction: () => unawaited(engine.undoRefuseRepeat(question.shopKey)),
    );
  }

  /// The payment closes with that expense, and Undo asks again.
  Future<void> _accept(PaymentQuestion question, Task payment) async {
    final expenses = ref.read(paidExpensesProvider);
    final page = ModalRoute.of(context)?.subtreeContext ?? context;
    try {
      final closed = await expenses.accept(payment, question.expense);
      if (closed == null || !page.mounted) return;
      showLoopdToast(
        page,
        closed.line,
        action: 'Undo',
        onAction: () => unawaited(expenses.undoAccept(payment, question.expense.id)),
      );
    } on PlannerException catch (error) {
      // Paid or deleted in the meantime: the question goes by itself.
      _log.warning('payment_accept_failed code=${error.code}');
    }
  }

  Future<void> _refuse(PaymentQuestion question) async {
    final engine = ref.read(tasksEngineProvider);
    final page = ModalRoute.of(context)?.subtreeContext ?? context;
    await engine.refuseExpense(question.expense.id);
    if (!page.mounted) return;
    showLoopdToast(
      page,
      'Kept as normal spending',
      action: 'Undo',
      onAction: () => unawaited(engine.undoRefuse(question.expense.id)),
    );
  }

  void _edit(Task payment) => unawaited(showTaskSheet(context, task: payment, clock: clock));

  /// Opens the expense form. The payment closes only when that is saved, and
  /// only after its row has shown so.
  Future<void> _pay(Task payment) async {
    final expenses = ref.read(paidExpensesProvider);
    if (_paid != null || expenses.isPaying) return;
    expenses.hold(payment.id);
    try {
      final saved = await onPay(context, payment);
      if (!saved || !mounted) return;
      unawaited(HapticFeedback.lightImpact());
      setState(() {
        _paid = payment;
        _expanded = null;
      });
      await _moment.forward(from: 0).orCancel;
    } on TickerCanceled {
      // The page went away: the payment closes all the same.
    } finally {
      await expenses.release(payment.id);
      if (mounted) setState(() => _paid = null);
    }
  }

  Future<void> _skip(Task payment) async {
    final engine = ref.read(tasksEngineProvider);
    setState(() => _expanded = null);
    try {
      final skipped = await engine.skip(payment.id);
      if (!mounted) return;
      final next = skipped.next;
      showLoopdToast(
        context,
        next == null ? 'Skipped · ${payment.title}' : 'Skipped · next on ${weekdayDate(next)}',
        action: 'Undo',
        onAction: () => unawaited(engine.undoTick(skipped)),
      );
    } on PlannerException catch (error) {
      // Deleted or paid in the meantime: the list redraws without it.
      _log.warning('payment_skip_failed code=${error.code}');
    }
  }
}
