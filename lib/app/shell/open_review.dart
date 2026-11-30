import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/ledger/ledger_types.dart';
import '../../core/routing/route_paths.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../features/accounts/accounts.dart';
import '../../features/expenses/expenses.dart';
import '../../features/review/review.dart';

/// Opens a detected payment's Transaction details: the expense form in
/// review mode. The form belongs to Expenses and the Review Inbox to Review,
/// so `app/` joins the two (architecture rule 3). A card that is not saved
/// yet can be added from the form.
Future<void> openReviewItem(BuildContext context, String itemId) =>
    showExpenseSheet(context, reviewItemId: itemId, onAddAccount: addAccountFromReview);

/// Adds a bank or card from the Review Inbox, when there is none to pick.
Future<void> addAccountFromReview(BuildContext context, AccountKind kind) async {
  await showAddAccountSheet(context, kind: kind);
}

/// Opens the Review Inbox, unless it is open already. Every open page is
/// checked, because the URI does not include pushed ones.
void openReviewInbox(BuildContext context) {
  final open = GoRouter.of(context).routerDelegate.currentConfiguration.matches;
  if (!open.any((match) => match.matchedLocation == RoutePaths.review)) context.push(RoutePaths.review).ignore();
}

/// Opens the paste sheet, filled in with [text] when it was shared, and then
/// what the owner chose there. The expense form belongs to Expenses, so
/// `app/` joins the two.
Future<void> openPasteSheet(BuildContext context, {String text = ''}) async {
  final result = await showPasteSheet(context, text: text);
  if (result == null || !context.mounted) return;
  switch (result) {
    case PasteResult.added:
      openReviewInbox(context);
    case PasteResult.matched:
      showLoopdToast(context, 'You already added this expense');
    case PasteResult.addExpense:
      await showExpenseSheet(context, onAddAccount: addAccountFromReview);
  }
}

/// Opens the SMS setup sheet, then the Review Inbox if asked to.
Future<void> openSmsSetup(BuildContext context) async {
  final result = await showSmsSetupSheet(context);
  if (result == null || !context.mounted) return;
  final bank = result.bankCode;
  await context.push(bank == null ? RoutePaths.review : '${RoutePaths.review}?bank=$bank');
}
