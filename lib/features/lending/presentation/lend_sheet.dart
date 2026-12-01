import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/own_name.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/platform/contact_picker.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'lending_parts.dart';

/// Money lent, or money paid back.
enum LendMode { lend, received }

/// Opens the lending sheet (mockup `LendSheet.dc.html`, L2, L3 and L6): new,
/// with an [itemId] for a detected payment, or with an [entry] to edit or
/// delete it. After a save or a delete, a toast offers Undo.
Future<void> showLendSheet(
  BuildContext context, {
  LendMode mode = LendMode.lend,
  String? personId,
  String? itemId,
  LendingEntry? entry,
  DateTime Function() clock = DateTime.now,
}) async {
  final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
  final done = await showLoopdSheet<ExpenseDone>(
    context: context,
    tall: true,
    builder: (_) => LendSheet(mode: mode, personId: personId, itemId: itemId, entry: entry, clock: clock),
  );
  if (done != null && context.mounted) showDoneToast(context, ledger, done);
}

/// One form for lending money and for what came back. The bank or Cash is
/// only a label: Loopd keeps no balances (owner, 1 Dec 2026). Nothing is
/// saved until Save.
class LendSheet extends ConsumerStatefulWidget {
  const LendSheet({required this.mode, this.personId, this.itemId, this.entry, this.clock = DateTime.now, super.key});

  final LendMode mode;
  final String? personId;
  final String? itemId;
  final LendingEntry? entry;
  final DateTime Function() clock;

  static const amountKey = ValueKey('lend-amount');
  static const nameKey = ValueKey('lend-name');
  static const aboutKey = ValueKey('lend-about');
  static const noteKey = ValueKey('lend-note');
  static const contactKey = ValueKey('lend-contact');
  static const loanKey = ValueKey('lend-loan');

  @override
  ConsumerState<LendSheet> createState() => _LendSheetState();
}

class _LendSheetState extends ConsumerState<LendSheet> {
  final _amount = TextEditingController();
  final _name = TextEditingController();
  final _about = TextEditingController();
  final _note = TextEditingController();
  late DateTime _when = _minute(widget.clock());

  LendingReport? _report;
  List<LedgerAccount> _banks = const [];
  InboxItem? _item;

  /// Who paid back, or whose entry is being edited.
  String? _personId;
  String? _accountId;

  /// The account the SMS gave, so the sheet can say so.
  String? _fromSms;

  /// The loan a repayment pays first; null for the oldest.
  String? _loanId;
  bool _saving = false;
  String? _error;

  bool get _isLend => widget.mode == LendMode.lend;
  LendingEntry? get _entry => widget.entry;

  static DateTime _minute(DateTime at) => DateTime(at.year, at.month, at.day, at.hour, at.minute);

  @override
  void initState() {
    super.initState();
    for (final field in [_amount, _name, _about, _note]) {
      field.addListener(() => setState(() => _error = null));
    }
    _load();
  }

  @override
  void dispose() {
    for (final field in [_amount, _name, _about, _note]) {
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
      if (_isLend) _name.text = report.person(personId)?.name ?? '';
      if (entry != null) {
        _amount.text = amountFieldText(entry.amountPaise);
        _about.text = entry.about ?? '';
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
      }
      _error = itemId != null && item == null ? 'This payment no longer exists.' : null;
    });
  }

  LendingPerson? get _person => _report?.person(_personId);

  /// What [_person] owes, without the repayment being edited.
  int get _owed => (_person?.owedPaise ?? 0) + (_isLend ? 0 : _entry?.amountPaise ?? 0);

  /// The loans a repayment can pay, oldest first.
  List<({String id, String title, int left})> get _loans {
    final person = _person;
    if (person == null) return const [];
    final left = {for (final loan in person.open) loan.id: loan.leftPaise};
    for (final MapEntry(key: id, value: share) in (_entry?.shares ?? const <String, int>{}).entries) {
      left[id] = (left[id] ?? 0) + share;
    }
    return [
      for (final entry in person.entries)
        if (entry.kind == TransactionKind.loan)
          if (left[entry.shares.keys.single] case final paise?)
            (id: entry.shares.keys.single, title: entry.about ?? 'Lent ${_day(entry.occurredAt)}', left: paise),
    ];
  }

  String _day(DateTime at) => whenText(at, now: widget.clock()).split(',').first;

  void _pickPerson(String name, [String? id]) {
    FocusScope.of(context).unfocus();
    setState(() {
      if (_isLend) {
        _name.text = name;
      } else {
        _personId = id;
        _loanId = null;
      }
      _error = null;
    });
  }

  Future<void> _pickContact() async {
    FocusScope.of(context).unfocus();
    final name = await ref.read(contactPickerProvider).pickName();
    if (name != null && mounted) _name.text = name;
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
              (null, 'Oldest loan first'),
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

  static String? _text(TextEditingController field) => field.text.trim().isEmpty ? null : field.text.trim();

  Future<void> _save(int paise) async {
    final ledger = ref.read(ledgerEngineProvider);
    final inbox = ref.read(captureInboxEngineProvider);
    final (entry, itemId, accountId) = (_entry, widget.itemId, _accountId!);
    final (name, about, note) = (_name.text.trim(), _text(_about), _text(_note));
    final amount = formatRupees(paise);
    setState(() => _saving = true);
    try {
      final String id;
      if (entry != null) {
        id = entry.id;
        if (_isLend) {
          await ledger.editLoan(
            id,
            amountPaise: paise,
            fromAccountId: accountId,
            occurredAt: _when,
            about: about,
            note: note,
          );
        } else {
          await ledger.editRepayment(
            id,
            amountPaise: paise,
            toAccountId: accountId,
            occurredAt: _when,
            loanId: _loanId,
            note: note,
          );
        }
      } else if (_isLend) {
        id = itemId == null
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
              );
      } else {
        id = itemId == null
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
              );
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        ExpenseDone(
          id: id,
          revision: (entry?.revision ?? 0) + 1,
          message: entry != null
              ? 'Saved changes'
              : _isLend
              ? 'Lent $amount to $name'
              : 'Received $amount from ${_person!.name}',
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
        LedgerFailure.moreThanOwed when _isLend => 'More than this was already paid back or written off.',
        LedgerFailure.moreThanOwed => 'This is more than they still owe.',
        LedgerFailure.beforeLoan when _isLend => 'Something was paid back or written off before this date.',
        LedgerFailure.beforeLoan => 'Some of this was lent after this date. Check the date or the amount.',
        LedgerFailure.loanHasRepayments =>
          'Some of this loan was paid back or written off. Delete that from the history first.',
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
    if (report == null) return const SizedBox.shrink();
    final (entry, item, person) = (_entry, _item, _person);
    final paise = parseRupees(_amount.text);
    final valid = paise != null && paise > 0;
    final over = !_isLend && person != null && valid && paise > _owed;
    final future = _when.isAfter(widget.clock());
    final message = future ? 'That time is still to come. Pick a time that has passed.' : _error;
    final known = _isLend ? _name.text.trim().isNotEmpty : person != null;
    final canSave =
        valid && !over && !future && known && _accountId != null && !_saving && (widget.itemId == null || item != null);
    final title = switch ((_isLend, entry != null)) {
      (true, true) => 'Edit loan',
      (false, true) => 'Edit repayment',
      (true, false) => widget.itemId == null ? 'Lend money' : 'Add to Lending',
      (false, false) => 'Mark received',
    };
    final hint = _isLend || person == null || !valid
        ? null
        : over
        ? 'More than the ${formatRupees(_owed)} ${person.name} owes'
        : paise == _owed
        ? '${person.name} pays it all back'
        : '${person.name} will still owe ${formatRupees(_owed - paise)}';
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
                  accent: c.lending,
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
                  note: _note,
                  noteKey: LendSheet.noteKey,
                  whenLabel: whenText(_when, now: widget.clock()),
                  onWhen: _pickWhen,
                  rows: [
                    if (_isLend)
                      DetailsField(
                        label: 'What for',
                        hint: 'Optional',
                        controller: _about,
                        fieldKey: LendSheet.aboutKey,
                      )
                    else if (person != null)
                      DetailsButton(
                        key: LendSheet.loanKey,
                        label: 'Pays back',
                        value: _loans.where((loan) => loan.id == _loanId).firstOrNull?.title ?? 'Oldest loan first',
                        onTap: _pickLoan,
                      ),
                  ],
                ),
                if (entry != null) ...[
                  const SizedBox(height: LoopdSpace.lg),
                  Semantics(
                    container: true,
                    child: LoopdButton(
                      label: _isLend ? 'Delete loan' : 'Delete repayment',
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
            label: entry != null ? 'Save changes' : '${_isLend ? 'Save loan' : 'Save repayment'}$amount',
            onTap: canSave ? () => _save(paise) : null,
          ),
        ),
      ],
    );
  }

  static String _itemLine(InboxItem item) {
    final amount = formatRupees(item.amountPaise);
    final what = item.kind == InboxKind.moneyIn
        ? ['$amount received', if (item.payee case final payee?) 'from $payee']
        : ['$amount sent', if (item.payee case final payee?) 'to $payee'];
    return '${item.isPasted ? 'Message' : 'SMS'}: ${what.join(' ')}';
  }

  List<Widget> _who(LendingReport report, LoopdColors c) {
    final title = FormSectionTitle(_isLend ? 'Who did you lend it to?' : 'Who paid you back?');
    // An entry stays with its person. To move it, delete it and add it again.
    if (_entry != null) {
      return [
        title,
        const SizedBox(height: LoopdSpace.sm),
        Text(_person?.name ?? '', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
      ];
    }
    final contacts = ref.read(contactPickerProvider);
    final people = _isLend ? [...report.owing, ...report.settled] : report.owing;
    // A name from the message is only offered, never filled in.
    final said = _isLend ? _offeredName(_item?.payee) : null;
    final isNew = said != null && people.every((person) => person.name.toLowerCase() != said.toLowerCase());
    final chosen = _name.text.trim().toLowerCase();
    return [
      title,
      const SizedBox(height: LoopdSpace.sm),
      if (_isLend) ...[
        Container(
          padding: const EdgeInsets.only(left: LoopdSpace.lg, right: LoopdSpace.xs),
          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
          child: Row(
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Center(
                    child: TextField(
                      key: LendSheet.nameKey,
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                      decoration: InputDecoration.collapsed(
                        hintText: 'Type a name',
                        hintStyle: LoopdType.body.copyWith(color: c.textMuted),
                      ),
                    ),
                  ),
                ),
              ),
              if (contacts.isAvailable)
                LoopdPressable(
                  key: LendSheet.contactKey,
                  onTap: _pickContact,
                  label: 'Pick from contacts',
                  child: SizedBox.square(
                    dimension: LoopdSize.minTouch,
                    child: Icon(Icons.person_outline_rounded, color: c.lending),
                  ),
                ),
            ],
          ),
        ),
        if (people.isNotEmpty || isNew) const SizedBox(height: LoopdSpace.sm),
      ],
      if (people.isEmpty && !_isLend)
        Text('Nobody owes you anything.', style: LoopdType.small.copyWith(color: c.textSecondary))
      else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              if (isNew)
                _PersonChip(name: said, selected: chosen == said.toLowerCase(), onTap: () => _pickPerson(said)),
              for (final person in people)
                _PersonChip(
                  name: person.name,
                  selected: _isLend ? chosen == person.name.toLowerCase() : _personId == person.id,
                  onTap: () => _pickPerson(person.name, person.id),
                ),
            ],
          ),
        ),
    ];
  }

  /// "MEENA R" as "Meena R". Null for something that is not a name.
  static String? _offeredName(String? payee) {
    final name = payee?.split('@').first.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name == null || !isUsableName(name)) return null;
    return [for (final word in name.split(' ')) word[0].toUpperCase() + word.substring(1).toLowerCase()].join(' ');
  }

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
        subtitle: _isLend ? 'Paid in cash' : 'Got cash',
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
          FormSectionTitle(_isLend ? 'Which bank did it go from?' : 'Which bank got it?'),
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

class _PersonChip extends StatelessWidget {
  const _PersonChip({required this.name, required this.selected, required this.onTap});

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: LoopdSpace.sm),
      child: LoopdPressable(
        onTap: onTap,
        selected: selected,
        label: name,
        child: Container(
          height: LoopdSize.minTouch,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.lendingTint : null,
            borderRadius: BorderRadius.circular(LoopdRadius.pill),
            border: Border.all(color: selected ? c.lending : c.line, width: 1.5),
          ),
          child: Text(name, style: LoopdType.small.copyWith(color: c.textPrimary)),
        ),
      ),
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
