import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_category_form.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../expenses/expenses.dart' show CategoryTile, whenText;

/// A payment Paid found before opening the form: in Money, or still waiting
/// in the Review Inbox.
class AlreadyPaid {
  const AlreadyPaid({
    required this.name,
    required this.paise,
    required this.at,
    required this.category,
    required this.inInbox,
  });

  final String name;
  final int paise;
  final DateTime at;
  final LedgerCategory? category;
  final bool inInbox;
}

/// "Already paid?" (mockup 26d). True for "Yes, this one", false for "No, add
/// an expense", null when it was closed.
Future<bool?> showAlreadyPaidSheet(
  BuildContext context, {
  required String payment,
  required AlreadyPaid found,
  required DateTime now,
}) => showLoopdSheet<bool>(
  context: context,
  title: 'Already paid?',
  builder: (context) {
    final c = context.colors;
    final category = found.category;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'This payment is in ${found.inInbox ? 'the Review Inbox' : 'Money'}. Is it $payment?',
            style: LoopdType.body.copyWith(color: c.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 14),
          MergeSemantics(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
              child: Row(
                children: [
                  if (category == null)
                    LoopdCategoryTile(color: c.surface, glyph: c.textPrimary, icon: 'rupee', size: 40)
                  else
                    CategoryTile(colour: category.colour, icon: category.icon, size: 40),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          found.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [whenText(found.at, now: now), ?category?.name].join(' · '),
                          style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  Text(
                    formatRupees(found.paise),
                    style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          LoopdButton(label: 'Yes, this one', onTap: () => Navigator.of(context).pop(true)),
          const SizedBox(height: 14),
          LoopdButton(
            label: 'No, add an expense',
            style: LoopdButtonStyle.outlined,
            onTap: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  },
);
