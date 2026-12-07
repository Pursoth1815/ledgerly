import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_metal_card.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'today_date.dart';

/// Today's Spending card (mockup `Main.dc.html`, screen 1): the same metal
/// card as the Money tab (owner, 7 Dec 2026), with the month so far, today,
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
    Color colour(PaymentMethod m) => switch (m) {
      PaymentMethod.creditCard => LoopdMetalCard.creditCard,
      PaymentMethod.cash => LoopdMetalCard.cash,
      _ => LoopdMetalCard.upi,
    };
    String name(PaymentMethod m) => switch (m) {
      PaymentMethod.creditCard => 'Credit Card',
      PaymentMethod.cash => 'Cash',
      _ => 'UPI',
    };
    String short(PaymentMethod m) => m == PaymentMethod.creditCard ? 'Card' : name(m);

    return LoopdMetalCard(
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                header: true,
                child: Text(
                  'Spending',
                  style: LoopdType.small.copyWith(color: LoopdMetalCard.caption, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: LoopdSpace.sm),
            const LoopdCardChip(),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _Figure(label: monthLabel, paise: month.totalPaise),
            ),
            const SizedBox(width: LoopdSpace.md),
            _TodayBadge(paise: todayPaise),
          ],
        ),
        if (methods.isNotEmpty)
          Semantics(
            container: true,
            label: methods.map((m) => '${name(m.$1)} ${formatRupees(m.$2)}').join(', '),
            excludeSemantics: true,
            child: Wrap(
              spacing: LoopdSpace.sm,
              runSpacing: LoopdSpace.sm,
              children: [
                for (final (method, paise) in methods)
                  LoopdMetalPill(text: '${short(method)} ${formatRupees(paise)}', colour: colour(method)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.paise});

  final String label;
  final int paise;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label, ${formatRupees(paise)}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: LoopdType.caption.copyWith(color: LoopdMetalCard.caption, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              formatRupees(paise),
              style: LoopdType.amountLarge.copyWith(color: LoopdMetalCard.white, fontSize: 36, letterSpacing: -0.8),
            ),
          ),
        ],
      ),
    );
  }
}

/// Today's amount in a small frosted panel on the card, so it reads apart
/// from the month (owner, 7 Dec 2026).
class _TodayBadge extends StatelessWidget {
  const _TodayBadge({required this.paise});

  final int paise;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Today, ${formatRupees(paise)}',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x24FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A small live dot: today is still going.
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: LoopdMetalCard.upi, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                'TODAY',
                style: LoopdType.micro.copyWith(
                  color: LoopdMetalCard.caption,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            formatRupees(paise),
            style: LoopdType.amount.copyWith(color: LoopdMetalCard.white, fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
}
