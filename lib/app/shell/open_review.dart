import 'package:command_parser/command_parser.dart' show ReviewCommand;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/capture_inbox/capture_inbox_engine.dart';
import '../../core/capture_inbox/capture_types.dart';
import '../../core/capture_inbox/repayment_matches.dart';
import '../../core/capture_inbox/ticket_types.dart';
import '../../core/ledger/ledger_engine.dart';
import '../../core/ledger/ledger_types.dart';
import '../../core/routing/route_paths.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../features/accounts/accounts.dart';
import '../../features/expenses/expenses.dart';
import '../../features/lending/lending.dart';
import '../../features/review/review.dart';
import '../../features/tickets/tickets.dart';
import 'open_accounts.dart';

/// Opens a detected payment's Transaction details: the expense form in
/// review mode. The form belongs to Expenses and the Review Inbox to Review,
/// so `app/` joins the two (architecture rule 3). A card that is not saved
/// yet can be added from the form.
///
/// Money sent to a person is asked about first (L5): lent or an expense?
/// When the owner owes anyone, it can also be money paid back (round 48).
/// Money back onto a card asks which purchase it was (30f). Any other payment
/// out can still be moved to Dues from the form, with
/// "Lent this to someone?" (round 31).
Future<void> openReviewItem(BuildContext context, String itemId) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final item = await container.read(captureInboxEngineProvider).getItem(itemId);
  if (!context.mounted) return;
  if (item != null && item.isCardRefund) return showRefundPickSheet(context, item);
  if (item != null && item.kind == InboxKind.spend && item.toPerson) {
    final accountId = item.accountId;
    final ledger = container.read(ledgerEngineProvider);
    final account = accountId == null ? null : await ledger.getAccount(accountId);
    final dues = await ledger.lending();
    if (!context.mounted) return;
    final match = matchPayBack(item, dues);
    final answer = await showLentOrExpenseSheet(context, item, account, owesAnyone: dues.owed.isNotEmpty, match: match);
    if (answer == null || !context.mounted) return;
    if (answer == PersonPayment.lent) return openLending(context, itemId);
    if (answer == PersonPayment.payBack) return openLending(context, itemId, personId: match?.id, payBack: true);
  }
  await showExpenseSheet(context, reviewItemId: itemId, onAddAccount: addAccountFromReview, onLent: openLending);
}

/// Opens a ticket SMS as "Check this ticket" (mockup T5): the trip sheet,
/// which belongs to Tickets, from the Review Inbox (architecture rule 3).
Future<void> openTicketReview(BuildContext context, TicketDraft draft) => showTicketReview(context, draft);

/// Opens the lending sheet for a detected payment: Add to Dues, or with
/// [personId] Record as repayment. With [received] and no [personId], who
/// paid is picked in the sheet (L3b). With [borrowed] it is money the owner
/// borrowed, and with [payBack] money they paid back to [personId], or to
/// someone picked in the sheet (round 48).
Future<void> openLending(
  BuildContext context,
  String itemId, {
  String? personId,
  bool received = false,
  bool borrowed = false,
  bool payBack = false,
}) => showLendSheet(
  context,
  mode: payBack
      ? LendMode.payBack
      : borrowed
      ? LendMode.borrow
      : received || personId != null
      ? LendMode.received
      : LendMode.lend,
  personId: personId,
  itemId: itemId,
);

/// Adds a bank or card from the expense form opened from the Review Inbox.
Future<void> addAccountFromReview(BuildContext context, AccountKind kind) async {
  await showAddAccountSheet(context, kind: kind);
}

/// Opens the Review Inbox, unless it is open already. Every open page is
/// checked, because the URI does not include pushed ones.
void openReviewInbox(BuildContext context) {
  final open = GoRouter.of(context).routerDelegate.currentConfiguration.matches;
  if (!open.any((match) => match.matchedLocation == RoutePaths.review)) context.push(RoutePaths.review).ignore();
}

/// Accepts or deletes [card] on the Review Inbox, where it is seen to go, with
/// Undo there (canvas 42e; owner, 1 Jan 2027).
void reviewSpoken(BuildContext context, String card, {required bool accept}) {
  final router = GoRouter.of(context);
  final to = RoutePaths.reviewSpoken(card, accept: accept);
  final open = router.routerDelegate.currentConfiguration.matches;
  final onTop = open.isNotEmpty && open.last.matchedLocation == RoutePaths.review;
  (onTop ? router.pushReplacement(to) : router.push(to)).ignore();
}

/// "accept the card bill" typed on the capture line: the one card it names, or
/// the Review Inbox to look for it. "clear the review" deletes all of them at
/// once, with one Undo.
Future<void> openReviewCommand(BuildContext context, ReviewCommand said) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (said.all) {
    final (:cleared, :kept, :undo) = await clearWaiting(container);
    if (!context.mounted) return;
    final asks = kept == 0 ? '' : '$kept ${kept == 1 ? 'needs' : 'need'} your answer';
    if (cleared == 0) {
      return showLoopdToast(context, kept == 0 ? 'Nothing is waiting for review' : asks, kind: LoopdToastKind.problem);
    }
    return showLoopdToast(
      context,
      ['Cleared $cleared from Review', if (kept > 0) asks].join(' · '),
      action: 'Undo',
      onAction: () async {
        try {
          await undo();
        } on Exception {
          if (context.mounted) showLoopdToast(context, 'Could not undo that', kind: LoopdToastKind.problem);
        }
      },
      kind: LoopdToastKind.deleted,
    );
  }
  final (:cards, :sure) = await findSpokenCards(container, [said], now: DateTime.now());
  if (!context.mounted) return;
  if (sure) return reviewSpoken(context, cards.single.id, accept: said.accept);
  if (cards.isEmpty) {
    return showLoopdToast(context, 'Nothing like that is waiting for review', kind: LoopdToastKind.problem);
  }
  openReviewInbox(context);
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
      showLoopdToast(context, 'You already added this payment', kind: LoopdToastKind.problem);
    case PasteResult.addExpense:
      await showExpenseSheet(context, onAddAccount: addAccountFromReview);
    case PasteResult.ticketUpdated:
      showLoopdToast(context, 'Added the conductor’s phone and bus number to your ticket');
  }
}

/// Opens the SMS setup sheet, then the Review Inbox if asked to.
Future<void> openSmsSetup(BuildContext context) async {
  final result = await showSmsSetupSheet(context);
  if (result == null || !context.mounted) return;
  final bank = result.bankCode;
  await context.push(bank == null ? RoutePaths.review : '${RoutePaths.review}?bank=$bank');
}

/// Opens the Bank emails sheet (E7 to E11), then Accounts and cards if asked
/// to add an alert email: Accounts belongs to another feature, so `app/`
/// joins the two (architecture rule 3).
Future<void> openBankEmails(BuildContext context) async {
  final result = await showBankEmailSheet(context);
  if (result == BankEmailResult.openAccounts && context.mounted) await openAccountsSheet(context);
}
