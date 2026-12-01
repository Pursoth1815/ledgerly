import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/repayment_matches.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import 'lend_sheet.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "10 Sep", or "10 Sep 2025" in another year than [now]'s. The year always
/// shows without [now].
String lendingDay(DateTime at, {DateTime? now}) =>
    '${at.day} ${_months[at.month - 1]}${at.year == now?.year ? '' : ' ${at.year}'}';

/// "HDFC Savings ••8124", so it always says which bank. A bank already in the
/// nickname is said once. Cash is "Cash".
String accountLabel(LedgerAccount account) {
  if (account.kind == AccountKind.cash) return 'Cash';
  final bank = shortBankName(account);
  final said = bank.isEmpty || account.nickname.toLowerCase().contains(bank.toLowerCase());
  return [if (!said) bank, account.nickname, if (account.last4 case final last4?) '••$last4'].join(' ');
}

/// "HDFC" for HDFC Bank; empty when the account has no bank.
String shortBankName(LedgerAccount account) =>
    account.bankName?.replaceFirst(RegExp(r'\s+bank$', caseSensitive: false), '').trim() ?? '';

/// A person's first letter in an amber circle.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({required this.name, this.size = 40, super.key});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.lending, shape: BoxShape.circle),
        child: Text(
          name.characters.first.toUpperCase(),
          style: LoopdType.heading.copyWith(color: c.onAccent, fontSize: size * 0.4),
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}

/// How much of a loan, or of a person's open loans, came back.
class PaidBackBar extends StatelessWidget {
  const PaidBackBar({required this.backPaise, required this.lentPaise, this.height = 6, super.key});

  final int backPaise;
  final int lentPaise;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: ColoredBox(
          color: c.surfaceRaised,
          child: SizedBox(
            height: height,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: lentPaise == 0 ? 0 : (backPaise / lentPaise).clamp(0, 1),
              child: DecoratedBox(
                decoration: BoxDecoration(color: c.lending, borderRadius: BorderRadius.circular(height / 2)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A person, what they owe and how much came back. On L1 and Today.
class PersonRow extends StatelessWidget {
  const PersonRow({required this.person, required this.now, required this.onTap, super.key});

  final LendingPerson person;
  final DateTime now;
  final VoidCallback onTap;

  String get _line {
    if (person.open.isEmpty) return 'Nothing owed';
    final lent = 'Lent ${formatRupees(person.lentPaise)}';
    if (person.backPaise > 0) return '$lent · ${formatRupees(person.backPaise)} back';
    if (person.open.length == 1) return '$lent on ${lendingDay(person.open.single.entry.occurredAt, now: now)}';
    return '$lent in ${person.open.length} loans';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final owed = formatRupees(person.owedPaise);
    // Read on its own, not together with the card it is in.
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        pressedScale: 1,
        label: '${person.name} owes you $owed. $_line',
        child: ExcludeSemantics(
          child: Row(
            children: [
              PersonAvatar(name: person.name),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            person.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                          ),
                        ),
                        const SizedBox(width: LoopdSpace.sm),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(owed, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 15)),
                          ),
                        ),
                      ],
                    ),
                    if (person.open.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      PaidBackBar(backPaise: person.backPaise, lentPaise: person.lentPaise),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      _line,
                      style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "₹800 from Karthik?", with the bank that got it. Record opens the sheet;
/// nothing is saved until Save.
class RepaymentSuggestion extends ConsumerWidget {
  const RepaymentSuggestion({required this.match, super.key});

  final RepaymentMatch match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final RepaymentMatch(:item, :person) = match;
    final banks = ref.watch(accountsOfKindProvider(AccountKind.bank)).value ?? const [];
    final bank = banks.where((bank) => bank.id == item.accountId).firstOrNull;
    final title = '${formatRupees(item.amountPaise)} from ${person.name}?';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(LoopdRadius.card),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: LoopdType.label.copyWith(color: c.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  [
                    if (bank != null) 'Into ${accountLabel(bank)}',
                    lendingDay(item.occurredAt, now: DateTime.now()),
                  ].join(' · '),
                  style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(width: LoopdSpace.sm),
          Semantics(
            container: true,
            child: LoopdPressable(
              onTap: () => showLendSheet(context, mode: LendMode.received, personId: person.id, itemId: item.id),
              label: 'Record $title',
              child: Container(
                height: LoopdSize.minTouch,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.lending, borderRadius: BorderRadius.circular(LoopdRadius.pill)),
                child: ExcludeSemantics(
                  child: Text('Record', style: LoopdType.small.copyWith(color: c.onAccent)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
