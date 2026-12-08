import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ledger/alert_email.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/accounts_providers.dart';

/// Opens Alert email (mockup `AlertEmail.dc.html`, E6) for a bank account
/// or card of [kind] at [bankName]. [accountId] is the account being edited,
/// or null while one is being added. Returns the chosen address, a null
/// address for None, or null when closed without saving.
Future<({String? address})?> showAlertEmailSheet(
  BuildContext context, {
  required AccountKind kind,
  required String? bankName,
  required String? current,
  String? accountId,
}) => showLoopdSheet<({String? address})>(
  context: context,
  builder: (_) => AlertEmailSheet(kind: kind, bankName: bankName, current: current, accountId: accountId),
);

/// Every address already saved on an account or card, None, and Another
/// address. Several accounts may share one address. A typed address that
/// does not look like one is refused when Save is tapped.
class AlertEmailSheet extends ConsumerStatefulWidget {
  const AlertEmailSheet({required this.kind, required this.bankName, required this.current, this.accountId, super.key});

  final AccountKind kind;
  final String? bankName;
  final String? current;
  final String? accountId;

  static const otherFieldKey = ValueKey('alert-email-other');

  @override
  ConsumerState<AlertEmailSheet> createState() => _AlertEmailSheetState();
}

/// What is picked: a saved address, none, or the typed one.
sealed class _Choice {
  const _Choice();
}

class _Saved extends _Choice {
  const _Saved(this.address);
  final String address;

  @override
  bool operator ==(Object other) => other is _Saved && other.address == address;

  @override
  int get hashCode => address.hashCode;
}

class _None extends _Choice {
  const _None();
}

class _Typed extends _Choice {
  const _Typed();
}

class _AlertEmailSheetState extends ConsumerState<AlertEmailSheet> {
  final _typed = TextEditingController();
  final _typedFocus = FocusNode();
  late _Choice _choice = widget.current == null ? const _None() : _Saved(widget.current!);
  bool _refused = false;

  bool get _isCard => widget.kind == AccountKind.creditCard;

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() => _refused = false));
    _typedFocus.addListener(() {
      if (_typedFocus.hasFocus && _choice is! _Typed) setState(() => _choice = const _Typed());
    });
  }

  @override
  void dispose() {
    _typed.dispose();
    _typedFocus.dispose();
    super.dispose();
  }

  void _pick(_Choice choice) {
    _typedFocus.unfocus();
    setState(() {
      _choice = choice;
      _refused = false;
    });
  }

  void _save() {
    final address = switch (_choice) {
      _Saved(:final address) => address,
      _None() => null,
      _Typed() => normaliseAlertEmail(_typed.text),
    };
    if (_choice is _Typed && address == null) {
      setState(() => _refused = true);
      return;
    }
    Navigator.of(context).pop((address: address));
  }

  /// "Also on Primary ••2210" or "On Salary ••5520 · Kiwi ••4417".
  String _usedBy(String address, List<LedgerAccount> users) {
    final others = [
      for (final user in users)
        if (user.id != widget.accountId) user,
    ];
    if (others.isEmpty) return _isCard ? 'This card' : 'This account';
    String name(LedgerAccount account) =>
        account.last4 == null ? account.nickname : '${account.nickname} ••${account.last4}';
    final shown = others.take(2).map(name).join(' · ');
    final more = others.length > 2 ? ' · ${others.length - 2} more' : '';
    return '${address == widget.current ? 'Also on' : 'On'} $shown$more';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = _isCard ? c.creditCard : c.money;
    final everyone = [
      ...?ref.watch(accountsOfKindProvider(AccountKind.bank)).value,
      ...?ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value,
    ];
    final uses = alertEmailUses(everyone);
    final current = widget.current;
    if (current != null) uses.putIfAbsent(current, () => []);
    final bank = widget.bankName ?? 'your bank';
    final kinds = _isCard ? 'cards' : 'accounts';
    final two = widget.bankName == null ? 'two $kinds at one bank' : 'two $bank $kinds';
    final divider = Divider(height: 1, thickness: 1, color: c.line);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text('Alert email', style: LoopdType.title.copyWith(color: c.textPrimary)),
          ),
          const SizedBox(height: LoopdSpace.sm),
          Text(
            'Where $bank sends its alert emails. Loopd reads only bank emails sent to an address saved here, '
            'and it tells $two apart when the digits don’t.',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: LoopdSpace.lg),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
              border: Border.all(color: c.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final MapEntry(key: address, value: users) in uses.entries) ...[
                  _ChoiceRow(
                    title: address,
                    line: _usedBy(address, users),
                    selected: _choice == _Saved(address),
                    accent: accent,
                    onTap: () => _pick(_Saved(address)),
                  ),
                  divider,
                ],
                _ChoiceRow(
                  title: 'None',
                  line: _isCard ? 'This card’s emails are not read' : 'This account’s emails are not read',
                  selected: _choice is _None,
                  accent: accent,
                  onTap: () => _pick(const _None()),
                ),
                divider,
                _ChoiceRow(
                  title: 'Another address',
                  line: '',
                  selected: _choice is _Typed,
                  accent: accent,
                  onTap: _typedFocus.requestFocus,
                  field: TextField(
                    key: AlertEmailSheet.otherFieldKey,
                    controller: _typed,
                    focusNode: _typedFocus,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _save(),
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                    cursorColor: accent,
                    decoration: InputDecoration.collapsed(
                      hintText: 'name@example.com',
                      hintStyle: LoopdType.bodyStrong.copyWith(color: c.textMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_refused) ...[
            const SizedBox(height: LoopdSpace.md),
            const LoopdErrorNote('That isn’t an email address. It needs an @ and a domain, like name@example.com.'),
          ],
          const SizedBox(height: LoopdSpace.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: c.vault),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Set Gmail notifications to All for this address, or its bank emails won’t show (More › Bank emails).',
                    style: LoopdType.caption.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: LoopdSpace.lg),
          Semantics(
            container: true,
            child: LoopdButton(label: 'Save', onTap: _choice is _Typed && _typed.text.trim().isEmpty ? null : _save),
          ),
        ],
      ),
    );
  }
}

/// One radio row; Another address carries its text field under the title.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.line,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.field,
  });

  final String title;
  final String line;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final Widget? field;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dot = Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? accent : c.textMuted, width: 2),
      ),
      child: selected
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            )
          : null,
    );
    final body = Container(
      constraints: const BoxConstraints(minHeight: 62),
      color: selected ? c.surfaceRaised : null,
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 8),
      child: Row(
        children: [
          dot,
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: field == null
                  ? [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        line,
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ]
                  : [
                      Text(
                        title,
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 2),
                      field!,
                    ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: field == null
          ? LoopdPressable(onTap: onTap, label: '$title, $line', selected: selected, pressedScale: 1, child: body)
          : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: body),
    );
  }
}

/// The Alert email row on the account and card sheets: the saved address,
/// or Optional.
class AlertEmailRow extends StatelessWidget {
  const AlertEmailRow({required this.address, required this.onTap, super.key});

  final String? address;
  final VoidCallback onTap;

  static const rowKey = ValueKey('alert-email-row');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final value = address;
    return Semantics(
      container: true,
      child: LoopdPressable(
        key: rowKey,
        onTap: onTap,
        label: value == null ? 'Alert email, optional. Add one' : 'Alert email, $value. Change',
        pressedScale: 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Text(
                'Alert email',
                style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Text(
                  '${value ?? 'Optional'} ›',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LoopdType.body.copyWith(
                    color: value == null ? c.textMuted : c.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
