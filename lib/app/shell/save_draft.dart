import 'dart:async';

import 'package:command_parser/command_parser.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../core/database/app_database.dart';
import '../../core/errors/app_exception.dart';
import '../../core/ledger/ledger_engine.dart';
import '../../core/ledger/ledger_types.dart';
import '../../core/ledger/rupees.dart';
import '../../core/planner/notes_engine.dart';
import '../../core/planner/paid_expenses.dart';
import '../../core/planner/planner_types.dart';
import '../../core/planner/tasks_engine.dart';
import '../../core/settings/task_reminder_setting.dart';
import '../../core/travel/travel_engine.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../features/capture/capture.dart';
import '../../features/expenses/expenses.dart';

final _log = Logger('app.voice');

/// Saves [command] as its form would with nothing changed, after the owner
/// tapped Save on the listening screen, and says so with Undo. False when it
/// could not be saved. The screen has filled in the defaults and offers Save
/// only when nothing is missing (`VoiceEntry`).
Future<bool> saveDraft(BuildContext context, Command command, {DateTime Function() clock = DateTime.now}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final ledger = container.read(ledgerEngineProvider);
  final now = clock();
  void money(String id, String message, int paise) {
    if (!context.mounted) return;
    showDoneToast(
      context,
      ledger,
      ExpenseDone(id: id, revision: 1, message: message, undoneMessage: 'Removed ${formatRupees(paise)}'),
    );
  }

  void planner(String message, Future<Object?> Function() undo) {
    if (!context.mounted) return;
    showLoopdToast(context, message, action: 'Undo', onAction: () => unawaited(undo()));
  }

  try {
    switch (command) {
      case ExpenseCommand(:final amountPaise!, :final method!, :final categoryId!):
        final cash = method == PayMethod.cash;
        final accounts = cash
            ? const <LedgerAccount>[]
            : await ledger.accounts(method == PayMethod.card ? AccountKind.creditCard : AccountKind.bank);
        final account = accounts.where((one) => one.id == command.accountId).firstOrNull;
        final categories = await ledger.categories();
        final id = await ledger.recordExpense(
          amountPaise: amountPaise,
          method: switch (method) {
            PayMethod.upi => PaymentMethod.upi,
            PayMethod.card => PaymentMethod.creditCard,
            PayMethod.cash => PaymentMethod.cash,
          },
          fundingAccountId: cash ? SystemAccounts.cash : command.accountId!,
          categoryId: categoryId,
          occurredAt: paidWhen(command.date, command.minute, now) ?? now,
          merchant: command.shop,
          note: command.note,
          // A family card's payment is not the owner's spending.
          notMine: account?.forFamily ?? false,
        );
        // When it paid an Agenda payment, the toast says which one closed.
        final closed = await container.read(paidExpensesProvider).closedBy([id]);
        final category = categories.where((one) => one.id == categoryId).firstOrNull?.name ?? '';
        money(
          id,
          'Saved ${formatRupees(amountPaise)} · ${closed.isEmpty ? category : ClosedPayment.lines(closed)}',
          amountPaise,
        );
      case LoanCommand(:final amountPaise!, :final name!, :final accountId!):
        final id = await ledger.recordLoan(
          person: name,
          amountPaise: amountPaise,
          fromAccountId: accountId,
          occurredAt: paidWhen(command.date, command.minute, now) ?? now,
          about: command.about,
        );
        money(id, 'Lent ${formatRupees(amountPaise)} to $name', amountPaise);
      case RepaymentCommand(:final amountPaise, :final personId!, :final accountId!):
        final id = await ledger.recordRepayment(
          personId: personId,
          amountPaise: amountPaise,
          toAccountId: accountId,
          occurredAt: paidWhen(command.date, command.minute, now) ?? now,
        );
        money(id, 'Received ${formatRupees(amountPaise)} from ${command.name}', amountPaise);
      case TaskCommand(:final title, :final due, :final minute):
        final tasks = container.read(tasksEngineProvider);
        final lead = minute == null
            ? null
            : (await TaskReminderSettingStore(container.read(appDatabaseProvider)).load()).lead;
        final id = await tasks.add(TaskInput(title: title, due: taskDay(due ?? now), minute: minute, remind: lead));
        planner('Task added', () => tasks.delete(id));
      case NoteCommand(:final text):
        final notes = container.read(notesEngineProvider);
        final id = await notes.add(NoteInput(body: text));
        planner('Note saved', () => notes.delete(id));
      case TripCommand(day: _?):
        final travel = container.read(travelEngineProvider);
        final plan = tripPlan(command, now: now);
        final id = await travel.add(plan);
        planner('Saved to Tickets · ${plan.route}', () => travel.delete(id));
      default:
        return false;
    }
    return true;
  } on LedgerException catch (error) {
    _log.warning('save_failed code=${error.failure.name}');
  } on PlannerException catch (error) {
    _log.warning('save_failed code=${error.code}');
  } on TravelException catch (error) {
    _log.warning('save_failed code=${error.failure.name}');
  }
  return false;
}
