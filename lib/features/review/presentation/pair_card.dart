import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'pair_parts.dart';
import 'pair_route.dart';
import 'review_look.dart';

/// Today's usual card for a self transfer or a card bill (screen S11; owner,
/// 30 Nov 2026), with the route in place of the bank strip. It has no
/// category and no Looks Good, so it can never be taken for a payment.
class PairCard extends ConsumerWidget {
  const PairCard({required this.pair, required this.accounts, super.key});

  final InboxPair pair;
  final Map<String, LedgerAccount> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    void open() => openPair(context, pair, accounts);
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
          const SizedBox(height: LoopdSpace.lg),
          if (pair.isSure)
            Row(
              children: [
                Expanded(
                  child: LoopdButton(label: 'Review', style: LoopdButtonStyle.outlined, onTap: open),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LoopdButton(
                    label: 'Dismiss',
                    style: LoopdButtonStyle.solid,
                    onTap: () => dismissPair(context, ref, pair),
                  ),
                ),
              ],
            )
          else
            LoopdButton(label: 'Review', accent: c.review, trailingIcon: Icons.arrow_forward_rounded, onTap: open),
        ],
      ),
    );
  }
}
