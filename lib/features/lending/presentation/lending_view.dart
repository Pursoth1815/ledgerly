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

/// The Money tab's Lending segment (mockup `MoneyLending.dc.html`, L1): the
/// total owed to the owner, a suggested repayment, and each person, the
/// largest amount first. There are no due dates.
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
      return const LoopdErrorNote('Lending could not be loaded. Switch tabs and come back.');
    }
    if (report == null) return const LoopdSkeletonRows(label: 'Loading lending');
    final (owing, settled) = (report.owing, report.settled);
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(LoopdSpace.xl),
          decoration: BoxDecoration(color: c.lendingTint, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (owing.isEmpty) ...[
                Text('Nobody owes you', style: LoopdType.title.copyWith(color: c.textPrimary)),
                const SizedBox(height: LoopdSpace.xs),
                Text(
                  'Money you lend shows here until it comes back. It is never counted as spending.',
                  style: LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ] else ...[
                Text('Owed to you', style: LoopdType.small.copyWith(color: c.lending)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatRupees(report.owedPaise),
                    style: LoopdType.amountLarge.copyWith(color: c.textPrimary, fontSize: 44),
                  ),
                ),
                Text(
                  [
                    'Lent ${formatRupees(report.lentPaise)}',
                    if (report.backPaise > 0) '${formatRupees(report.backPaise)} back',
                  ].join(' · '),
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
              const SizedBox(height: 14),
              LoopdButton(
                label: 'Lend money',
                accent: c.lending,
                onTap: () => showLendSheet(context, clock: widget.clock),
              ),
            ],
          ),
        ),
        for (final match in ref.watch(repaymentMatchesProvider)) ...[
          const SizedBox(height: 18),
          RepaymentSuggestion(key: ValueKey(match.item.id), match: match),
        ],
        if (owing.isNotEmpty) ...[
          const SizedBox(height: 18),
          box([
            for (final person in owing)
              Row(
                children: [
                  Expanded(
                    child: PersonRow(person: person, now: now, onTap: () => _open(person)),
                  ),
                  const SizedBox(width: 10),
                  LoopdRoundButton(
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
        if (settled.isNotEmpty) ...[
          const SizedBox(height: 18),
          LoopdPressable(
            onTap: () => setState(() => _showSettled = !_showSettled),
            label: 'Nothing owed, ${settled.length}. ${_showSettled ? 'Hide' : 'Show'}',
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
                    // Not "All paid back": some may have been written off.
                    Expanded(
                      child: Text('Nothing owed', style: LoopdType.small.copyWith(color: c.textSecondary)),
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
