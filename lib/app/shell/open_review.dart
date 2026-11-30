import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/ledger/ledger_types.dart';
import '../../core/routing/route_paths.dart';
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

/// Opens the SMS setup sheet, then the Review Inbox if asked to.
Future<void> openSmsSetup(BuildContext context) async {
  final result = await showSmsSetupSheet(context);
  if (result == null || !context.mounted) return;
  final bank = result.bankCode;
  await context.push(bank == null ? RoutePaths.review : '${RoutePaths.review}?bank=$bank');
}
