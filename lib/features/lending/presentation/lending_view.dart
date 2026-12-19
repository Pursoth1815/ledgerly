import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/routing/route_paths.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'lend_sheet.dart';
import 'lending_parts.dart';

/// The Money tab's Dues segment (mockup `Dues.dc.html`, DU1, round 48): what
/// is owed to the owner and what they owe, a suggested repayment, and each
/// person once, lent and borrowed offset, the largest amount first. There
/// are no due dates.
class LendingView extends ConsumerStatefulWidget {
  const LendingView({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  ConsumerState<LendingView> createState() => _LendingViewState();
}

class _LendingViewState extends ConsumerState<LendingView> {
  bool _showSettled = false;

  void _open(LendingPerson person) => context.push(RoutePaths.lendingPerson(person.id));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reportAsync = ref.watch(lendingReportProvider);
    final report = reportAsync.value;
    if (reportAsync.hasError) {
      return const LoopdErrorNote('Dues could not be loaded. Switch tabs and come back.');
    }
    if (report == null) return const LoopdSkeletonRows(label: 'Loading dues');
    final (owing, owed, settled) = (report.owing, report.owed, report.settled);
    final now = widget.clock();
    Widget box(List<Widget> rows) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
            Padding(padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 12, LoopdSpace.md, 12), child: row),
          ],
        ],
      ),
    );
    Widget heading(String text) => Semantics(
      header: true,
      child: Text(text, style: LoopdType.small.copyWith(color: c.textMuted)),
    );
    Widget people(String title, List<LendingPerson> people, {required bool youOwe}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        heading(title),
        const SizedBox(height: 10),
        box([
          for (final person in people)
            Row(
              children: [
                Expanded(
                  child: PersonRow(person: person, now: now, onTap: () => _open(person)),
                ),
                const SizedBox(width: 10),
                youOwe
                    ? LoopdRoundButton(
                        icon: Icons.north_east_rounded,
                        label: 'Pay back ${person.name}',
                        background: c.oweTint,
                        foreground: c.owe,
                        onTap: () =>
                            showLendSheet(context, mode: LendMode.payBack, personId: person.id, clock: widget.clock),
                      )
                    : LoopdRoundButton(
                        icon: Icons.south_west_rounded,
                        label: 'Mark received from ${person.name}',
                        background: c.moneyTint,
                        foreground: c.money,
                        onTap: () =>
                            showLendSheet(context, mode: LendMode.received, personId: person.id, clock: widget.clock),
                      ),
              ],
            ),
        ]),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(LoopdSpace.xl),
          decoration: BoxDecoration(color: c.lendingTint, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (owing.isEmpty && owed.isEmpty) ...[
                Text('Nothing owed either way', style: LoopdType.title.copyWith(color: c.textPrimary)),
                const SizedBox(height: LoopdSpace.xs),
                Text(
                  'Money you lend or borrow shows here until it is paid back. '
                  'It is never counted as spending or income.',
                  style: LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ] else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Total(
                          label: 'Owed to you',
                          colour: c.lending,
                          paise: report.owedPaise,
                          count: owing.length,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: VerticalDivider(width: 1, thickness: 1, color: c.line),
                      ),
                      Expanded(
                        child: _Total(label: 'You owe', colour: c.owe, paise: report.youOwePaise, count: owed.length),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: LoopdSpace.lg),
              Row(
                children: [
                  Expanded(
                    child: LoopdButton(
                      label: 'Lend money',
                      accent: c.lending,
                      onTap: () => showLendSheet(context, clock: widget.clock),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LoopdButton(
                      label: 'I borrowed',
                      style: LoopdButtonStyle.outlined,
                      accent: c.owe,
                      onTap: () => showLendSheet(context, mode: LendMode.borrow, clock: widget.clock),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        for (final match in ref.watch(repaymentMatchesProvider)) ...[
          const SizedBox(height: 18),
          RepaymentSuggestion(key: ValueKey(match.item.id), match: match),
        ],
        if (owing.isNotEmpty) people('Owe you', owing, youOwe: false),
        if (owed.isNotEmpty) people('You owe', owed, youOwe: true),
        if (settled.isNotEmpty) ...[
          const SizedBox(height: 18),
          LoopdPressable(
            onTap: () => setState(() => _showSettled = !_showSettled),
            label: 'Settled, ${settled.length}. ${_showSettled ? 'Hide' : 'Show'}',
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
                  border: Border.all(color: c.line),
                ),
                child: Row(
                  children: [
                    // Not "All paid back": some may have been written off
                    // or offset.
                    Expanded(
                      child: Text('Settled', style: LoopdType.small.copyWith(color: c.textSecondary)),
                    ),
                    Text(
                      settled.length == 1 ? '1 person' : '${settled.length} people',
                      style: LoopdType.small.copyWith(color: c.textSecondary),
                    ),
                    Icon(
                      _showSettled ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                      size: 18,
                      color: c.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_showSettled) ...[
            const SizedBox(height: 10),
            box([for (final person in settled) PersonRow(person: person, now: now, onTap: () => _open(person))]),
          ],
        ],
      ],
    );
  }
}

/// One side of the totals card: "Owed to you ₹2,800 · 2 people".
class _Total extends StatelessWidget {
  const _Total({required this.label, required this.colour, required this.paise, required this.count});

  final String label;
  final Color colour;
  final int paise;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = formatRupees(paise);
    final people = count == 0 ? 'nobody' : (count == 1 ? '1 person' : '$count people');
    return MergeSemantics(
      child: Semantics(
        label: '$label $amount, $people',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: LoopdType.small.copyWith(color: colour)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(amount, style: LoopdType.amountLarge.copyWith(color: c.textPrimary, fontSize: 30)),
            ),
            Text(
              count == 0 ? 'Nobody' : people,
              style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
