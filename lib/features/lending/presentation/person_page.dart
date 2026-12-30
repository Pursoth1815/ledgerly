import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/platform/shared_text.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'lend_sheet.dart';
import 'lending_parts.dart';
import 'statement.dart';
import 'write_off_sheet.dart';

final _log = Logger('features.lending');

/// One person (mockup `Dues.dc.html`, DU2, round 48): what is owed between
/// the two, lent and borrowed offset, and one list of everything with the
/// bank on each. A tap on one opens it to change or delete; there is no
/// separate history, as it repeated the list (owner, 19 Dec 2026).
class PersonPage extends ConsumerWidget {
  const PersonPage({required this.personId, this.clock = DateTime.now, this.onOpenSplit, super.key});

  final String personId;
  final DateTime Function() clock;

  /// Opens the bill a friend's share was split from (Phase 11, part 4): a
  /// share is changed in the split, never on its own. The app gives it, as
  /// lending can't open the expense form itself.
  final void Function(BuildContext context, String expenseId)? onOpenSplit;

  static const menuKey = ValueKey('person-menu');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final reportAsync = ref.watch(lendingReportProvider);
    final person = reportAsync.value?.person(personId);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 116),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                LoopdRoundButton(
                  icon: Icons.arrow_back_rounded,
                  label: 'Back',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                // Only money lent is written off; a debt is paid back.
                if (person != null && person.owedPaise > 0)
                  PopupMenuButton<void>(
                    key: menuKey,
                    tooltip: 'More actions',
                    color: c.surfaceRaised,
                    style: IconButton.styleFrom(
                      backgroundColor: c.surfaceRaised,
                      foregroundColor: c.textPrimary,
                      fixedSize: const Size.square(LoopdSize.minTouch),
                    ),
                    icon: const Icon(Icons.more_horiz_rounded, size: 20),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        onTap: () => showWriteOffSheet(context, person),
                        child: Text('Write off what’s left', style: LoopdType.label.copyWith(color: c.danger)),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: LoopdSpace.xl),
            if (reportAsync.hasError)
              const LoopdErrorNote('This could not be loaded. Go back and open it again.')
            else if (person != null)
              ..._body(context, ref, person)
            else if (!reportAsync.hasValue)
              const LoopdSkeletonCard(height: 220, label: 'Loading')
            else
              Text(
                'Nothing is recorded for this person any more.',
                style: LoopdType.body.copyWith(color: c.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, WidgetRef ref, LendingPerson person) {
    final c = context.colors;
    final now = clock();
    final side = sideOf(person);
    final (colour, tint) = sideColours(c, side);
    final both = person.offsetPaise > 0;
    final (lentLeft, borrowedLeft) = (formatRupees(person.lentLeftPaise), formatRupees(person.borrowedLeftPaise));
    final last = side == DueSide.youOwe
        ? person.entries.where((entry) => entry.kind == TransactionKind.payBack).lastOrNull
        : person.lastRepayment;
    // What is left of each loan and borrowing once offset, and before.
    final left = {
      for (final loan in [...person.open, ...person.debts]) loan.entry.id: loan.leftPaise,
    };
    final unpaid = _unpaid(person.entries);
    final since = person.entries.where((entry) => (unpaid[entry.id] ?? 0) > 0).firstOrNull;
    final openCount = unpaid.values.where((paise) => paise > 0).length;
    final hasLent = person.entries.any((entry) => entry.kind == TransactionKind.loan);
    final list = person.entries.reversed.toList();
    return [
      Container(
        padding: const EdgeInsets.all(LoopdSpace.xl),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(26)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PersonAvatar(name: person.name, size: 52, colour: colour),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(person.name, style: LoopdType.title.copyWith(color: c.textPrimary)),
                      ),
                      Text(
                        since == null || side == DueSide.settled
                            ? 'Nothing owed'
                            : '${both ? 'Lent and borrowed' : _count(openCount, side)} · since '
                                  '${lendingDay(since.occurredAt, now: now)}',
                        style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.lg),
            Text(switch (side) {
              DueSide.owesYou => 'Owes you',
              DueSide.youOwe => 'You owe',
              DueSide.settled => 'Nothing owed',
            }, style: LoopdType.small.copyWith(color: colour)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatRupees(side == DueSide.youOwe ? person.youOwePaise : person.owedPaise),
                style: LoopdType.amountLarge.copyWith(color: c.textPrimary, fontSize: 44),
              ),
            ),
            Text(
              both && side == DueSide.youOwe
                  ? 'Borrowed $borrowedLeft · you lent $lentLeft'
                  : both
                  ? 'Lent $lentLeft · you borrowed $borrowedLeft'
                  : last == null
                  ? 'Nothing paid back yet'
                  : '${side == DueSide.youOwe ? 'Last paid back' : 'Last repayment'}: '
                        '${formatRupees(last.amountPaise)} on ${lendingDay(last.occurredAt, now: now)}',
              style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: LoopdSpace.lg),
            Row(
              children: switch (side) {
                DueSide.owesYou => [
                  Expanded(
                    child: LoopdButton(
                      label: 'Mark received',
                      accent: c.lending,
                      onTap: () => showLendSheet(context, mode: LendMode.received, personId: person.id, clock: clock),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _more(context, person, LendMode.lend)),
                ],
                DueSide.youOwe => [
                  Expanded(
                    child: LoopdButton(
                      label: 'Pay back',
                      accent: c.owe,
                      onTap: () => showLendSheet(context, mode: LendMode.payBack, personId: person.id, clock: clock),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _more(context, person, LendMode.borrow)),
                ],
                DueSide.settled => [
                  Expanded(child: _more(context, person, LendMode.lend)),
                  const SizedBox(width: 10),
                  Expanded(child: _more(context, person, LendMode.borrow)),
                ],
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: LoopdSpace.xl),
      Semantics(
        header: true,
        child: Text(
          '${switch ((hasLent, person.hasBorrowed)) {
            (true, true) => 'Lent and borrowed',
            (false, true) => 'Borrowed',
            _ => 'Lent',
          }} · tap one to edit',
          style: LoopdType.small.copyWith(color: c.textMuted),
        ),
      ),
      const SizedBox(height: 10),
      Container(
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 6),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.card),
          border: Border.all(color: c.line),
        ),
        child: Column(
          children: [
            for (final (i, entry) in list.indexed) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
              _EntryRow(
                entry: entry,
                now: now,
                status: _status(entry, person, side, left: left[entry.id] ?? 0, unpaid: unpaid[entry.id] ?? 0),
                isOpen: (left[entry.id] ?? 0) > 0,
                onTap: () => switch ((entry.kind, entry.splitOf, onOpenSplit)) {
                  (TransactionKind.writeOff, _, _) => showWriteOffSheet(context, person, entry: entry),
                  (_, final String bill?, final open?) => open(context, bill),
                  _ => showLendSheet(context, mode: LendMode.of(entry.kind), entry: entry, clock: clock),
                },
              ),
            ],
          ],
        ),
      ),
      // A statement is for someone who owes money lent: the extras for money
      // the owner owes were left out (round 48). Sharing is Android only for
      // now (iOS: Coming Soon).
      if (defaultTargetPlatform == TargetPlatform.android && !person.hasBorrowed) ...[
        const SizedBox(height: LoopdSpace.xl),
        LoopdButton(
          label: 'Share a plain-text statement',
          icon: Icons.ios_share_rounded,
          style: LoopdButtonStyle.outlined,
          onTap: () => _share(context, ref, person),
        ),
        const SizedBox(height: 10),
        Text(
          'You choose who to share it with. Loopd never messages ${person.name}.',
          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
        ),
      ],
    ];
  }

  /// What is left of each loan and borrowing in [entries], by its id, as
  /// paid back or written off: the other side is not taken off.
  static Map<String, int> _unpaid(List<LendingEntry> entries) {
    final byAccount = <String, int>{};
    for (final entry in entries) {
      for (final MapEntry(key: account, value: paise) in entry.shares.entries) {
        final change = entry.opens ? paise : -paise;
        byAccount.update(account, (sum) => sum + change, ifAbsent: () => change);
      }
    }
    return {
      for (final entry in entries)
        if (entry.opens) entry.id: byAccount[entry.shares.keys.single] ?? 0,
    };
  }

  /// Under a loan or a borrowing: what is left of it, or how it closed. One
  /// the other side took off says so, as it was not paid back (round 48).
  static String? _status(
    LendingEntry entry,
    LendingPerson person,
    DueSide side, {
    required int left,
    required int unpaid,
  }) {
    if (!entry.opens) return null;
    final borrowed = entry.kind == TransactionKind.borrow;
    if (left > 0) {
      if (left < entry.amountPaise) return '${formatRupees(left)} left';
      return borrowed ? 'Nothing paid back yet' : 'Nothing back yet';
    }
    if (unpaid == 0 || side == DueSide.settled) return 'Settled';
    return borrowed ? 'Taken off what ${person.name} owes' : 'Taken off what you owe';
  }

  static String _count(int n, DueSide side) {
    final word = side == DueSide.youOwe ? 'borrowing' : 'loan';
    return '$n open ${n == 1 ? word : '${word}s'}';
  }

  /// Lend more, or Borrow more, as an outlined button.
  Widget _more(BuildContext context, LendingPerson person, LendMode mode) {
    final c = context.colors;
    final borrow = mode == LendMode.borrow;
    return LoopdButton(
      label: borrow ? 'Borrow more' : 'Lend more',
      style: LoopdButtonStyle.outlined,
      accent: borrow ? c.owe : c.lending,
      onTap: () => showLendSheet(context, mode: mode, personId: person.id, clock: clock),
    );
  }

  Future<void> _share(BuildContext context, WidgetRef ref, LendingPerson person) async {
    try {
      await ref.read(shareApiProvider).shareText(lendingStatement(person, now: clock()));
    } on PlatformException catch (error, stack) {
      _log.warning('share_failed', error, stack);
      if (context.mounted) showLoopdToast(context, 'Could not open the share screen', kind: LoopdToastKind.problem);
    }
  }
}

/// One thing in the list: lent, borrowed, money back either way, or written
/// off. A loan or a borrowing says what is left of it.
class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.now, required this.onTap, this.status, this.isOpen = false});

  final LendingEntry entry;
  final DateTime now;
  final VoidCallback onTap;

  /// What is left of a loan or a borrowing, or how it closed; null for the
  /// rest.
  final String? status;

  /// Something is still owed on it, so [status] is in its colour.
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = formatRupees(entry.amountPaise);
    final (title, icon, colour, tint, way) = switch (entry.kind) {
      TransactionKind.loan => ('Lent $amount', Icons.north_east_rounded, c.lending, c.lendingTint, 'from'),
      TransactionKind.repayment => ('Received $amount', Icons.south_west_rounded, c.money, c.moneyTint, 'into'),
      TransactionKind.borrow => ('Borrowed $amount', Icons.south_west_rounded, c.owe, c.oweTint, 'into'),
      TransactionKind.payBack => ('Paid back $amount', Icons.north_east_rounded, c.owe, c.oweTint, 'from'),
      _ => ('Wrote off $amount', Icons.close_rounded, c.textSecondary, c.surfaceRaised, ''),
    };
    final line = [
      ?entry.about,
      if (entry.splitOf != null) 'Split',
      lendingDay(entry.occurredAt, now: now),
      if (entry.account case final account?) '$way ${accountLabel(account)}',
      // A correction is never hidden (proposal section 6).
      if (entry.isEdited) 'Edited',
    ].join(' · ');
    final status = this.status;
    final small = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);
    return LoopdPressable(
      onTap: onTap,
      pressedScale: 1,
      label: [title, line, ?entry.note, ?status, 'Edit'].join('. '),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: LoopdSpace.sm),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                  child: Icon(icon, size: 17, color: colour),
                ),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: LoopdType.label.copyWith(
                          color: entry.kind == TransactionKind.repayment ? c.money : c.textPrimary,
                        ),
                      ),
                      Text(line, style: small),
                      if (entry.note case final note?)
                        Text(note, maxLines: 2, overflow: TextOverflow.ellipsis, style: small),
                      if (status != null)
                        Text(
                          status,
                          style: LoopdType.caption.copyWith(
                            color: isOpen ? colour : c.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: LoopdSpace.sm),
                Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
