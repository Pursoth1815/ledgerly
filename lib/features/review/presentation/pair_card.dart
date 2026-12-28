import 'package:flutter/material.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'pair_route.dart';
import 'review_look.dart';

/// The card of a self transfer or a card bill (screen S11; owner, 30 Nov
/// 2026), with the route in place of the bank strip. It has no category and
/// can't be saved, so it is never taken for a payment.
class PairCard extends StatelessWidget {
  const PairCard({required this.pair, required this.accounts, super.key});

  final InboxPair pair;
  final Map<String, LedgerAccount> accounts;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(LoopdRadius.section),
        border: Border.all(color: pair.isSure ? c.line : c.review, width: pair.isSure ? 1 : 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: c.surfaceRaised, shape: BoxShape.circle),
                child: Icon(Icons.swap_horiz_rounded, size: 22, color: c.textPrimary),
              ),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pairTitle(pair), style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      '${pair.out.isPasted || (pair.into?.isPasted ?? false)
                          ? 'From your messages'
                          : pair.out.isEmail || (pair.into?.isEmail ?? false)
                          ? 'Detected from email'
                          : 'Detected from SMS'}'
                      ' · ${shortDayTime(pair.newest)}',
                      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LoopdSpace.lg),
          Text(formatRupees(pair.out.amountPaise), style: LoopdType.amountLarge.copyWith(color: c.textPrimary)),
          const SizedBox(height: LoopdSpace.lg),
          PairRoute(pair: pair, accounts: accounts),
          const SizedBox(height: LoopdSpace.md),
          Text(
            pairNote(pair),
            style: LoopdType.small.copyWith(
              color: pair.isSure ? c.textSecondary : c.review,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
