import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/ledger/ledger_engine.dart';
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
          // The others are in Lending and the Review Inbox.
          if (ref.watch(repaymentMatchesProvider).firstOrNull case final match?) ...[
            const SizedBox(height: 14),
            RepaymentSuggestion(key: ValueKey(match.item.id), match: match),
          ],
          for (final person in owing.take(listed)) ...[
            const SizedBox(height: 14),
            PersonRow(person: person, now: clock(), onTap: open),
          ],
          if (more > 0) ...[
            const SizedBox(height: LoopdSpace.sm),
            LoopdPressable(
              onTap: open,
              label: '$more more in Lending',
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                  alignment: Alignment.centerLeft,
                  child: Text('$more more', style: LoopdType.small.copyWith(color: c.lending)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
