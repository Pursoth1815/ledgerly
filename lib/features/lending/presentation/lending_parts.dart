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

/// A person's first letter in an amber circle, or [colour]'s.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({required this.name, this.size = 40, this.colour, super.key});

  final String name;
  final double size;

  /// Pink for someone the owner owes (round 48).
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: colour ?? c.lending, shape: BoxShape.circle),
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
  const PaidBackBar({required this.backPaise, required this.lentPaise, this.height = 6, this.colour, super.key});

  final int backPaise;
  final int lentPaise;
  final double height;
  final Color? colour;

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
                decoration: BoxDecoration(color: colour ?? c.lending, borderRadius: BorderRadius.circular(height / 2)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Which way money is owed between the owner and a person.
enum DueSide { owesYou, youOwe, settled }

/// [person]'s side, once lent and borrowed are offset.
DueSide sideOf(LendingPerson person) => person.owedPaise > 0
    ? DueSide.owesYou
    : person.youOwePaise > 0
    ? DueSide.youOwe
    : DueSide.settled;

/// Amber for money owed to the owner, pink for money they owe (round 48).
(Color, Color) sideColours(LoopdColors c, DueSide side) =>
    side == DueSide.youOwe ? (c.owe, c.oweTint) : (c.lending, c.lendingTint);

/// A person, what is owed either way and how much came back. On DU1 and
/// Today.
class PersonRow extends StatelessWidget {
  const PersonRow({required this.person, required this.now, required this.onTap, super.key});

  final LendingPerson person;
  final DateTime now;
  final VoidCallback onTap;

  /// Where the amount comes from. When both sides are open it says both
  /// (round 48): "Borrowed ₹6,400 · you lent ₹2,400".
  String get _line {
    final p = person;
    final (lent, borrowed) = (formatRupees(p.lentLeftPaise), formatRupees(p.borrowedLeftPaise));
    switch (sideOf(p)) {
      case DueSide.settled:
        return 'Nothing owed';
      case DueSide.owesYou when p.offsetPaise > 0:
        return 'Lent $lent · you borrowed $borrowed';
      case DueSide.youOwe when p.offsetPaise > 0:
        return 'Borrowed $borrowed · you lent $lent';
      case DueSide.owesYou:
        final line = 'Lent ${formatRupees(p.lentPaise)}';
        if (p.backPaise > 0) return '$line · ${formatRupees(p.backPaise)} back';
        if (p.open.length == 1) return '$line on ${lendingDay(p.open.single.entry.occurredAt, now: now)}';
        return '$line in ${p.open.length} loans';
      case DueSide.youOwe:
        final line = 'Borrowed ${formatRupees(p.borrowedPaise)}';
        if (p.paidBackPaise > 0) return '$line · ${formatRupees(p.paidBackPaise)} paid back';
        if (p.debts.length == 1) return '$line on ${lendingDay(p.debts.single.entry.occurredAt, now: now)}';
        return '$line in ${p.debts.length} borrowings';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final side = sideOf(person);
    final (colour, _) = sideColours(c, side);
    final amount = formatRupees(side == DueSide.youOwe ? person.youOwePaise : person.owedPaise);
    // An offset is not money back, so the bar shows only what was paid.
    final (back, of) = switch (side) {
      DueSide.youOwe => (person.paidBackPaise - person.offsetPaise, person.borrowedPaise),
      _ => (person.backPaise - person.offsetPaise, person.lentPaise),
    };
    final said = switch (side) {
      DueSide.owesYou => '${person.name} owes you $amount',
      DueSide.youOwe => 'You owe ${person.name} $amount',
      DueSide.settled => person.name,
    };
    // Read on its own, not together with the card it is in.
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        pressedScale: 1,
        label: '$said. $_line',
        child: ExcludeSemantics(
          child: Row(
            children: [
              PersonAvatar(name: person.name, colour: colour),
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
                            child: Text(amount, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 15)),
                          ),
                        ),
                      ],
                    ),
                    if (side != DueSide.settled) ...[
                      const SizedBox(height: 5),
                      PaidBackBar(backPaise: back < 0 ? 0 : back, lentPaise: of, colour: colour),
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
