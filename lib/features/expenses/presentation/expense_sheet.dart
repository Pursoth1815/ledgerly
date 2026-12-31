import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/paid_expenses.dart';
import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/components/loopd_switch.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import 'amount_input.dart';
import 'category_sheet.dart';
import 'delete_refunded_sheet.dart';
import 'form_parts.dart';
import 'providers/expense_providers.dart';
import 'refund_sheet.dart' show showRefundSheet;
import 'spending_parts.dart' show categoryLook;
import 'split_sheet.dart';
import 'when_text.dart';

/// Opens a form for a bank account or card from inside the expense form,
/// when there is none yet. `app/` passes it in, because adding an account
/// belongs to Accounts and cards (architecture rule 3).
typedef AddAccountAction = Future<void> Function(BuildContext context, AccountKind kind);

/// Opens the lending sheet for a detected payment, from "Lent this to
/// someone?" in Transaction details. `app/` passes it in, because Lending
/// is another feature (architecture rule 3).
typedef LendAction = Future<void> Function(BuildContext context, String itemId);

/// Opens the expense form as a tall sheet (mockup `AddExpense.dc.html`,
/// screens 3, 3b and 3c; owner, 18 Nov 2026: a sheet, not a page). With no
/// [expenseId] it adds an expense; with one it edits that expense and offers
/// Delete. With a [reviewItemId] it is the Review Inbox's Transaction
/// details (screen 2b): the detected payment, to correct and save, or to
/// delete from the inbox. After a save or a delete, a toast offers Undo.
/// What a new expense starts with, from a line typed in the capture sheet
/// (Phase 10). Anything null keeps the form's own default.
class ExpenseDraft {
  const ExpenseDraft({
    this.id,
    this.amountPaise,
    this.method,
    this.accountId,
    this.categoryId,
    this.merchant,
    this.note,
    this.date,
  });

  /// The id the expense is saved with, so whoever opened the form can find
  /// it, such as an Agenda payment (Phase 12, part 1).
  final String? id;
  final int? amountPaise;
  final PaymentMethod? method;

  /// Null for the default account or card of [method].
  final String? accountId;
  final String? categoryId;
  final String? merchant;
  final String? note;

  /// The day it was paid; the form keeps the time it opened at. Null for
  /// now.
  final DateTime? date;
}

Future<void> showExpenseSheet(
  BuildContext context, {
  String? expenseId,
  String? reviewItemId,
  ExpenseDraft? draft,
  AddAccountAction? onAddAccount,
  LendAction? onLent,
  DateTime Function() clock = DateTime.now,
}) async {
  final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
  final done = await showLoopdSheet<Object>(
    context: context,
    tall: true,
    builder: (_) => ExpenseSheet(
      expenseId: expenseId,
      reviewItemId: reviewItemId,
      draft: draft,
      onAddAccount: onAddAccount,
      canLend: onLent != null,
      clock: clock,
    ),
  );
  if (!context.mounted) return;
  switch (done) {
    case ExpenseDone():
      showDoneToast(context, ledger, done);
    case _LendInstead() when onLent != null && reviewItemId != null:
      await onLent(context, reviewItemId);
  }
}

/// What the form closes with when "Lent this to someone?" is tapped.
class _LendInstead {
  const _LendInstead();
}

/// Says what a money form did, with Undo.
void showDoneToast(BuildContext context, LedgerEngine ledger, ExpenseDone done) => showLoopdToast(
  context,
  done.message,
  kind: done.message.startsWith('Deleted') ? LoopdToastKind.deleted : LoopdToastKind.done,
  action: 'Undo',
  onAction: () async {
    String result;
    var kind = LoopdToastKind.done;
    try {
      final undo = done.undo;
      if (undo != null) {
        await undo();
      } else {
        await ledger.undo(done.id, expectedRevision: done.revision);
      }
      result = done.undoneMessage;
    } on LedgerException catch (error) {
      result = error.failure == LedgerFailure.changedSince
          ? 'It has changed since, so it cannot be undone'
          : 'Could not undo that';
      kind = LoopdToastKind.problem;
    } on InboxException {
      result = 'Could not undo that';
      kind = LoopdToastKind.problem;
    }
    if (context.mounted) showLoopdToast(context, result, kind: kind);
  },
);

/// What the sheet did, for the toast and its Undo: the expense, the revision
/// the change made, and what to say before and after an undo.
class ExpenseDone {
  const ExpenseDone({
    required this.id,
    required this.revision,
    required this.message,
    required this.undoneMessage,
    this.undo,
  });

  /// Undoes it another way than the ledger's undo, such as putting a
  /// confirmed payment back in the Review Inbox.
  final Future<void> Function()? undo;

  final String id;
  final int revision;
  final String message;
  final String undoneMessage;
}

/// The expense form: the amount, who was paid, when, a note, the method
/// (UPI, Credit Card or Cash) with its account or card, and the category,
/// with one green Save button. One widget adds and edits; the Review Inbox
/// will use it too (Phase 3).
///
/// Nothing is drawn until every list has loaded, so the form never fills in
/// in steps.
class ExpenseSheet extends ConsumerStatefulWidget {
  const ExpenseSheet({
    this.expenseId,
    this.reviewItemId,
    this.draft,
    this.onAddAccount,
    this.canLend = false,
    this.clock = DateTime.now,
    super.key,
  });

  final String? expenseId;

  /// A detected payment in the Review Inbox, to check and save.
  final String? reviewItemId;

  /// What a new expense starts with; nothing is saved until Save.
  final ExpenseDraft? draft;
  final AddAccountAction? onAddAccount;

  /// Shows "Lent this to someone?" on a detected payment out (round 31).
  final bool canLend;
  final DateTime Function() clock;

  static const amountFieldKey = ValueKey('expense-amount');
  static const merchantFieldKey = ValueKey('expense-merchant');
  static const noteFieldKey = ValueKey('expense-note');
  static const whenKey = ValueKey('expense-when');
  static const formKey = ValueKey('expense-form');
  static const lentKey = ValueKey('expense-lent');
  static const splitKey = ValueKey('expense-split');
  static const notMineKey = ValueKey('expense-not-mine');

  @override
  ConsumerState<ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<ExpenseSheet> {
  final _amount = TextEditingController();
  final _merchant = TextEditingController();
  final _note = TextEditingController();

  late DateTime _when = _minute(widget.clock());
  PaymentMethod _method = PaymentMethod.upi;

  /// The account or card picked by hand; null means "the default".
  String? _accountId;
  String? _categoryId;

  /// The expense being edited, once loaded.
  ExpenseRecord? _original;

  /// The friends the bill is split with (round 49); empty when it is not.
  SplitPlan _split = const SplitPlan([]);

  /// "Not my spending" as the owner set it, or as it was saved; null follows
  /// the account or card: on when it is used for family (30a).
  bool? _notMineSet;

  /// A split bill is the owner's: their share is their own.
  bool _notMine(LedgerAccount? account) => _split.isEmpty && (_notMineSet ?? account?.forFamily ?? false);

  /// Its account or card when that has been removed since, so it can still
  /// be shown and kept.
  LedgerAccount? _removedAccount;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.expenseId != null;

  /// The detected payment being reviewed, once loaded.
  InboxItem? _reviewItem;

  bool get _reviewing => widget.reviewItemId != null;

  /// A payment out can be moved to Lending; a card bill adjustment cannot.
  bool get _canLend => switch (_reviewItem) {
    final item? => widget.canLend && item.kind == InboxKind.spend && !item.isBillAdjustment,
    null => false,
  };

  /// Any expense can be split, and a detected payment out; a card bill
  /// adjustment cannot (round 49).
  bool get _canSplit => switch (_reviewItem) {
    final item? => item.kind == InboxKind.spend && !item.isBillAdjustment,
    null => !_reviewing,
  };

  static DateTime _minute(DateTime at) => DateTime(at.year, at.month, at.day, at.hour, at.minute);

  @override
  void initState() {
    super.initState();
    for (final field in [_merchant, _note]) {
      field.addListener(() => setState(() => _error = null));
    }
    // Equal shares follow the bill.
    _amount.addListener(
      () => setState(() {
        _error = null;
        if (!_split.isEmpty) _split = _split.forBill(parseRupees(_amount.text) ?? 0);
      }),
    );
    if (_editing) _load();
    if (_reviewing) _loadReview();
    if (widget.draft case final draft? when !_editing && !_reviewing) {
      if (draft.amountPaise case final paise?) _amount.text = amountFieldText(paise);
      _merchant.text = draft.merchant ?? '';
      _note.text = draft.note ?? '';
      _method = draft.method ?? _method;
      _accountId = draft.accountId;
      _categoryId = draft.categoryId;
      if (draft.date case final day?) _when = DateTime(day.year, day.month, day.day, _when.hour, _when.minute);
    }
  }

  /// Fills the form with what the message said. Whatever it did not say
  /// stays empty for the owner to choose; nothing is guessed (CLAUDE.md).
  Future<void> _loadReview() async {
    setState(() => _loading = true);
    final item = await ref.read(captureInboxEngineProvider).getItem(widget.reviewItemId!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (item == null) {
        _error = 'This payment is no longer in the Review Inbox.';
        return;
      }
      _reviewItem = item;
      _amount.text = amountFieldText(item.amountPaise);
      _merchant.text = item.payee ?? '';
      _when = item.occurredAt;
      _method = item.method?.shownAs ?? PaymentMethod.upi;
      _accountId = item.accountId;
      _categoryId = item.categoryId;
      _error = null;
    });
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final ledger = ref.read(ledgerEngineProvider);
    final expense = await ledger.getExpense(widget.expenseId!);
    final account = expense == null ? null : await ledger.getAccount(expense.fundingAccountId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (expense == null) {
        _error = 'This expense no longer exists.';
        return;
      }
      _original = expense;
      _notMineSet = expense.notMine;
      final friends = [
        for (final share in expense.shares)
          SplitFriend(
            name: share.person,
            amountPaise: share.amountPaise,
            paidBackPaise: share.paidBackPaise,
            savedPaise: share.amountPaise,
          ),
      ];
      final equal = SplitPlan.equally(expense.billPaise, friends);
      _split = SplitPlan(
        friends,
        equal: [for (final f in equal.friends) f.amountPaise].join() == [for (final f in friends) f.amountPaise].join(),
      );
      _amount.text = amountFieldText(expense.billPaise);
      _merchant.text = expense.merchant ?? '';
      _note.text = expense.note ?? '';
      _when = expense.occurredAt;
      _method = expense.method.shownAs;
      _accountId = expense.fundingAccountId;
      _categoryId = expense.categoryId;
      _error = null;
      if (account != null && account.kind != AccountKind.cash) {
        _removedAccount = account; // kept only if it is missing from the live list
      }
    });
  }

  /// Holds the focus while no field should have it, such as on the way to
  /// and back from New category, so returning does not reopen the number
  /// pad on the amount.
  final _restingFocus = FocusNode(debugLabel: 'expense-resting', skipTraversal: true);

  @override
  void dispose() {
    _restingFocus.dispose();
    _amount.dispose();
    _merchant.dispose();
    _note.dispose();
    super.dispose();
  }

  /// The accounts or cards offered for [_method], with the edited expense's
  /// removed one added, so it still shows.
  List<LedgerAccount> _choices(List<LedgerAccount> live) {
    final removed = _removedAccount;
    if (removed == null || removed.kind != _method.fundingKind || live.any((a) => a.id == removed.id)) return live;
    return [...live, removed];
  }

  /// The chosen account or card: the one picked, else the default, else the
  /// only one there is.
  String? _chosen(List<LedgerAccount> choices) {
    if (_method == PaymentMethod.cash) return SystemAccounts.cash;
    if (_accountId != null && choices.any((a) => a.id == _accountId)) return _accountId;
    // A detected payment whose account is not known waits for a choice.
    if (_reviewing) return null;
    final defaults = choices.where((a) => a.isDefault);
    if (defaults.isNotEmpty) return defaults.first.id;
    return choices.length == 1 ? choices.single.id : null;
  }

  /// Adds a category from the form and chooses it.
  Future<void> _newCategory() async {
    // Close the number pad and wait until it is down, so the name field
    // opens the letter keyboard afresh; switching in one go leaves some
    // keyboards (Gboard on the owner's phone) on numbers.
    _restingFocus.requestFocus();
    final view = View.of(context);
    for (var i = 0; i < 20 && view.viewInsets.bottom > 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    if (!mounted) return;
    final id = await showNewCategorySheet(context);
    if (id == null || !mounted) return;
    setState(() {
      _categoryId = id;
      _error = null;
    });
  }

  /// Opens Split for the amount typed (round 49, SP2).
  Future<void> _openSplit({required int? billPaise, required String? fundingId, required String categoryName}) async {
    FocusScope.of(context).unfocus();
    if (billPaise == null || billPaise <= 0) {
      showLoopdToast(context, 'Type the amount first', kind: LoopdToastKind.problem);
      return;
    }
    final ledger = ref.read(ledgerEngineProvider);
    final account = fundingId == null || _method == PaymentMethod.cash ? null : await ledger.getAccount(fundingId);
    if (!mounted) return;
    final merchant = _merchant.text.trim();
    final method = switch (_method) {
      PaymentMethod.creditCard => 'Credit Card',
      PaymentMethod.cash => 'Cash',
      _ => 'UPI',
    };
    final about = [
      if (merchant.isNotEmpty) merchant,
      method,
      if (account != null) [account.nickname, if (account.last4 != null) '••${account.last4}'].join(' '),
    ].join(' · ');
    final plan = await showSplitSheet(
      context,
      billPaise: billPaise,
      plan: _split.isEmpty ? SplitPlan.equally(billPaise, const []) : _split.forBill(billPaise),
      about: about,
      categoryName: categoryName,
      cardName: _method == PaymentMethod.creditCard ? account?.nickname : null,
      saved: _original?.shares.isNotEmpty ?? false,
    );
    if (plan == null || !mounted) return;
    setState(() {
      _split = plan;
      _error = null;
    });
  }

  Future<void> _pickWhen() async {
    FocusScope.of(context).unfocus();
    final now = widget.clock();
    final date = await showDatePicker(
      context: context,
      initialDate: _when.isAfter(now) ? now : _when,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (time == null || !mounted) return;
    setState(() {
      _when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _error = null;
    });
  }

  Future<void> _save({
    required int amountPaise,
    required String fundingId,
    required String categoryName,
    required bool notMine,
  }) async {
    final ledger = ref.read(ledgerEngineProvider);
    final original = _original;
    // A split bill: the amount typed is the whole bill, and what is saved as
    // spending is the owner's share (round 49).
    final shares = [
      for (final friend in _split.friends) BillShare(person: friend.name, amountPaise: friend.amountPaise),
    ];
    final split = shares.isNotEmpty;
    final saved = split
        ? 'Saved ${formatRupees(amountPaise)} · $categoryName · split with ${shares.length}'
        : 'Saved ${formatRupees(amountPaise)} · $categoryName';
    // An SMS-only method, such as debit card, shows as UPI. It is kept as
    // stored unless the method was changed here.
    final keep = original != null && original.method.shownAs == _method;
    final method = keep ? original.method : _method;
    final channel = keep ? original.channel : null;
    String? text(TextEditingController field) => field.text.trim().isEmpty ? null : field.text.trim();
    // When it paid an Agenda payment, the toast says which one closed.
    final paid = ref.read(paidExpensesProvider);
    Future<String> said(String id) async {
      final closed = await paid.closedBy([id]);
      return closed.isEmpty ? saved : 'Saved ${formatRupees(amountPaise)} · ${ClosedPayment.lines(closed)}';
    }

    setState(() => _saving = true);
    try {
      final ExpenseDone done;
      final item = _reviewItem;
      if (item != null) {
        final inbox = ref.read(captureInboxEngineProvider);
        final id = await inbox.confirm(
          item.id,
          expense: InboxExpense(
            amountPaise: amountPaise,
            // The bank-only method the message named stays, unless changed.
            method: item.method != null && item.method!.shownAs == _method ? item.method! : _method,
            fundingAccountId: fundingId,
            categoryId: _categoryId!,
            occurredAt: _when,
            merchant: text(_merchant),
            note: text(_note),
            channel: item.method?.shownAs == _method ? item.channel : null,
            notMine: notMine,
          ),
          split: shares,
        );
        done = ExpenseDone(
          id: id,
          revision: 1,
          message: await said(id),
          undoneMessage: 'Back in the Review Inbox',
          undo: () => inbox.undoConfirm(item.id),
        );
      } else if (original == null) {
        final id = split
            ? await ledger.recordSplit(
                billPaise: amountPaise,
                method: method,
                fundingAccountId: fundingId,
                categoryId: _categoryId!,
                occurredAt: _when,
                merchant: text(_merchant),
                note: text(_note),
                channel: channel,
                shares: shares,
                id: widget.draft?.id,
              )
            : await ledger.recordExpense(
                amountPaise: amountPaise,
                method: method,
                fundingAccountId: fundingId,
                categoryId: _categoryId!,
                occurredAt: _when,
                merchant: text(_merchant),
                note: text(_note),
                channel: channel,
                id: widget.draft?.id,
                notMine: notMine,
              );
        done = ExpenseDone(
          id: id,
          revision: 1,
          message: await said(id),
          undoneMessage: 'Removed ${formatRupees(amountPaise)}',
        );
      } else {
        if (split || original.shares.isNotEmpty) {
          await ledger.editSplit(
            original.id,
            billPaise: amountPaise,
            method: method,
            fundingAccountId: fundingId,
            categoryId: _categoryId!,
            occurredAt: _when,
            merchant: text(_merchant),
            note: text(_note),
            channel: channel,
            shares: shares,
          );
        } else {
          await ledger.editExpense(
            original.id,
            amountPaise: amountPaise,
            method: method,
            fundingAccountId: fundingId,
            categoryId: _categoryId!,
            occurredAt: _when,
            merchant: text(_merchant),
            note: text(_note),
            channel: channel,
            notMine: notMine,
          );
        }
        if (_categoryId != original.categoryId) {
          await ref.read(captureInboxEngineProvider).learnCategory(original.id, _categoryId!);
        }
        done = ExpenseDone(
          id: original.id,
          revision: original.revision + 1,
          message: 'Saved changes',
          undoneMessage: 'Change undone',
        );
      }
      if (mounted) Navigator.of(context).pop(done);
    } on LedgerException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _failureText(error.failure);
      });
    } on InboxException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'This payment was already dealt with.';
      });
    }
  }

  /// Delete from inbox: the payment is not saved; Undo brings it back.
  Future<void> _deleteFromInbox() async {
    final item = _reviewItem!;
    final inbox = ref.read(captureInboxEngineProvider);
    setState(() => _saving = true);
    try {
      await inbox.deleteItem(item.id);
    } on InboxException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'This payment was already dealt with.';
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop(
      ExpenseDone(
        id: item.transactionId,
        revision: 0,
        message: 'Deleted from inbox',
        undoneMessage: 'Back in the Review Inbox',
        undo: () => inbox.restore(item.id),
      ),
    );
  }

  Future<void> _delete() async {
    final original = _original!;
    final ledger = ref.read(ledgerEngineProvider);
    FocusScope.of(context).unfocus();
    // A purchase with refunds goes only together with them, once you have
    // seen them and said so (proposal section 13).
    final refunds = await ledger.refundsOf(original.id);
    if (refunds.isNotEmpty) {
      final lines = <RefundLine>[
        for (final refund in refunds)
          (
            refund: refund,
            accountName: refund.destinationAccountId == SystemAccounts.cash
                ? 'Cash'
                : (await ledger.getAccount(refund.destinationAccountId))?.nickname ?? 'Removed account',
          ),
      ];
      if (!mounted) return;
      final categories = ref.read(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
      final sure = await showDeleteRefundedSheet(
        context,
        name: original.merchant ?? categoryLook(original.categoryId, categories).name,
        amountPaise: original.amountPaise,
        refunds: lines,
        now: widget.clock(),
      );
      if (!sure) return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      await ledger.delete(original.id, withRefunds: refunds.isNotEmpty);
      if (!mounted) return;
      final amount = formatRupees(original.billPaise);
      final extra = switch (refunds.length) {
        0 => original.shares.isEmpty ? '' : ' and its split',
        1 => ' and its refund',
        _ => ' and its ${refunds.length} refunds',
      };
      Navigator.of(context).pop(
        ExpenseDone(
          id: original.id,
          revision: original.revision + 1,
          message: 'Deleted $amount$extra',
          undoneMessage: 'Brought back $amount$extra',
        ),
      );
    } on LedgerException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _failureText(error.failure);
      });
    }
  }

  static String _failureText(LedgerFailure failure) => switch (failure) {
    LedgerFailure.accountRemoved => 'That account was removed. Pick another one.',
    LedgerFailure.hasLiveRefunds => 'This expense has refunds. Delete them first.',
    LedgerFailure.refundExceedsOriginal => 'Its refunds already add up to more than that amount.',
    LedgerFailure.notFound => 'This expense no longer exists.',
    LedgerFailure.loanHasRepayments => 'Someone in the split has paid you back. Delete that in Dues first.',
    LedgerFailure.moreThanOwed => 'A share can’t be less than what that friend paid back.',
    LedgerFailure.beforeLoan => 'Someone paid back their share before that day. Pick a later day.',
    LedgerFailure.invalidSplit => 'Your share must be more than ₹0.',
    _ => 'Could not save. Check the amount, the account and the category.',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final banksAsync = ref.watch(accountsOfKindProvider(AccountKind.bank));
    final cardsAsync = ref.watch(accountsOfKindProvider(AccountKind.creditCard));
    final categoriesAsync = ref.watch(expenseCategoriesProvider);
    final all = [banksAsync, cardsAsync, categoriesAsync];
    final failed = all.any((a) => a.hasError);
    final ready =
        all.every((a) => a.hasValue) &&
        !_loading &&
        (!_editing || _original != null) &&
        (!_reviewing || _reviewItem != null);

    final accent = switch (_method) {
      PaymentMethod.creditCard => c.creditCard,
      PaymentMethod.cash => c.cash,
      _ => c.money,
    };
    final amountPaise = parseRupees(_amount.text);
    final validAmount = amountPaise != null && amountPaise > 0;
    final splitProblem = validAmount ? _split.problem(amountPaise) : null;
    final future = _when.isAfter(widget.clock());
    final message = future ? 'That time is still to come. Pick a time that has passed.' : _error ?? splitProblem;

    Widget body;
    String? fundingId;
    var categoryName = '';
    var notMine = false;
    if (failed) {
      body = const Align(
        alignment: Alignment.topCenter,
        child: LoopdErrorNote('The form could not be loaded. Close this and open it again.'),
      );
    } else if (!ready) {
      body = _error == null
          ? const _FormLoading()
          : Align(alignment: Alignment.topCenter, child: LoopdErrorNote(_error!));
    } else {
      final list = _method == PaymentMethod.creditCard ? cardsAsync.requireValue : banksAsync.requireValue;
      final choices = _choices(list);
      // Only an account that is gone from the list is tagged Removed.
      final removedId = switch (_removedAccount) {
        final removed? when !list.any((a) => a.id == removed.id) => removed.id,
        _ => null,
      };
      fundingId = _chosen(choices);
      final account = choices.where((a) => a.id == fundingId).firstOrNull;
      notMine = _notMine(account);
      // It is lent, split or not the owner's: never two of them.
      final canLend = _canLend && _split.isEmpty && !notMine;
      final canSplit = _canSplit && !notMine;
      final categories = categoriesAsync.requireValue;
      categoryName = categories.where((k) => k.id == _categoryId).firstOrNull?.name ?? '';
      body = ListView(
        key: ExpenseSheet.formKey,
        padding: const EdgeInsets.only(bottom: LoopdSpace.lg),
        children: [
          AmountField(
            fieldKey: ExpenseSheet.amountFieldKey,
            controller: _amount,
            accent: accent,
            autofocus: !_editing && !_reviewing,
            below: notMine
                ? Text(
                    _method == PaymentMethod.creditCard
                        ? 'Only in ${account?.nickname ?? 'the card'}’s bill'
                        : 'Not counted in your spending',
                    style: LoopdType.small.copyWith(color: accent, fontWeight: FontWeight.w700),
                  )
                : _split.isEmpty || !validAmount
                ? null
                : Text(
                    'Your share ${formatRupees(_split.ownPaise(amountPaise))} · '
                    '${formatRupees(_split.friendsPaise)} to Dues',
                    style: LoopdType.small.copyWith(color: c.money, fontWeight: FontWeight.w700),
                  ),
          ),
          if (canLend) ...[
            const SizedBox(height: 18),
            _LentCard(onTap: _saving ? null : () => Navigator.of(context).pop(const _LendInstead())),
          ],
          if (canSplit) ...[
            SizedBox(height: canLend ? 10 : 18),
            _SplitCard(
              plan: _split,
              onTap: _saving
                  ? null
                  : () => _openSplit(billPaise: amountPaise, fundingId: fundingId, categoryName: categoryName),
            ),
          ],
          if (_split.isEmpty) ...[
            SizedBox(height: canLend || canSplit ? 10 : 18),
            _NotMineCard(
              value: notMine,
              accent: accent,
              tint: switch (_method) {
                PaymentMethod.creditCard => c.creditCardTint,
                PaymentMethod.cash => c.cashTint,
                _ => c.moneyTint,
              },
              sub: notMine && account != null && account.forFamily
                  ? '${account.nickname} is used for family'
                  : _method == PaymentMethod.creditCard
                  ? 'For family · only in the card’s bill'
                  : 'For family · not in your totals',
              onChanged: _saving ? null : (value) => setState(() => _notMineSet = value),
            ),
          ],
          const SizedBox(height: 22),
          DetailsCard(
            name: _merchant,
            nameLabel: 'Paid to',
            nameHint: 'Optional, e.g. Swiggy',
            nameKey: ExpenseSheet.merchantFieldKey,
            note: _note,
            noteKey: ExpenseSheet.noteFieldKey,
            whenKey: ExpenseSheet.whenKey,
            whenLabel: whenText(_when, now: widget.clock()),
            onWhen: _pickWhen,
          ),
          const SizedBox(height: 22),
          FormSectionTitle('Paid with'),
          const SizedBox(height: 10),
          LoopdSegmented<PaymentMethod>(
            segments: [
              LoopdSegment(value: PaymentMethod.upi, label: 'UPI', color: c.money),
              LoopdSegment(value: PaymentMethod.creditCard, label: 'Credit Card', color: c.creditCard),
              LoopdSegment(value: PaymentMethod.cash, label: 'Cash', color: c.cash),
            ],
            selected: _method,
            onChanged: (method) => setState(() {
              if (method == _method) return;
              _method = method;
              _accountId = null;
              _error = null;
            }),
          ),
          const SizedBox(height: 10),
          if (_method == PaymentMethod.cash)
            const _CashChoice()
          else
            _AccountList(
              accounts: choices,
              chosenId: fundingId,
              removedId: removedId,
              isCard: _method == PaymentMethod.creditCard,
              accent: accent,
              onPick: (id) => setState(() {
                _accountId = id;
                _error = null;
              }),
              onAdd: widget.onAddAccount == null ? null : () => widget.onAddAccount!(context, _method.fundingKind),
            ),
          const SizedBox(height: 22),
          FormSectionTitle('Category'),
          const SizedBox(height: 10),
          _CategoryGrid(
            categories: categories,
            chosenId: _categoryId,
            onPick: (id) => setState(() {
              _categoryId = id;
              _error = null;
            }),
            onNew: categories.length >= LedgerEngine.categoryMax
                ? () => showLoopdToast(context, CategorySheet.fullMessage, kind: LoopdToastKind.problem)
                : _newCategory,
          ),
          if (_reviewItem != null) ...[
            if (_reviewItem!.body != null) ...[
              const SizedBox(height: 22),
              FormSectionTitle(
                'Original message · ${_reviewItem!.isPasted
                    ? 'pasted'
                    : _reviewItem!.isEmail
                    ? 'email'
                    : _reviewItem!.senderCode ?? 'SMS'}',
              ),
              const SizedBox(height: 10),
              _OriginalMessage(_reviewItem!.body!),
            ],
            const SizedBox(height: LoopdSpace.xxl),
            Semantics(
              container: true,
              child: LoopdButton(
                label: 'Delete from inbox',
                style: LoopdButtonStyle.danger,
                onTap: _saving ? null : _deleteFromInbox,
              ),
            ),
          ],
          if (_original != null) ...[
            const SizedBox(height: 22),
            const FormSectionTitle('Refunds'),
            const SizedBox(height: 10),
            _Refunds(
              expense: _original!,
              enabled: !_saving,
              onAdd: () => showRefundSheet(context, expenseId: _original!.id, clock: widget.clock),
              onOpen: (id) => showRefundSheet(context, expenseId: _original!.id, refundId: id, clock: widget.clock),
              now: widget.clock(),
            ),
            const SizedBox(height: LoopdSpace.lg),
            Semantics(
              container: true,
              child: LoopdButton(
                label: 'Delete expense',
                style: LoopdButtonStyle.danger,
                onTap: _saving ? null : _delete,
              ),
            ),
          ],
        ],
      );
    }

    final canSave =
        ready && validAmount && splitProblem == null && fundingId != null && _categoryId != null && !future && !_saving;
    final title = _reviewing ? 'Transaction details' : (_editing ? 'Edit expense' : 'Add expense');
    return Focus(
      focusNode: _restingFocus,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
                ),
              ),
              LoopdRoundButton(
                icon: Icons.close_rounded,
                label: 'Close',
                size: 40,
                background: c.surfaceRaised,
                foreground: c.textPrimary,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: LoopdSpace.md),
          Expanded(
            child: AnimatedSwitcher(duration: LoopdMotion.of(context).quick, child: body),
          ),
          // Kept above the button, so a problem is never off screen.
          if (ready && message != null) ...[
            const SizedBox(height: LoopdSpace.sm),
            LoopdErrorNote(message),
            const SizedBox(height: LoopdSpace.sm),
          ],
          Divider(height: 1, thickness: 1, color: c.line),
          const SizedBox(height: 14),
          LoopdButton(
            // A split bill is saved whole: it is all spending until paid back.
            label: validAmount ? 'Save ${formatRupees(amountPaise)}' : 'Save',
            onTap: canSave
                ? () => _save(
                    amountPaise: amountPaise,
                    fundingId: fundingId!,
                    categoryName: categoryName,
                    notMine: notMine,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

/// The form's own shape while it loads (owner, 12 Dec 2026): the amount, the
/// details card, Paid with and its accounts, then the category tiles,
/// filling the sheet as the form will.
class _FormLoading extends StatelessWidget {
  const _FormLoading();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget label(double width) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: LoopdSkeleton.line(width: width, height: 12),
    );
    Widget detailRow(double width) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          const LoopdSkeleton.circle(size: 22),
          const SizedBox(width: 14),
          LoopdSkeleton.line(width: width, height: 14),
        ],
      ),
    );
    return LoopdShimmer(
      label: 'Loading the form',
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: LoopdSpace.md),
            const Center(child: LoopdSkeleton(width: 170, height: 52, radius: 14)),
            const SizedBox(height: 26),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(LoopdRadius.section),
              ),
              child: Column(
                children: [
                  detailRow(130),
                  Divider(height: 1, color: c.line),
                  detailRow(90),
                  Divider(height: 1, color: c.line),
                  detailRow(150),
                ],
              ),
            ),
            const SizedBox(height: 22),
            label(76),
            const SizedBox(height: 10),
            const LoopdSkeleton(height: 48, radius: 24),
            const SizedBox(height: 12),
            const Row(
              children: [
                Expanded(child: LoopdSkeleton(height: 56, radius: LoopdRadius.inner)),
                SizedBox(width: 10),
                Expanded(child: LoopdSkeleton(height: 56, radius: LoopdRadius.inner)),
              ],
            ),
            const SizedBox(height: 22),
            label(70),
            const SizedBox(height: 10),
            for (var row = 0; row < 2; row++) ...[
              if (row > 0) const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    const Expanded(child: LoopdSkeleton(height: 78, radius: 18)),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The SMS as it arrived, in the code font (mockup `AddExpense.dc.html`,
/// review mode). Shown only while the payment waits.
class _OriginalMessage extends StatelessWidget {
  const _OriginalMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: Text(text, style: LoopdType.code.copyWith(fontSize: 12, height: 1.6, color: c.textSecondary)),
    );
  }
}

/// Add refund and each refund so far, which opens to change or delete it
/// (owner, 31 Dec 2026), kept live while they change over this sheet. Faded once the whole amount has come back.
class _Refunds extends ConsumerWidget {
  const _Refunds({
    required this.expense,
    required this.enabled,
    required this.onAdd,
    required this.onOpen,
    required this.now,
  });

  final ExpenseRecord expense;
  final bool enabled;
  final VoidCallback onAdd;
  final ValueChanged<String> onOpen;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final refunds = ref.watch(expenseRefundsProvider(expense.id)).value ?? const <RefundRecord>[];
    final refunded = refunds.fold(0, (sum, refund) => sum + refund.amountPaise);
    final full = refunded >= expense.amountPaise;
    final status = refunded == 0
        ? 'Nothing refunded yet. A refund comes off this purchase’s month.'
        : full
        ? 'Fully refunded.'
        : '${formatRupees(refunded)} refunded. A refund comes off this purchase’s month.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final refund in refunds) ...[
          Semantics(
            container: true,
            child: LoopdPressable(
              label: 'Refund of ${formatRupees(refund.amountPaise)}, ${whenText(refund.occurredAt, now: now)}. Edit',
              onTap: enabled ? () => onOpen(refund.id) : null,
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(LoopdRadius.card),
                  border: Border.all(color: c.line),
                ),
                child: Row(
                  children: [
                    Icon(Icons.undo_rounded, size: 19, color: c.money),
                    const SizedBox(width: LoopdSpace.md),
                    Expanded(
                      child: Text(
                        whenText(refund.occurredAt, now: now),
                        style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.sm),
                    Text(
                      '+${formatRupees(refund.amountPaise)}',
                      style: LoopdType.amount.copyWith(color: c.money, fontSize: 15),
                    ),
                    const SizedBox(width: LoopdSpace.xs),
                    Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Semantics(
          container: true,
          child: LoopdButton(
            label: 'Add refund',
            icon: Icons.undo_rounded,
            style: LoopdButtonStyle.outlined,
            onTap: enabled && !full ? onAdd : null,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          status,
          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.5),
        ),
      ],
    );
  }
}

/// The bank accounts (UPI) or cards to pay from, one chosen.
class _AccountList extends StatelessWidget {
  const _AccountList({
    required this.accounts,
    required this.chosenId,
    required this.removedId,
    required this.isCard,
    required this.accent,
    required this.onPick,
    required this.onAdd,
  });

  final List<LedgerAccount> accounts;
  final String? chosenId;
  final String? removedId;
  final bool isCard;
  final Color accent;
  final ValueChanged<String> onPick;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (accounts.isEmpty) {
      final what = isCard ? 'credit card' : 'bank account';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isCard ? 'No credit cards yet.' : 'No bank accounts yet. UPI is paid from one.',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
          if (onAdd != null) ...[
            const SizedBox(height: 10),
            LoopdDashedButton(label: 'Add $what', color: accent, onTap: onAdd),
          ],
        ],
      );
    }
    final tint = isCard ? c.creditCardTint : c.moneyTint;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, account) in accounts.indexed) ...[
            if (index > 0) Divider(height: 1, thickness: 1, color: c.line),
            _AccountRow(
              account: account,
              chosen: account.id == chosenId,
              removed: account.id == removedId,
              accent: accent,
              tint: tint,
              onTap: () => onPick(account.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.chosen,
    required this.removed,
    required this.accent,
    required this.tint,
    required this.onTap,
  });

  final LedgerAccount account;
  final bool chosen;

  /// An account removed since the expense was saved.
  final bool removed;
  final Color accent;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    // Default or Removed, next to the nickname. On the chosen row, whose
    // background is already the tint, the pill sits on the plain surface so
    // it still shows.
    AccountTag? tag;
    if (removed) {
      tag = AccountTag(label: 'Removed', color: c.textSecondary, tint: chosen ? c.surface : c.surfaceRaised);
    } else if (account.isDefault) {
      final look = AccountTag.defaultFor(account.kind, c);
      tag = chosen ? AccountTag(label: look.label, color: look.color, tint: c.surface) : look;
    }
    return LoopdPressable(
      onTap: onTap,
      selected: chosen,
      label: [account.nickname, ?tag?.label, account.bankAndDigits].join(', '),
      pressedScale: 1,
      child: AnimatedContainer(
        duration: motion.quick,
        color: chosen ? tint : const Color(0x00000000),
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
        child: Row(
          children: [
            LoopdMiniCard(color: bankColour(account.bankName, c)),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          account.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                        ),
                      ),
                      if (tag != null) ...[const SizedBox(width: LoopdSpace.sm), tag],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(account.bankAndDigits, style: LoopdType.caption.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.md),
            AnimatedContainer(
              duration: motion.quick,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: chosen ? accent : c.line, width: chosen ? 7 : 2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cash as the source. Loopd records the spend and keeps no cash balance.
class _CashChoice extends StatelessWidget {
  const _CashChoice();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
      decoration: BoxDecoration(
        color: c.cashTint,
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        border: Border.all(color: c.cash, width: 1.5),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 46,
              height: 30,
              decoration: BoxDecoration(color: c.cash, borderRadius: BorderRadius.circular(6)),
              child: Icon(Icons.payments_outlined, size: 20, color: c.onAccent),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Text('Paid in cash', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
        ],
      ),
    );
  }
}

/// The categories as a three-column grid of chips, one chosen, and a dashed
/// New category chip at the end.
class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories, required this.chosenId, required this.onPick, required this.onNew});

  final List<LedgerCategory> categories;
  final String? chosenId;
  final ValueChanged<String> onPick;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const gap = LoopdSpace.sm;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 2 * gap) / 3;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final category in categories)
              SizedBox(
                width: width,
                child: _CategoryChip(
                  category: category,
                  chosen: category.id == chosenId,
                  onTap: () => onPick(category.id),
                  colors: c,
                ),
              ),
            SizedBox(
              width: width,
              child: LoopdDashedButton(
                label: 'New',
                color: c.textSecondary,
                height: 46,
                radius: LoopdRadius.inner,
                onTap: onNew,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.chosen, required this.onTap, required this.colors});

  final LedgerCategory category;
  final bool chosen;
  final VoidCallback onTap;
  final LoopdColors colors;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final dot = LoopdCategoryColours.expenseAt(category.colour);
    return LoopdPressable(
      onTap: onTap,
      selected: chosen,
      label: category.name,
      child: AnimatedContainer(
        duration: LoopdMotion.of(context).quick,
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm),
        decoration: BoxDecoration(
          color: chosen ? c.surfaceRaised : c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.inner),
          border: Border.all(color: chosen ? dot : c.line, width: chosen ? 1.5 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: LoopdSpace.sm),
            // A long name, such as Subscriptions, shrinks a little to fit.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(category.name, maxLines: 1, style: LoopdType.small.copyWith(color: c.textPrimary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Lent this to someone?" (round 31, option B; owner, 10 Dec 2026): a
/// Lending card under the amount. It closes the form, and `app/` opens the
/// lending sheet with this payment.
class _LentCard extends StatelessWidget {
  const _LentCard({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      key: ExpenseSheet.lentKey,
      onTap: onTap,
      label: 'Lent this to someone? Move it to Dues',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.lendingTint,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.lending.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: c.lending, borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.person_outline_rounded, size: 22, color: c.background),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lent this to someone?',
                    style: LoopdType.body.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text('Move it to Dues · never spending', style: LoopdType.small.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: c.lending),
          ],
        ),
      ),
    );
  }
}

/// "Split this bill?" (round 49, SP1 and SP3): under "Lent this to
/// someone?", it opens Split. Once split, it says with whom and how.
class _SplitCard extends StatelessWidget {
  const _SplitCard({required this.plan, required this.onTap});

  final SplitPlan plan;
  final VoidCallback? onTap;

  /// "Arun", "Arun and Divya", "Arun, Divya and Meena", "Arun, Divya and 2 more".
  static String names(List<String> names) => switch (names.length) {
    0 => '',
    1 => names.single,
    2 || 3 => '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}',
    _ => '${names.take(2).join(', ')} and ${names.length - 2} more',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final split = !plan.isEmpty;
    final title = split ? 'Split with ${names([for (final f in plan.friends) f.name])}' : 'Split this bill?';
    final sub = !split
        ? 'Only your share is your spending'
        // Equal shares can still differ: a friend who paid back more than
        // an equal share keeps that.
        : plan.equal && plan.friends.every((f) => f.amountPaise == plan.friends.first.amountPaise)
        ? '${formatRupees(plan.friends.first.amountPaise)} each · equally'
        : 'Shares changed · ${formatRupees(plan.friendsPaise)} to Dues';
    final action = split ? 'Change' : 'Split';
    return LoopdPressable(
      key: ExpenseSheet.splitKey,
      onTap: onTap,
      label: '$title. $sub. $action',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.moneyTint,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.money.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: c.money, borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.group_outlined, size: 22, color: c.background),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: LoopdType.body.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: LoopdType.small.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              action,
              style: LoopdType.small.copyWith(color: c.money, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Not my spending" (30 and 30a; owner, 29 Dec 2026): paid for family, so it
/// counts in the card's bill and nowhere else.
class _NotMineCard extends StatelessWidget {
  const _NotMineCard({
    required this.value,
    required this.accent,
    required this.tint,
    required this.sub,
    required this.onChanged,
  });

  final bool value;

  /// The method's colour, and its tint.
  final Color accent;
  final Color tint;
  final String sub;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      key: ExpenseSheet.notMineKey,
      duration: LoopdMotion.of(context).quick,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: value ? tint : c.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: value ? accent.withValues(alpha: 0.35) : c.line),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: value ? accent : c.background.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.home_outlined, size: 22, color: value ? c.background : c.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Not my spending',
                  style: LoopdType.body.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(sub, style: LoopdType.small.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LoopdSwitch(label: 'Not my spending', value: value, activeColor: accent, onChanged: onChanged),
        ],
      ),
    );
  }
}
