import 'package:flutter/material.dart';

import '../loopd_spacing.dart';

/// A card shaped like a payment card (mockups 5a and 5b, review round 24,
/// option B) in a bank's own colour, with a sheen, for one account's spending
/// on Money. All spending uses `LoopdOceanCard` (round 42).
/// Its [children] are spread from top to bottom, as on a real card. It never
/// gets shorter than a payment card's shape, and grows with large text.
class LoopdMetalCard extends StatelessWidget {
  const LoopdMetalCard({required this.children, required this.colours, this.label, super.key});

  final List<Widget> children;

  /// Three stops across the card, from the top left.
  final List<Color> colours;

  /// What a screen reader says for the whole card; null reads the children.
  final String? label;

  /// A payment card's shape.
  static const aspect = 1.75;

  /// The text on the card: white and softer white.
  static const white = Color(0xFFFFFFFF);
  static const soft = Color(0xCCFFFFFF);

  /// A bank's colour as a card: deeper across the middle.
  static List<Color> tinted(Color base) => [base, Color.lerp(base, const Color(0xFF000000), 0.35)!, base];

  @override
  Widget build(BuildContext context) {
    final card = LayoutBuilder(
      builder: (context, constraints) => Container(
        constraints: BoxConstraints(minHeight: constraints.maxWidth / aspect),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LoopdRadius.section),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colours,
            stops: const [0, 0.55, 1],
          ),
          border: const Border(top: BorderSide(color: Color(0x1FFFFFFF))),
        ),
        child: Stack(
          children: [
            // The sheen across the card.
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1, -0.6),
                    end: Alignment(1, 0.6),
                    colors: [Color(0x00FFFFFF), Color(0x14FFFFFF), Color(0x00FFFFFF)],
                    stops: [0.35, 0.45, 0.55],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxWidth / aspect - 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (i, child) in children.indexed) ...[
                      if (i > 0) const SizedBox(height: LoopdSpace.md),
                      child,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (label == null) return card;
    return Semantics(container: true, label: label, excludeSemantics: true, child: card);
  }
}
