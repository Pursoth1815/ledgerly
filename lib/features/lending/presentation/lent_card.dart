import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'lending_parts.dart';

/// Today's "Lent to friends" (mockup `Main.dc.html`, screen 1): the total
/// still out, a suggested repayment, and who owes the most. Nothing shows
/// when nobody owes anything.
class LentCard extends ConsumerWidget {
  const LentCard({required this.onOpen, this.clock = DateTime.now, super.key});

  /// Opens Lending in the Money tab.
  final void Function(BuildContext context) onOpen;
  final DateTime Function() clock;

  /// How many people Today lists; the rest are in Lending.
  static const listed = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final report = ref.watch(lendingReportProvider).value;
    final owing = report?.owing ?? const [];
    if (report == null || owing.isEmpty) return const SizedBox.shrink();
    final total = formatRupees(report.owedPaise);
    final more = owing.length - listed;
    void open() => onOpen(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: c.lendingTint, borderRadius: BorderRadius.circular(LoopdRadius.section)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Lent to friends', style: LoopdType.small.copyWith(color: c.lending)),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(
                      text: total,
                      style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 17),
                      children: [
                        TextSpan(
                          text: ' out',
                          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          // More room under the title and total (owner, 7 Dec 2026).
          const SizedBox(height: LoopdSpace.xs),
          // The others are in Lending and the Review Inbox.
          if (ref.watch(repaymentMatchesProvider).firstOrNull case final match?) ...[
            const SizedBox(height: 14),
            RepaymentSuggestion(key: ValueKey(match.item.id), match: match),
          ],
          for (final person in owing.take(listed)) ...[
            const SizedBox(height: 14),
            PersonRow(person: person, now: clock(), onTap: open),
          ],
          if (more > 0) ...[const SizedBox(height: 14), _MorePeople(rest: owing.skip(listed).toList(), onTap: open)],
        ],
      ),
    );
  }
}

/// The people Today does not list, in place of a plain "5 more" (owner,
/// 7 Dec 2026): their faces overlapped, how many and what they owe between
/// them, and See all, which opens Lending.
class _MorePeople extends StatelessWidget {
  const _MorePeople({required this.rest, required this.onTap});

  final List<LendingPerson> rest;
  final VoidCallback onTap;

  static const _face = 30.0;
  static const _step = 20.0;
  static const _faces = 3;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final owed = formatRupees(rest.fold(0, (sum, p) => sum + p.owedPaise));
    final count = rest.length == 1 ? '1 more friend' : '${rest.length} more friends';
    final faces = rest.take(_faces).toList();
    return LoopdPressable(
      onTap: onTap,
      label: '$count owe you $owed. See all in Lending',
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: 10),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
          child: Row(
            children: [
              SizedBox(
                width: _face + (faces.length - 1) * _step,
                height: _face,
                child: Stack(
                  children: [
                    for (final (i, person) in faces.indexed)
                      Positioned(
                        left: i * _step,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                          child: PersonAvatar(name: person.name, size: _face - 4),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '$owed out',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
              Text(
                'See all',
                style: LoopdType.small.copyWith(color: c.lending, fontWeight: FontWeight.w700),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: c.lending),
            ],
          ),
        ),
      ),
    );
  }
}
