import 'package:flutter/material.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'pair_route.dart';

/// What the owner said about money sent to a person.
enum PersonPayment { lent, expense }

/// Asks whether money sent to a person was lent (mockup `LendReview.dc.html`,
/// L5). It saves nothing; null when it was closed.
Future<PersonPayment?> showLentOrExpenseSheet(BuildContext context, InboxItem item, LedgerAccount? account) =>
    showLoopdSheet<PersonPayment>(
      context: context,
      title: 'Lent or expense?',
      builder: (context) {
        final c = context.colors;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(formatRupees(item.amountPaise), style: LoopdType.amountLarge.copyWith(color: c.textPrimary)),
              const SizedBox(height: LoopdSpace.lg),
              PersonRoute(item: item, account: account),
              const SizedBox(height: LoopdSpace.lg),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
                decoration: BoxDecoration(color: c.lendingTint, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
                child: Text(
                  'Money you lent is never counted as spending.',
                  style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: LoopdSpace.lg),
              LoopdButton(
                label: 'I lent it',
                accent: c.lending,
                onTap: () => Navigator.of(context).pop(PersonPayment.lent),
              ),
              const SizedBox(height: 10),
              LoopdButton(
                label: 'It’s an expense',
                style: LoopdButtonStyle.outlined,
                onTap: () => Navigator.of(context).pop(PersonPayment.expense),
              ),
            ],
          ),
        );
      },
    );
