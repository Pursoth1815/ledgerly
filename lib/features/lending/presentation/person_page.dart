import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// One person (mockup `Lending.dc.html`, screen 5): what they owe, their
/// open loans, and their history with the bank on each entry. A history row
/// opens it to change or delete.
class PersonPage extends ConsumerWidget {
  const PersonPage({required this.personId, this.clock = DateTime.now, super.key});

  final String personId;
  final DateTime Function() clock;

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
    final last = person.lastRepayment;
    final open = person.open;
    Widget heading(String text) => Semantics(
      header: true,
      child: Text(text, style: LoopdType.small.copyWith(color: c.textMuted)),
    );
    final history = person.entries.reversed.toList();
    return [
      Container(
        padding: const EdgeInsets.all(LoopdSpace.xl),
        decoration: BoxDecoration(color: c.lendingTint, borderRadius: BorderRadius.circular(26)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PersonAvatar(name: person.name, size: 52),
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
                        open.isEmpty
                            ? 'No open loans'
                            : '${open.length} open ${open.length == 1 ? 'loan' : 'loans'} · since '
                                  '${lendingDay(open.first.entry.occurredAt, now: now)}',
                        style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.lg),
            Text('Owes you', style: LoopdType.small.copyWith(color: c.lending)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatRupees(person.owedPaise),
                style: LoopdType.amountLarge.copyWith(color: c.textPrimary, fontSize: 44),
              ),
            ),
            Text(
              last == null
                  ? 'Nothing paid back yet'
                  : 'Last repayment: ${formatRupees(last.amountPaise)} on ${lendingDay(last.occurredAt, now: now)}',
              style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: LoopdSpace.lg),
            Row(
              children: [
                if (person.owedPaise > 0) ...[
                  Expanded(
                    child: LoopdButton(
                      label: 'Mark received',
                      accent: c.lending,
                      onTap: () => showLendSheet(context, mode: LendMode.received, personId: person.id, clock: clock),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: LoopdButton(
                    label: 'Lend more',
                    style: LoopdButtonStyle.outlined,
                    accent: c.lending,
                    onTap: () => showLendSheet(context, personId: person.id, clock: clock),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      if (open.isNotEmpty) ...[
        const SizedBox(height: LoopdSpace.xl),
        heading('Open loans · oldest is repaid first'),
        for (final loan in open) ...[const SizedBox(height: 10), _OpenLoanCard(loan: loan, now: now)],
      ],
      const SizedBox(height: LoopdSpace.xl),
      Row(
        children: [
          Expanded(child: heading('History')),
          Text(
            'Still owed',
            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
          ),
        ],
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
            for (final (i, entry) in history.indexed) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
              _HistoryRow(
                entry: entry,
                now: now,
                onTap: () => entry.kind == TransactionKind.writeOff
                    ? showWriteOffSheet(context, person, entry: entry)
                    : showLendSheet(
                        context,
                        mode: entry.kind == TransactionKind.loan ? LendMode.lend : LendMode.received,
                        entry: entry,
                        clock: clock,
                      ),
              ),
            ],
          ],
        ),
      ),
      // Sharing is Android only for now (iOS: Coming Soon).
      if (defaultTargetPlatform == TargetPlatform.android) ...[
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

  Future<void> _share(BuildContext context, WidgetRef ref, LendingPerson person) async {
    try {
      await ref.read(shareApiProvider).shareText(lendingStatement(person, now: clock()));
    } on PlatformException {
      if (context.mounted) showLoopdToast(context, 'Could not open the share screen', kind: LoopdToastKind.problem);
    }
  }
}

class _OpenLoanCard extends StatelessWidget {
  const _OpenLoanCard({required this.loan, required this.now});

  final OpenLoan loan;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entry = loan.entry;
    final small = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(LoopdSpace.lg),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.card),
          border: Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.about ?? 'Loan', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                      Text(
                        [
                          lendingDay(entry.occurredAt, now: now),
                          if (entry.account case final account?) 'from ${accountLabel(account)}',
                        ].join(' · '),
                        style: small,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LoopdSpace.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${formatRupees(loan.leftPaise)} left',
                          style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 16),
                        ),
                        Text('of ${formatRupees(loan.lentPaise)}', style: small),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PaidBackBar(backPaise: loan.backPaise, lentPaise: loan.lentPaise, height: 8),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.now, required this.onTap});

  final LendingEntry entry;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = formatRupees(entry.amountPaise);
    final (title, icon, colour, tint, way) = switch (entry.kind) {
      TransactionKind.loan => ('Lent $amount', Icons.north_east_rounded, c.lending, c.lendingTint, 'from'),
      TransactionKind.repayment => ('Received $amount', Icons.south_west_rounded, c.money, c.moneyTint, 'into'),
      _ => ('Wrote off $amount', Icons.close_rounded, c.textSecondary, c.surfaceRaised, ''),
    };
    final line = [
      lendingDay(entry.occurredAt, now: now),
      if (entry.account case final account?) '$way ${accountLabel(account)}',
      // A correction is never hidden (proposal section 6).
      if (entry.isEdited) 'Edited',
    ].join(' · ');
    final after = formatRupees(entry.owedAfterPaise);
    final small = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);
    return LoopdPressable(
      onTap: onTap,
      pressedScale: 1,
      label: [title, line, ?entry.about, ?entry.note, 'Still owed $after'].join('. '),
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
                  flex: 3,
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
                    ],
                  ),
                ),
                const SizedBox(width: LoopdSpace.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(after, style: LoopdType.amount.copyWith(color: c.textSecondary, fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
