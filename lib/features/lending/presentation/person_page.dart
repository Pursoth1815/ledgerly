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
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'lend_sheet.dart';
import 'lending_parts.dart';
import 'loan_reasons.dart';
import 'statement.dart';
import 'write_off_sheet.dart';

final _log = Logger('features.lending');

/// One person (mockup `LoanStory.dc.html`, 38g, round 95): what is owed
/// between the two, lent and borrowed offset, and everything behind it by
/// what it was for ([LoanReasons]). A tap on one time opens it to change or
/// delete.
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
          padding: EdgeInsets.fromLTRB(
            LoopdSpace.gutter,
            LoopdSpace.xl,
            LoopdSpace.gutter,
            116 + MediaQuery.paddingOf(context).bottom,
          ),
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
    final (colour, _) = sideColours(c, side);
    final both = person.offsetPaise > 0;
    final (lentLeft, borrowedLeft) = (formatRupees(person.lentLeftPaise), formatRupees(person.borrowedLeftPaise));
    final unpaid = unpaidOf(person.entries);
    final since = person.entries.where((entry) => (unpaid[entry.id] ?? 0) > 0).firstOrNull;
    return [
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
                if (since != null && side != DueSide.settled)
                  Text(
                    'Since ${lendingDay(since.occurredAt, now: now)}',
                    style: LoopdType.small.copyWith(color: c.textSecondary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: LoopdSpace.sm),
          if (side == DueSide.settled)
            Text('Nothing owed', style: LoopdType.small.copyWith(color: colour))
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    side == DueSide.owesYou ? 'Owes you' : 'You owe',
                    style: LoopdType.caption.copyWith(color: colour),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatRupees(side == DueSide.youOwe ? person.youOwePaise : person.owedPaise),
                      style: LoopdType.amountLarge.copyWith(color: c.textPrimary, fontSize: 28, height: 1.2),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      if (both && side != DueSide.settled) ...[
        const SizedBox(height: LoopdSpace.sm),
        Text(
          side == DueSide.youOwe
              ? 'Borrowed $borrowedLeft · you lent $lentLeft'
              : 'Lent $lentLeft · you borrowed $borrowedLeft',
          style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
      ],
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
      const SizedBox(height: LoopdSpace.xl),
      LoanReasons(
        person: person,
        now: now,
        onEdit: (entry) => switch ((entry.kind, entry.splitOf, onOpenSplit)) {
          (TransactionKind.writeOff, _, _) => showWriteOffSheet(context, person, entry: entry),
          (_, final String bill?, final open?) => open(context, bill),
          _ => showLendSheet(context, mode: LendMode.of(entry.kind), entry: entry, clock: clock),
        },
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
