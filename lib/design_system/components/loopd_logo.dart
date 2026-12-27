import 'package:flutter/widgets.dart';

import '../svg_path.dart';

/// Loopd's logo (mockup `LogoOptions.dc.html`; owner, 30 Nov 2026): one line
/// that loops into a handwritten l and ends in a green dot, on a blue tile.
/// It is the same in both themes.
class LoopdLogo extends StatelessWidget {
  const LoopdLogo({this.size = 104, super.key});

  final double size;

  /// The tile's blue, the same in both themes. White text is clear on it.
  static const blue = Color(0xFF3B5BDB);

  /// The line that loops into an l, on the 96 by 96 tile.
  static final line = parseSvgPath('M19 59C39 58 63 43 63 27C63 14 47 13 44 28C41 45 40 73 56 73C63 73 68 69 71 64');

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Loopd logo',
    child: CustomPaint(size: Size.square(size), painter: const _LogoPainter()),
  );
}

/// Draws the mockup's 96 by 96 logo at any size.
class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 96, size.height / 96)
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 96, 96), const Radius.circular(29)),
        Paint()..color = LoopdLogo.blue,
      )
      ..drawPath(
        LoopdLogo.line,
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(const Offset(75, 51), 5.5, Paint()..color = const Color(0xFF34D399))
      ..restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
