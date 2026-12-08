import 'package:flutter/material.dart';

import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

// Parts shared by the SMS setup sheet (S1 to S4b) and the Bank emails sheet
// (E7 to E11). Not exported from the feature.

/// Rows in one rounded box with hairlines between them.
class SetupBordered extends StatelessWidget {
  const SetupBordered({required this.children, this.scrolls = false, super.key});

  final List<Widget> children;
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
        children[i],
      ],
    ];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
      child: scrolls
          ? ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: rows)
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
  }
}

/// One reassurance row: a tinted icon, a title and a line.
class SetupPoint extends StatelessWidget {
  const SetupPoint({
    required this.icon,
    required this.colour,
    required this.tint,
    required this.title,
    required this.line,
    super.key,
  });

  final IconData icon;
  final Color colour;
  final Color tint;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 19, color: colour),
            ),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LoopdType.label.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    line,
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One numbered step on a grey tile.
class SetupStep extends StatelessWidget {
  const SetupStep({required this.number, required this.title, required this.line, super.key});

  final String number;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.vault, shape: BoxShape.circle),
            child: Text(
              number,
              style: LoopdType.small.copyWith(color: const Color(0xFFFFFFFF), fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LoopdType.label.copyWith(color: c.textPrimary, height: 1.35)),
                  const SizedBox(height: 3),
                  Text(
                    line,
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
