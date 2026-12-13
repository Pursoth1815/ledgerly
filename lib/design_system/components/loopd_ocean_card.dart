import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../loopd_motion.dart';
import '../loopd_spacing.dart';
import '../loopd_typography.dart';

/// The card for all spending on Today and Money (round 42, R, owner, 13 Dec
/// 2026): teal into blue, with three soft waves rolling slowly along the
/// bottom, and no chip or waves. It looks the same in both themes. Its
/// [children] are spread from top to bottom; it keeps a payment card's
/// shape ([aspect]) and grows with large text.
class LoopdOceanCard extends StatelessWidget {
  const LoopdOceanCard({required this.children, this.label, super.key});

  final List<Widget> children;

  /// What a screen reader says for the whole card; null reads the children.
  final String? label;

  /// Off in tests (`test/flutter_test_config.dart`), so `pumpAndSettle` is
  /// not kept waiting by the waves.
  static bool animate = true;

  /// A payment card's shape, as the bank cards beside it.
  static const aspect = 1.75;

  /// Teal, sea blue and blue, from the top left.
  static const colours = [Color(0xFF0F766E), Color(0xFF0E7490), Color(0xFF1D4ED8)];

  /// The text on the card: white and softer white.
  static const white = Color(0xFFFFFFFF);
  static const soft = Color(0xC7FFFFFF);

  /// UPI, Credit Card and Cash as dots on the water: light enough to read
  /// on teal and blue.
  static const upi = Color(0xFF6EE7B7);
  static const creditCard = Color(0xFFF0ABFC);
  static const cash = Color(0xFF7DD3FC);

  @override
  Widget build(BuildContext context) {
    final card = LayoutBuilder(
      builder: (context, constraints) => Container(
        constraints: BoxConstraints(minHeight: constraints.maxWidth / aspect),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LoopdRadius.section),
          gradient: const LinearGradient(
            begin: Alignment(-0.6, -1),
            end: Alignment(0.6, 1),
            colors: colours,
            stops: [0, 0.45, 1],
          ),
          border: const Border(top: BorderSide(color: Color(0x2EFFFFFF))),
          boxShadow: const [BoxShadow(color: Color(0x660E7490), blurRadius: 40, offset: Offset(0, 18))],
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: _Waves()),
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

/// A frosted pill on the card: a small dot in the method's colour, then the
/// text, such as "UPI ₹2,140". Also used for Today's amount. Small, so
/// UPI, Card and Cash fit on one line, as in the mockup.

class LoopdOceanPill extends StatelessWidget {
  const LoopdOceanPill({required this.text, required this.dot, super.key});

  final String text;
  final Color dot;

  /// The space between pills.
  static const gap = 6.0;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0x5908334A),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: const Color(0x2EFFFFFF)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LoopdType.caption.copyWith(color: LoopdOceanCard.white, fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

/// The three waves along the bottom, each rolling at its own pace. They
/// stand still with reduced motion.
class _Waves extends StatefulWidget {
  const _Waves();

  @override
  State<_Waves> createState() => _WavesState();
}

class _WavesState extends State<_Waves> with SingleTickerProviderStateMixin {
  // One slow clock; each wave turns it into its own roll.
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 36));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LoopdMotion.of(context).reduced || !LoopdOceanCard.animate) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(child: CustomPaint(painter: _WavesPainter(_clock))),
  );
}

class _WavesPainter extends CustomPainter {
  _WavesPainter(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  // Height of the band from the bottom, the wave's height, how many times
  // it rolls past in one turn of the clock, and its colour.
  static const _layers = [
    (0.56, 8.0, 1, Color(0x12FFFFFF)),
    (0.42, 12.0, 2, Color(0x14FFFFFF)),
    (0.30, 7.0, 3, Color(0x4D082F49)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, (band, height, laps, colour)) in _layers.indexed) {
      final shift = clock.value * laps * 2 * math.pi;
      final top = size.height * (1 - band);
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 4) {
        final y = top + math.sin(x / size.width * 2 * math.pi * 1.5 + shift + i) * height;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = colour);
    }
  }

  @override
  bool shouldRepaint(_WavesPainter old) => old.clock != clock;
}
