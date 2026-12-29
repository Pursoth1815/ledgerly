import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_ocean_card.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'today_date.dart';

/// Today's Spending card (mockup `Main.dc.html`, screen 1): the same card as
/// the Money tab (owner, 7 Dec 2026). Since round 42 (R, owner, 13 Dec 2026)
/// it is the ocean card with no chip or waves: the month so far and how many
/// expenses on top, today's amount as a pill top right, the month's total,
/// and UPI, Credit Card and Cash as pills. A method with nothing spent is
/// left out, as on the Money tab.
class SpendingCard extends StatelessWidget {
  const SpendingCard({required this.month, required this.now, super.key});

  /// This month's spending so far.
  final SpendingReport month;
  final DateTime now;

  /// A card that has nothing to say is not shown (proposal section 3).
  static bool hasSomething(SpendingReport month) => month.totalPaise > 0;

  @override
  Widget build(BuildContext context) {
    final today = localDay(now);
    final todayPaise = month.entries.where((e) => e.localDate == today).fold(0, (sum, e) => sum + e.countedPaise);
    final methods = month.byMethod;
    final monthLabel = '${monthName(now)} so far';
    final count = month.entries.where((e) => !e.isRefund && !e.notMine).length;
    final countText = count == 1 ? '1 expense' : '$count expenses';
    Color colour(PaymentMethod m) => switch (m) {
      PaymentMethod.creditCard => LoopdOceanCard.creditCard,
      PaymentMethod.cash => LoopdOceanCard.cash,
      _ => LoopdOceanCard.upi,
    };
    String name(PaymentMethod m) => switch (m) {
      PaymentMethod.creditCard => 'Credit Card',
      PaymentMethod.cash => 'Cash',
      _ => 'UPI',
    };
    String short(PaymentMethod m) => m == PaymentMethod.creditCard ? 'Card' : name(m);

    return LoopdOceanCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A screen reader hears the card's name here, and the
                  // month with the amount below.
                  Semantics(
                    container: true,
                    header: true,
                    label: 'Spending',
                    excludeSemantics: true,
                    child: Text(
                      monthLabel,
                      style: LoopdType.bodyStrong.copyWith(color: LoopdOceanCard.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    countText,
                    style: LoopdType.caption.copyWith(color: LoopdOceanCard.soft, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.sm),
            Semantics(
              container: true,
              label: 'Today, ${formatRupees(todayPaise)}',
              excludeSemantics: true,
              child: LoopdOceanPill(text: 'Today ${formatRupees(todayPaise)}', dot: LoopdOceanCard.upi),
            ),
          ],
        ),
        Semantics(
          container: true,
          label: '$monthLabel, ${formatRupees(month.totalPaise)}',
          excludeSemantics: true,
          child: FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              formatRupees(month.totalPaise),
              style: LoopdType.amountLarge.copyWith(color: LoopdOceanCard.white, fontSize: 42, letterSpacing: -0.9),
            ),
          ),
        ),
        if (methods.isNotEmpty)
          Semantics(
            container: true,
            label: methods.map((m) => '${name(m.$1)} ${formatRupees(m.$2)}').join(', '),
            excludeSemantics: true,
            child: Wrap(
              spacing: LoopdOceanPill.gap,
              runSpacing: LoopdOceanPill.gap,
              children: [
                for (final (method, paise) in methods)
                  LoopdOceanPill(text: '${short(method)} ${formatRupees(paise)}', dot: colour(method)),
              ],
            ),
          ),
      ],
    );
  }
}
