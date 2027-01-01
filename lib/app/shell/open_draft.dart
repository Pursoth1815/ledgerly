import 'dart:async';

import 'package:command_parser/command_parser.dart';
import 'package:flutter/widgets.dart';

import '../../core/ledger/ledger_types.dart';
import '../../features/accounts/accounts.dart';
import '../../features/capture/capture.dart';
import '../../features/expenses/expenses.dart';
import '../../features/lending/lending.dart';
import '../../features/tasks/tasks.dart';
import '../../features/tickets/tickets.dart';
import 'open_place.dart';
import 'open_planner.dart';
import 'open_review.dart';

/// Opens the form for a line typed in the capture sheet (Phase 10), filled
/// in with what the line said. Nothing is saved until that form's own Save
/// (proposal section 10: every command produces a draft you confirm). The
/// forms belong to their features, so `app/` joins them (architecture rule
/// 3).
void openDraft(BuildContext context, Command draft) => unawaited(switch (draft) {
  ExpenseCommand() => showExpenseSheet(
    context,
    onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind),
    draft: ExpenseDraft(
      amountPaise: draft.amountPaise,
      method: switch (draft.method) {
        PayMethod.upi => PaymentMethod.upi,
        PayMethod.card => PaymentMethod.creditCard,
        PayMethod.cash => PaymentMethod.cash,
        null => null,
      },
      accountId: draft.accountId,
      categoryId: draft.categoryId,
      merchant: draft.shop,
      note: draft.note,
      when: paidWhen(draft.date, draft.minute, DateTime.now()),
    ),
  ),
  LoanCommand() => showLendSheet(
    context,
    draft: LendDraft(
      name: draft.name,
      amountPaise: draft.amountPaise,
      about: draft.about,
      accountId: _account(draft.accountId),
      when: paidWhen(draft.date, draft.minute, DateTime.now()),
    ),
  ),
  RepaymentCommand() => showLendSheet(
    context,
    mode: LendMode.received,
    personId: draft.personId,
    draft: LendDraft(
      amountPaise: draft.amountPaise,
      accountId: _account(draft.accountId),
      when: paidWhen(draft.date, draft.minute, DateTime.now()),
    ),
  ),
  TaskCommand() => showTaskSheet(context, title: draft.title, due: draft.due, minute: draft.minute),
  NoteCommand() => openNewNote(context, text: draft.text),
  TripCommand() => showTripSheet(context, plan: tripPlan(draft, now: DateTime.now())),
  OpenCommand() => openPlace(context, draft),
  ReviewCommand() => openReviewCommand(context, draft),
  // A question is answered in the sheet, and a text tool copies its result
  // there: neither opens a form.
  Question() || ToolCommand() || ChoiceCommand() => Future<void>.value(),
});

/// The parser's Cash is the ledger's Cash.
String? _account(String? id) => id == cashAccountId ? SystemAccounts.cash : id;
