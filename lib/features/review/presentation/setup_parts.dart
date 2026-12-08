import 'package:flutter/material.dart';

import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

// The parts the setup sheets share: SMS (mockup `SmsSetup.dc.html`, S1 to
// S4) and bank emails (`EmailSetup.dc.html`, E1 to E5), drawn alike.

/// The icon in its tile, the title and the line under it.
class SetupHeader extends StatelessWidget {
  const SetupHeader({
    required this.icon,
    required this.colour,
    required this.tint,
    required this.title,
    required this.subtitle,
    super.key,
  });

  final IconData icon;
  final Color colour;
  final Color tint;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(17)),
          child: Icon(icon, size: 26, color: colour),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A tinted note with an icon.
class SetupNote extends StatelessWidget {
  const SetupNote({
    required this.icon,
    required this.colour,
    required this.tint,
    required this.text,
    this.textColour,
    super.key,
  });

  final IconData icon;
  final Color colour;
  final Color tint;
  final String text;

  /// The words' colour; the main text colour when null.
  final Color? textColour;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colour),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: LoopdType.caption.copyWith(
                color: textColour ?? c.textPrimary,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
