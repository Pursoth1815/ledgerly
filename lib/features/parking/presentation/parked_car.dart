import 'package:flutter/widgets.dart';

import '../../../design_system/svg_path.dart';

/// The card's car, seen from above with its nose to the right, from the
/// mockup's own paths (33d). Its colours are the same in both themes, like
/// the card's.
class ParkedCar extends StatelessWidget {
  const ParkedCar({required this.width, super.key});

  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(width, width * 44 / 84), painter: const _CarPainter());
}

class _CarPainter extends CustomPainter {
  const _CarPainter();

  static final _mirrors = parseSvgPath('M50 3.5l4-2.5 3 3.5M50 40.5l4 2.5 3-3.5');
  static final _body = parseSvgPath('M14 4h48c12 0 18 7 18 18s-6 18-18 18H14C7 40 4 33 4 22S7 4 14 4z');
  static final _roof = parseSvgPath('M29 14h16c1.3 5 1.3 11 0 16H29c-1.3-5-1.3-11 0-16z');
  static final _glass = parseSvgPath(
    'M55 9c5 3 7 7 7 13s-2 10-7 13l-8-4c1.5-6 1.5-12 0-18z'
    'M20 10l7 4c-1.5 5-1.5 11 0 16l-7 4c-3-3-4-7-4-12s1-9 4-12z'
    'M24 8.5h27l-5 3.5H30zM24 35.5h27l-5-3.5H30z',
  );
  static final _headlights = parseSvgPath('M73 8.5c3 2 5 5 5.5 8.5l-5-1.5zM73 35.5c3-2 5-5 5.5-8.5l-5 1.5z');
  static final _tailLights = parseSvgPath('M5.5 12l3-1v7H5zM5.5 32l3 1v-7H5z');

  static Paint _shaded(Path path, List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(path.getBounds());

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 84)
      ..drawOval(
        Rect.fromCenter(center: const Offset(41, 24), width: 74, height: 30),
        Paint()
          ..color = const Color(0x59000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(_mirrors, Paint()..color = const Color(0xFFC97BDB))
      ..drawPath(
        _mirrors,
        Paint()
          ..color = const Color(0xFFC97BDB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(_body, _shaded(_body, const [Color(0xFFFAD4FF), Color(0xFFF0ABFC), Color(0xFFC97BDB)]))
      ..drawPath(_glass, Paint()..color = const Color(0xFF2A0F33))
      ..drawPath(_roof, _shaded(_roof, const [Color(0xFFFCE4FF), Color(0xFFE29AF0)]))
      ..drawPath(_headlights, Paint()..color = const Color(0xFFFFF9DF))
      ..drawPath(_tailLights, Paint()..color = const Color(0xFFFF7B7B));
  }

  @override
  bool shouldRepaint(_CarPainter old) => false;
}
