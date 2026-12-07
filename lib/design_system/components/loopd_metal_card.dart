import 'package:flutter/material.dart';

import '../loopd_spacing.dart';
import '../loopd_typography.dart';

/// A card shaped like a payment card (mockups 1, 5a and 5b, review round 24,
/// option B): graphite with a sheen in both themes, or a bank's own colour.
/// Its [children] are spread from top to bottom, as on a real card. It never
/// gets shorter than a payment card's shape, and grows with large text.
class LoopdMetalCard extends StatelessWidget {
  const LoopdMetalCard({required this.children, this.colours = graphite, this.label, super.key});

  final List<Widget> children;

  /// Three stops across the card, from the top left.
  final List<Color> colours;

  /// What a screen reader says for the whole card; null reads the children.
  final String? label;

  /// A payment card's shape.
  static const aspect = 1.75;

  /// The graphite of the card for all spending.
  static const graphite = [Color(0xFF2A2F3D), Color(0xFF12151C), Color(0xFF232836)];

  /// The text on the card: white, softer white and the grey caption.
  static const white = Color(0xFFFFFFFF);
  static const soft = Color(0xCCFFFFFF);
  static const caption = Color(0xFFB6BCC9);

  /// UPI, Credit Card and Cash as they read on the dark card.
  static const upi = Color(0xFF34D399);
  static const creditCard = Color(0xFFC4A5FF);
  static const cash = Color(0xFF38BDF8);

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

/// The gold chip of a payment card, with its contact lines (owner, 7 Dec
/// 2026: a plain gold square did not read as a chip).
class LoopdCardChip extends StatelessWidget {
  const LoopdCardChip({super.key});

  static const size = Size(38, 28);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: size, painter: _ChipPainter()),
  );
}

class _ChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6DE94), Color(0xFFD4AE52), Color(0xFFA67C2A), Color(0xFFE2C06A)],
          stops: [0, 0.4, 0.75, 1],
        ).createShader(Offset.zero & size),
    );
    final line = Paint()
      ..color = const Color(0x8C6B4A12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    // The middle column, with a pad in its centre.
    final left = w * 0.36;
    final right = w * 0.64;
    canvas
      ..drawLine(Offset(left, 0), Offset(left, h), line)
      ..drawLine(Offset(right, 0), Offset(right, h), line);
    // The contacts on either side.
    for (final y in [h / 3, h * 2 / 3]) {
      canvas
        ..drawLine(Offset(0, y), Offset(left, y), line)
        ..drawLine(Offset(right, y), Offset(w, y), line);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(left, h * 0.3, right, h * 0.7), const Radius.circular(3)),
      Paint()..color = const Color(0xFFD9B65E),
    );
    canvas
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(left, h * 0.3, right, h * 0.7), const Radius.circular(3)), line)
      ..drawRRect(body.deflate(0.5), line..color = const Color(0x66FFF3C4));
  }

  @override
  bool shouldRepaint(_ChipPainter oldDelegate) => false;
}

/// The tap-to-pay waves of a payment card, in the card's grey.
class LoopdContactless extends StatelessWidget {
  const LoopdContactless({super.key});

  static const size = Size(26, 26);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: size, painter: _ContactlessPainter()),
  );
}

class _ContactlessPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wave = Paint()
      ..color = LoopdMetalCard.caption
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width / 12
      ..strokeCap = StrokeCap.round;
    // Three arcs opening to the right, each wider than the last.
    final centre = Offset(size.width * 0.12, size.height / 2);
    for (final radius in [0.3, 0.55, 0.8]) {
      canvas.drawArc(Rect.fromCircle(center: centre, radius: size.width * radius), -0.75, 1.5, false, wave);
    }
  }

  @override
  bool shouldRepaint(_ContactlessPainter oldDelegate) => false;
}

/// One method's amount on the dark card, as a tinted pill.
class LoopdMetalPill extends StatelessWidget {
  const LoopdMetalPill({required this.text, required this.colour, super.key});

  final String text;
  final Color colour;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: colour.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
    child: Text(
      text,
      style: LoopdType.caption.copyWith(color: colour, fontWeight: FontWeight.w700),
    ),
  );
}
