import 'package:flutter/material.dart';

/// The gold chip of a payment card, with its contact lines (owner, 7 Dec
/// 2026: a plain gold square did not read as a chip). One chip for every
/// card Loopd draws, at any [width] (owner, 13 Dec 2026): Today's and
/// Money's dark card, the wallet, Today's bill, the Add card preview and the
/// small cards beside a payment.
class LoopdCardChip extends StatelessWidget {
  const LoopdCardChip({this.width = 38, super.key});

  /// 38 on a full card; the height follows, as on a real chip.
  final double width;

  static const _ratio = 28 / 38;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(width, width * _ratio), painter: const _ChipPainter()),
  );
}

class _ChipPainter extends CustomPainter {
  const _ChipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Drawn for 38 wide; smaller chips keep the same look.
    final scale = w / 38;
    final body = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(6 * scale));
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
      ..strokeWidth = scale.clamp(0.5, 1);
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
    final pad = RRect.fromRectAndRadius(Rect.fromLTRB(left, h * 0.3, right, h * 0.7), Radius.circular(3 * scale));
    canvas
      ..drawRRect(pad, Paint()..color = const Color(0xFFD9B65E))
      ..drawRRect(pad, line)
      ..drawRRect(body.deflate(0.5), line..color = const Color(0x66FFF3C4));
  }

  @override
  bool shouldRepaint(_ChipPainter oldDelegate) => false;
}

/// The tap-to-pay waves of a payment card: grey on the dark card, white on
/// a bank's colour.
class LoopdContactless extends StatelessWidget {
  const LoopdContactless({this.size = 26, this.colour = grey, super.key});

  final double size;
  final Color colour;

  /// The dark card's grey.
  static const grey = Color(0xFFB6BCC9);

  /// On a card in a bank's colour.
  static const white = Color(0xD9FFFFFF);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _ContactlessPainter(colour)),
  );
}

class _ContactlessPainter extends CustomPainter {
  const _ContactlessPainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final wave = Paint()
      ..color = colour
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
  bool shouldRepaint(_ContactlessPainter oldDelegate) => oldDelegate.colour != colour;
}

/// The chip with the tap-to-pay waves just right of it, as on the wallet's
/// cards and Today's bill (owner, 13 Dec 2026).
class LoopdChipAndWaves extends StatelessWidget {
  const LoopdChipAndWaves({this.wavesColour = LoopdContactless.white, super.key});

  final Color wavesColour;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const LoopdCardChip(),
      const SizedBox(width: 8),
      LoopdContactless(colour: wavesColour),
    ],
  );
}
