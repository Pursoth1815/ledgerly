import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/own_name.dart';
import '../../../core/capture_inbox/repayment_matches.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'lending_parts.dart';
import 'person_picker.dart';

/// Money lent, money got back, money borrowed (round 48), or money paid
/// back to someone.
enum LendMode {
  lend,
  received,
  borrow,
  payBack;

  /// A new loan or borrowing, which names its person and what it was for.
  bool get opens => this == lend || this == borrow;

  /// Money the owner borrowed or pays back.
  bool get isDebt => this == borrow || this == payBack;

  /// The mode an entry of [kind] is changed in.
  static LendMode of(TransactionKind kind) => switch (kind) {
    TransactionKind.repayment => received,
    TransactionKind.borrow => borrow,
    TransactionKind.payBack => payBack,
    _ => lend,
  };
}

/// Opens the lending sheet (mockup `LendSheet.dc.html`, L2, L3, L3b and L6;
/// `Dues.dc.html`, DU3 and DU4, for borrowing and paying back): new,
/// with an [itemId] for a detected payment, or with an [entry] to edit or
/// delete it. After a save or a delete, a toast offers Undo.
Future<void> showLendSheet(
  BuildContext context, {
  LendMode mode = LendMode.lend,
  String? personId,
  String? itemId,
  LendingEntry? entry,
  LendDraft? draft,
  DateTime Function() clock = DateTime.now,
}) async {
  final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
  final done = await showLoopdSheet<ExpenseDone>(
    context: context,
    tall: true,
    builder: (_) => LendSheet(mode: mode, personId: personId, itemId: itemId, entry: entry, draft: draft, clock: clock),
  );
  if (done != null && context.mounted) showDoneToast(context, ledger, done);
}

/// What a new loan or repayment starts with, from a line typed in the
/// capture sheet (Phase 10). Anything null keeps the sheet's own default.
class LendDraft {
  const LendDraft({this.name, this.amountPaise, this.about, this.accountId, this.when});

  /// Who was lent to, as typed; someone in Lending when the name is theirs.
  final String? name;
  final int? amountPaise;
  final String? about;

  /// A bank account, or Cash's id; null for the default.
  final String? accountId;

  /// When it was lent or came back; null for now.
  final DateTime? when;
}

/// One form for lending money and for what came back, and for money
/// borrowed and paid back (round 48). The bank or Cash is
/// only a label: Loopd keeps no balances (owner, 1 Dec 2026). Nothing is
/// saved until Save.
class LendSheet extends ConsumerStatefulWidget {
  const LendSheet({
    required this.mode,
    this.personId,
    this.itemId,
    this.entry,
    this.draft,
    this.clock = DateTime.now,
    super.key,
  });

  final LendMode mode;
  final String? personId;
  final String? itemId;
  final LendingEntry? entry;

  /// What a new entry starts with; nothing is saved until Save.
  final LendDraft? draft;
  final DateTime Function() clock;

  static const amountKey = ValueKey('lend-amount');
  static const personKey = ValueKey('lend-person');
  static const aboutKey = ValueKey('lend-about');
  static const noteKey = ValueKey('lend-note');
  static const loanKey = ValueKey('lend-loan');

  @override
  ConsumerState<LendSheet> createState() => _LendSheetState();
}

class _LendSheetState extends ConsumerState<LendSheet> {
  final _amount = TextEditingController();
  final _about = TextEditingController();
  final _note = TextEditingController();
  late DateTime _when = _minute(widget.clock());

  LendingReport? _report;
  List<LedgerAccount> _banks = const [];
  InboxItem? _item;

  /// Who was lent to or borrowed from: a name, new or someone in Dues.
  String _name = '';

  /// Who paid back or is paid back, or whose entry is being edited.
  String? _personId;
  String? _accountId;

  /// The account the SMS gave, so the sheet can say so.
  String? _fromSms;

  /// The loan a repayment pays first, or the borrowing money paid back pays
  /// first; null for the oldest.
  String? _loanId;
  bool _saving = false;
  String? _error;

  LendMode get _mode => widget.mode;

  /// A new loan or borrowing: a name is typed, with what it was for.
  bool get _isLend => _mode.opens;
  bool get _isDebt => _mode.isDebt;
  LendingEntry? get _entry => widget.entry;

  static DateTime _minute(DateTime at) => DateTime(at.year, at.month, at.day, at.hour, at.minute);

  @override
  void initState() {
    super.initState();
    for (final field in [_amount, _about, _note]) {
      field.addListener(() => setState(() => _error = null));
    }
    _load();
  }

  @override
  void dispose() {
    for (final field in [_amount, _about, _note]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final ledger = ref.read(ledgerEngineProvider);
    final itemId = widget.itemId;
    final item = itemId == null ? null : await ref.read(captureInboxEngineProvider).getItem(itemId);
    final report = await ledger.lending();
    final banks = await ledger.accounts(AccountKind.bank);
    if (!mounted) return;
    final entry = _entry;
    // An entry can still point at an account that was removed.
    final used = entry?.account;
    if (used != null && used.kind == AccountKind.bank && banks.every((bank) => bank.id != used.id)) banks.add(used);
    final personId = entry?.personId ?? widget.personId;
    setState(() {
      _report = report;
      _banks = banks;
      _item = item;
      _personId = personId;
      _name = report.person(personId)?.name ?? '';
      // The name in the SMS is filled in, as someone in Lending when the
      // name is theirs (L6, owner, 6 Dec 2026), even spelled a little
      // differently: with two or more who fit, the message's own name stays
      // (owner, 31 Dec 2026). Money back is left to pick:
      // a credit SMS can't say for sure who sent it (L3b).
      if (_isLend && entry == null && personId == null) {
        if (_offeredName(item?.payee) case final said?) {
          _name = (_known(report, said) ?? personNamed(item?.payee, report.people))?.name ?? said;
        }
      }
      if (entry != null) {
        _amount.text = amountFieldText(entry.amountPaise);
        // One saved before What for was asked for has only its note.
        _about.text = entry.about ?? (_isLend ? entry.note : null) ?? '';
        _note.text = entry.note ?? '';
        _when = entry.occurredAt;
        _accountId = used?.id;
        _loanId = !_isLend && entry.shares.length == 1 ? entry.shares.keys.single : null;
      } else if (itemId != null) {
        // Not clear from the message: nothing is picked.
        if (banks.any((bank) => bank.id == item?.accountId)) _accountId = _fromSms = item?.accountId;
        if (item != null) {
          _amount.text = amountFieldText(item.amountPaise);
          _when = item.occurredAt;
        }
      } else {
        _accountId = banks.isEmpty ? SystemAccounts.cash : banks.where((bank) => bank.isDefault).firstOrNull?.id;
        if (widget.draft case final draft?) {
          if (draft.name case final name? when _isLend && personId == null) {
            _name = _known(report, name)?.name ?? name;
          }
          if (draft.amountPaise case final paise?) _amount.text = amountFieldText(paise);
          _when = draft.when ?? _when;
          _about.text = draft.about ?? '';
          final account = draft.accountId;
          if (account == SystemAccounts.cash || banks.any((bank) => bank.id == account)) _accountId = account;
        }
      }
      _error = itemId != null && item == null ? 'This payment no longer exists.' : null;
    });
  }

  LendingPerson? get _person => _report?.person(_personId);

  /// What [_person] owes, or with a debt what the owner owes them, without
  /// the money paid back being edited.
  int get _owed =>
      (_isDebt ? _person?.youOwePaise ?? 0 : _person?.owedPaise ?? 0) + (_isLend ? 0 : _entry?.amountPaise ?? 0);

  /// The loans a repayment can pay, or the borrowings money paid back can,
  /// oldest first.
  List<({String id, String title, int left})> get _loans {
    final person = _person;
    if (person == null) return const [];
    final opening = _isDebt ? TransactionKind.borrow : TransactionKind.loan;
    final left = {for (final loan in _isDebt ? person.debts : person.open) loan.id: loan.leftPaise};
    for (final MapEntry(key: id, value: share) in (_entry?.shares ?? const <String, int>{}).entries) {
      left[id] = (left[id] ?? 0) + share;
    }
    return [
      for (final entry in person.entries)
        if (entry.kind == opening)
          if (left[entry.shares.keys.single] case final paise?)
            (
              id: entry.shares.keys.single,
              title: entry.about ?? '${_isDebt ? 'Borrowed' : 'Lent'} ${_day(entry.occurredAt)}',
              left: paise,
            ),
    ];
  }

  String _day(DateTime at) => whenText(at, now: widget.clock()).split(',').first;

  static LendingPerson? _known(LendingReport report, String name) =>
      report.people.where((person) => person.name.toLowerCase() == name.toLowerCase()).firstOrNull;

  Future<void> _pickPerson(LendingReport report) async {
    FocusScope.of(context).unfocus();
    final picked = await showPersonPicker(
      context,
      lend: _isLend,
      debt: _isDebt,
      people: switch (_mode) {
        LendMode.lend || LendMode.borrow => report.people,
        LendMode.received => report.owing,
        LendMode.payBack => report.owed,
      },
      chosen: _isLend ? _name : _person?.name,
      offered: _isLend ? _offeredName(_item?.payee) : null,
      said: _isLend ? null : _item?.payee,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (_isLend) {
        _name = picked.name;
      } else {
        _personId = picked.id;
        _loanId = null;
      }
      _error = null;
    });
  }

  Future<void> _pickWhen() async {
    FocusScope.of(context).unfocus();
    final now = widget.clock();
    final date = await showDatePicker(
      context: context,
      initialDate: _when.isAfter(now) ? now : _when,
      firstDate: DateTime(2001),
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

  Future<void> _pickLoan() async {
    FocusScope.of(context).unfocus();
    final loans = _loans;
    final picked = await showLoopdSheet<({String? id})>(
      context: context,
      title: 'Pays back',
      builder: (context) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (id, label) in [
              (null, _oldestFirst),
              for (final loan in loans) (loan.id, '${loan.title} · ${formatRupees(loan.left)} left'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: LoopdSpace.sm),
                child: LoopdButton(
                  label: label,
                  style: id == _loanId ? LoopdButtonStyle.solid : LoopdButtonStyle.outlined,
                  onTap: () => Navigator.of(context).pop((id: id)),
                ),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _loanId = picked.id);
  }

  String get _oldestFirst => _isDebt ? 'Oldest borrowing first' : 'Oldest loan first';

  static String? _text(TextEditingController field) => field.text.trim().isEmpty ? null : field.text.trim();

  Future<void> _save(int paise) async {
    final ledger = ref.read(ledgerEngineProvider);
    final inbox = ref.read(captureInboxEngineProvider);
    final (entry, itemId, accountId) = (_entry, widget.itemId, _accountId!);
    // Only money back has a note to type. A loan keeps one it had besides
    // its What for.
    final about = _text(_about);
    final note = _isLend ? (entry?.about == null ? null : entry?.note) : _text(_note);
    final name = _name.trim();
    final amount = formatRupees(paise);
    setState(() => _saving = true);
    try {
      final String id;
      if (entry != null) {
        id = entry.id;
        switch (_mode) {
          case LendMode.lend:
            await ledger.editLoan(
              id,
              amountPaise: paise,
              fromAccountId: accountId,
              occurredAt: _when,
              about: about,
              note: note,
            );
          case LendMode.received:
            await ledger.editRepayment(
              id,
              amountPaise: paise,
              toAccountId: accountId,
              occurredAt: _when,
              loanId: _loanId,
              note: note,
            );
          case LendMode.borrow:
            await ledger.editBorrow(
              id,
              amountPaise: paise,
              intoAccountId: accountId,
              occurredAt: _when,
              about: about,
              note: note,
            );
          case LendMode.payBack:
            await ledger.editPayBack(
              id,
              amountPaise: paise,
              fromAccountId: accountId,
              occurredAt: _when,
              debtId: _loanId,
              note: note,
            );
        }
      } else {
        id = switch (_mode) {
          LendMode.lend =>
            itemId == null
                ? await ledger.recordLoan(
                    person: name,
                    amountPaise: paise,
                    fromAccountId: accountId,
                    occurredAt: _when,
                    about: about,
                    note: note,
                  )
                : await inbox.confirmLoan(
                    itemId,
                    person: name,
                    amountPaise: paise,
                    fromAccountId: accountId,
                    occurredAt: _when,
                    about: about,
                    note: note,
                  ),
          LendMode.received =>
            itemId == null
                ? await ledger.recordRepayment(
                    personId: _personId!,
                    amountPaise: paise,
                    toAccountId: accountId,
                    occurredAt: _when,
                    loanId: _loanId,
                    note: note,
                  )
                : await inbox.confirmRepayment(
                    itemId,
                    personId: _personId!,
                    amountPaise: paise,
                    toAccountId: accountId,
                    occurredAt: _when,
                    loanId: _loanId,
                    note: note,
                  ),
          LendMode.borrow =>
            itemId == null
                ? await ledger.recordBorrow(
                    person: name,
                    amountPaise: paise,
                    intoAccountId: accountId,
                    occurredAt: _when,
                    about: about,
                    note: note,
                  )
                : await inbox.confirmBorrow(
                    itemId,
                    person: name,
                    amountPaise: paise,
                    intoAccountId: accountId,
                    occurredAt: _when,
                    about: about,
                    note: note,
                  ),
          LendMode.payBack =>
            itemId == null
                ? await ledger.recordPayBack(
                    personId: _personId!,
                    amountPaise: paise,
                    fromAccountId: accountId,
                    occurredAt: _when,
                    debtId: _loanId,
                    note: note,
                  )
                : await inbox.confirmPayBack(
                    itemId,
                    personId: _personId!,
                    amountPaise: paise,
                    fromAccountId: accountId,
                    occurredAt: _when,
                    debtId: _loanId,
                    note: note,
                  ),
        };
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        ExpenseDone(
          id: id,
          revision: (entry?.revision ?? 0) + 1,
          message: entry != null
              ? 'Saved changes'
              : switch (_mode) {
                  LendMode.lend => 'Lent $amount to $name',
                  LendMode.received => 'Received $amount from ${_person!.name}',
                  LendMode.borrow => 'Borrowed $amount from $name',
                  LendMode.payBack => 'Paid back $amount to ${_person!.name}',
                },
          undoneMessage: entry == null ? 'Removed $amount' : 'Change undone',
          undo: itemId == null ? null : () => inbox.undoConfirm(itemId),
        ),
      );
    } on LedgerException catch (error) {
      _fail(error.failure);
    } on InboxException {
      _fail(null);
    }
  }

  Future<void> _delete(LendingEntry entry) async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref.read(ledgerEngineProvider).delete(entry.id);
      if (!mounted) return;
      final amount = formatRupees(entry.amountPaise);
      Navigator.of(context).pop(
        ExpenseDone(
          id: entry.id,
          revision: entry.revision + 1,
          message: 'Deleted $amount',
          undoneMessage: 'Brought back $amount',
        ),
      );
    } on LedgerException catch (error) {
      _fail(error.failure);
    }
  }

  /// [failure] is null when the payment was dealt with somewhere else.
  void _fail(LedgerFailure? failure) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = switch (failure) {
        null => 'This payment was already dealt with.',
        LedgerFailure.moreThanOwed when _mode == LendMode.lend =>
          'More than this was already paid back or written off.',
        LedgerFailure.moreThanOwed when _mode == LendMode.borrow => 'More than this was already paid back.',
        LedgerFailure.moreThanOwed when _isDebt => 'This is more than you still owe.',
        LedgerFailure.moreThanOwed => 'This is more than they still owe.',
        LedgerFailure.beforeLoan when _mode == LendMode.lend =>
          'Something was paid back or written off before this date.',
        LedgerFailure.beforeLoan when _mode == LendMode.borrow => 'Something was paid back before this date.',
        LedgerFailure.beforeLoan when _isDebt =>
          'Some of this was borrowed after this date. Check the date or the amount.',
        LedgerFailure.beforeLoan => 'Some of this was lent after this date. Check the date or the amount.',
        LedgerFailure.loanHasRepayments when _isDebt => 'Some of this was paid back. Delete that from the list first.',
        LedgerFailure.loanHasRepayments =>
          'Some of this loan was paid back or written off. Delete that from the list first.',
        LedgerFailure.accountRemoved => 'This account was removed. Pick another one.',
        LedgerFailure.notFound => 'This no longer exists.',
        _ => 'Could not save. Check the details.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final report = _report;
    if (report == null) return const LoopdSkeletonForm(fields: 3, label: 'Loading');
    final (entry, item, person) = (_entry, _item, _person);
    final paise = parseRupees(_amount.text);
    final valid = paise != null && paise > 0;
    final over = !_isLend && person != null && valid && paise > _owed;
    final accent = _isDebt ? c.owe : c.lending;
    final future = _when.isAfter(widget.clock());
    final message = future ? 'That time is still to come. Pick a time that has passed.' : _error;
    // A loan always says what it was for (owner, 1 Jan 2027).
    final unsaid = _isLend && _text(_about) == null;
    final known = _isLend ? _name.trim().isNotEmpty : person != null;
    final ready =
        valid && !over && !future && known && _accountId != null && !_saving && (widget.itemId == null || item != null);
    final canSave = ready && !unsaid;
    final title = switch ((_mode, entry != null)) {
      (LendMode.lend, true) => 'Edit loan',
      (LendMode.received, true) => 'Edit repayment',
      (LendMode.borrow, true) => 'Edit borrowing',
      (LendMode.payBack, true) => 'Edit money paid back',
      (LendMode.lend, false) => widget.itemId == null ? 'Lend money' : 'Add to Dues',
      (LendMode.received, false) => 'Mark received',
      (LendMode.borrow, false) => 'I borrowed',
      (LendMode.payBack, false) => 'Pay back',
    };
    final hint = !valid ? null : _hint(report, person, paise, over: over);
    final amount = valid ? ' ${formatRupees(paise)}' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        if (item != null) ...[
          const SizedBox(height: LoopdSpace.xs),
          Text(
            _itemLine(item),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
        const SizedBox(height: LoopdSpace.lg),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AmountField(
                  fieldKey: LendSheet.amountKey,
                  controller: _amount,
                  accent: accent,
                  autofocus: false,
                  below: hint == null
                      ? null
                      : Text(
                          hint,
                          textAlign: TextAlign.center,
                          style: LoopdType.small.copyWith(
                            color: over ? c.danger : c.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
                const SizedBox(height: LoopdSpace.lg),
                ..._who(report, c),
                const SizedBox(height: LoopdSpace.lg),
                ..._where(c),
                const SizedBox(height: LoopdSpace.lg),
                DetailsCard(
                  note: _isLend ? null : _note,
                  noteKey: LendSheet.noteKey,
                  whenLabel: whenText(_when, now: widget.clock()),
                  onWhen: _pickWhen,
                  rows: [
                    if (_isLend)
                      DetailsField(
                        label: 'What for',
                        hint: 'Dinner, rent, tickets…',
                        controller: _about,
                        fieldKey: LendSheet.aboutKey,
                      )
                    else if (person != null)
                      DetailsButton(
                        key: LendSheet.loanKey,
                        label: 'Pays back',
                        value: _loans.where((loan) => loan.id == _loanId).firstOrNull?.title ?? _oldestFirst,
                        onTap: _pickLoan,
                      ),
                  ],
                ),
                if (entry != null) ...[
                  const SizedBox(height: LoopdSpace.lg),
                  Semantics(
                    container: true,
                    child: LoopdButton(
                      label: switch (_mode) {
                        LendMode.lend => 'Delete loan',
                        LendMode.received => 'Delete repayment',
                        LendMode.borrow => 'Delete borrowing',
                        LendMode.payBack => 'Delete this payment',
                      },
                      style: LoopdButtonStyle.danger,
                      onTap: _saving ? null : () => _delete(entry),
                    ),
                  ),
                ],
                const SizedBox(height: LoopdSpace.lg),
              ],
            ),
          ),
        ),
        if (message != null) ...[LoopdErrorNote(message), const SizedBox(height: LoopdSpace.md)],
        Semantics(
          container: true,
          child: LoopdButton(
            label: ready && unsaid
                ? 'Say what it was for'
                : entry != null
                ? 'Save changes'
                : '${switch (_mode) {
                    LendMode.lend => 'Save loan',
                    LendMode.received => 'Save repayment',
                    LendMode.borrow => 'Save borrowing',
                    LendMode.payBack => 'Save payment',
                  }}$amount',
            onTap: canSave ? () => _save(paise) : null,
          ),
        ),
      ],
    );
  }

  /// What is owed after this, under the amount. Money back says what is
  /// left. A new loan or borrowing says it for someone already in Dues, as
  /// lent and borrowed offset (round 48, DU3).
  String? _hint(LendingReport report, LendingPerson? person, int paise, {required bool over}) {
    switch (_mode) {
      case LendMode.received || LendMode.payBack:
        if (person == null) return null;
        final name = person.name;
        if (_isDebt) {
          return over
              ? 'More than the ${formatRupees(_owed)} you owe $name'
              : paise == _owed
              ? 'You pay it all back'
              : 'You will still owe $name ${formatRupees(_owed - paise)}';
        }
        return over
            ? 'More than the ${formatRupees(_owed)} $name owes'
            : paise == _owed
            ? '$name pays it all back'
            : '$name will still owe ${formatRupees(_owed - paise)}';
      case LendMode.lend || LendMode.borrow:
        final known = _entry == null ? _known(report, _name.trim()) : null;
        if (known == null || (known.owedPaise == 0 && known.youOwePaise == 0)) return null;
        final after = known.owedPaise - known.youOwePaise + (_isDebt ? -paise : paise);
        final name = known.name;
        return after > 0
            ? 'After this $name owes you ${formatRupees(after)}'
            : after < 0
            ? 'After this you owe $name ${formatRupees(-after)}'
            : 'After this nothing is owed either way';
    }
  }

  static String _itemLine(InboxItem item) {
    final amount = formatRupees(item.amountPaise);
    final what = item.kind == InboxKind.moneyIn
        ? ['$amount received', if (item.payee case final payee?) 'from $payee']
        : ['$amount sent', if (item.payee case final payee?) 'to $payee'];
    return '${item.isPasted ? 'Message' : 'SMS'}: ${what.join(' ')}';
  }

  /// One person, in one row: no heading and no chips (L2, L3, owner, 6 Dec
  /// 2026). An entry stays with its person, so editing locks it: to move it,
  /// delete it and add it again.
  List<Widget> _who(LendingReport report, LoopdColors c) {
    final edit = _entry != null;
    final name = _isLend ? _name.trim() : _person?.name;
    final pick = edit ? null : () => _pickPerson(report);
    if (name == null || name.isEmpty) {
      final payee = _item?.payee;
      final tone = _isLend ? (_isDebt ? c.owe : c.lending) : c.review;
      return [
        _PersonRow(
          title: switch (_mode) {
            LendMode.lend => 'Pick who you lent to',
            LendMode.received => 'Pick who paid you',
            LendMode.borrow => 'Pick who you borrowed from',
            LendMode.payBack => 'Pick who you paid back',
          },
          subtitle: payee != null
              ? 'The ${_item!.isPasted ? 'message' : 'SMS'} says $payee'
              : _isLend
              ? 'Type a name or pick a contact'
              : _isDebt
              ? 'Only people you owe'
              : 'Only people who owe you',
          tone: tone,
          onTap: pick,
        ),
      ];
    }
    final known = _isLend ? _known(report, name) : _person;
    final owes = _isLend ? known?.owedPaise ?? 0 : (_isDebt ? 0 : _owed);
    final owed = _isLend ? known?.youOwePaise ?? 0 : (_isDebt ? _owed : 0);
    final fromSms = _isLend && _item != null && name == _offeredName(_item?.payee);
    final subtitle = edit
        ? switch (_mode) {
            LendMode.lend => 'A loan stays with its person',
            LendMode.received => 'A repayment stays with its person',
            LendMode.borrow => 'A borrowing stays with its person',
            LendMode.payBack => 'Money paid back stays with its person',
          }
        : known != null && owes > 0
        ? 'Owes you ${formatRupees(owes)} now'
        : known != null && owed > 0
        ? 'You owe ${formatRupees(owed)} now'
        : known != null
        ? 'Nothing owed now'
        : fromSms
        ? 'From the ${_item!.isPasted ? 'message' : 'SMS'} · new in Dues'
        : 'New in Dues';
    final (tone, tint) = _isDebt ? (c.owe, c.oweTint) : (c.lending, c.lendingTint);
    return [
      _PersonRow(title: name, subtitle: subtitle, tone: tone, tint: tint, onTap: pick, locked: edit, filled: true),
    ];
  }

  /// "MEENA R" as "Meena R". Null for something that is not a name.
  static String? _offeredName(String? payee) {
    final name = payee?.split('@').first.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name == null || !isUsableName(name)) return null;
    return [for (final word in name.split(' ')) word[0].toUpperCase() + word.substring(1).toLowerCase()].join(' ');
  }

  /// Money that left the owner: lent, or paid back to someone.
  bool get _paysOut => _mode == LendMode.lend || _mode == LendMode.payBack;

  List<Widget> _where(LoopdColors c) {
    final tiles = [
      for (final bank in _banks)
        _AccountTile(
          title: bank.nickname,
          subtitle: shortBankName(bank),
          digits: bank.last4,
          colour: bankColour(bank.bankName, c),
          selected: _accountId == bank.id,
          onTap: () => setState(() => _accountId = bank.id),
        ),
      _AccountTile(
        title: 'Cash',
        subtitle: _paysOut ? 'Paid in cash' : 'Got cash',
        colour: c.cash,
        selected: _accountId == SystemAccounts.cash,
        onTap: () => setState(() => _accountId = SystemAccounts.cash),
      ),
    ];
    final small = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);
    return [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: LoopdSpace.sm,
        children: [
          FormSectionTitle(_paysOut ? 'Which bank did it go from?' : 'Which bank got it?'),
          if (_fromSms != null && _fromSms == _accountId)
            Text('Filled in from the ${_item!.isPasted ? 'message' : 'SMS'}', style: small),
        ],
      ),
      const SizedBox(height: LoopdSpace.sm),
      for (var i = 0; i < tiles.length; i += 2) ...[
        if (i > 0) const SizedBox(height: LoopdSpace.sm),
        Row(
          children: [
            Expanded(child: tiles[i]),
            const SizedBox(width: LoopdSpace.sm),
            Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox.shrink()),
          ],
        ),
      ],
      const SizedBox(height: LoopdSpace.sm),
      Text('Only a label. Loopd keeps no bank balance.', style: small),
    ];
  }
}

/// The person row: their first letter, name, a line under it and Change,
/// or a lock while editing. With nobody picked it is a dashed row in [tone].
class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.onTap,
    this.tint,
    this.locked = false,
    this.filled = false,
  });

  final String title;
  final String subtitle;
  final Color tone;

  /// Behind a picked person.
  final Color? tint;
  final VoidCallback? onTap;
  final bool locked;

  /// Whether someone is picked.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: filled
          ? BoxDecoration(color: tint ?? c.lendingTint, borderRadius: BorderRadius.circular(LoopdRadius.card))
          : null,
      child: Row(
        children: [
          SizedBox.square(
            dimension: 44,
            child: filled
                ? DecoratedBox(
                    decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
                    child: Center(
                      child: Text(
                        title.characters.first.toUpperCase(),
                        textScaler: TextScaler.noScaling,
                        style: LoopdType.title.copyWith(color: c.onAccent, fontSize: 18),
                      ),
                    ),
                  )
                : CustomPaint(
                    painter: LoopdDashedBorder(tone, null),
                    child: Icon(Icons.add_rounded, size: 20, color: tone),
                  ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LoopdType.heading.copyWith(color: filled ? c.textPrimary : tone, fontSize: filled ? 17 : 16),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: LoopdSpace.sm),
          if (locked)
            Padding(
              padding: const EdgeInsets.only(right: LoopdSpace.xs),
              child: Icon(Icons.lock_outline_rounded, size: 18, color: c.textMuted),
            )
          else if (filled)
            Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(LoopdRadius.pill)),
              child: Text(
                'Change',
                style: LoopdType.caption.copyWith(color: tone, fontWeight: FontWeight.w800),
              ),
            )
          else
            Icon(Icons.chevron_right_rounded, color: c.textMuted),
        ],
      ),
    );
    return LoopdPressable(
      key: LendSheet.personKey,
      onTap: onTap,
      pressedScale: locked ? 1 : 0.98,
      label: locked
          ? '$title, $subtitle'
          : filled
          ? '$title, $subtitle, change'
          : '$title, $subtitle',
      child: filled ? row : CustomPaint(painter: LoopdDashedBorder(tone, LoopdRadius.card), child: row),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.title,
    required this.subtitle,
    required this.colour,
    required this.selected,
    required this.onTap,
    this.digits,
  });

  final String title;
  final String subtitle;

  /// Always shown whole: they tell two accounts at one bank apart.
  final String? digits;
  final Color colour;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);
    Widget line(String text, TextStyle style) => Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    return LoopdPressable(
      onTap: onTap,
      selected: selected,
      label: [title, subtitle, ?digits].join(', '),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          borderRadius: BorderRadius.circular(LoopdRadius.inner),
          border: Border.all(color: selected ? c.textPrimary : c.line, width: 1.5),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 31,
              height: 20,
              child: FittedBox(child: LoopdMiniCard(color: colour)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  line(title, LoopdType.label.copyWith(color: c.textPrimary)),
                  Row(
                    children: [
                      Flexible(child: line(subtitle, small)),
                      if (digits case final digits?) Text('${subtitle.isEmpty ? '' : ' '}••$digits', style: small),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
