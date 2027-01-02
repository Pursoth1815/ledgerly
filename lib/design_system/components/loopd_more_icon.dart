import 'package:flutter/widgets.dart';

import '../loopd_colors.dart';
import '../svg_path.dart';

/// The More button's icon (mockup 46a): two sheets, as More lies behind
/// Today. The front one is solid and the back one is green.
class LoopdMoreIcon extends StatelessWidget {
  const LoopdMoreIcon({this.size = 23, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      size: Size.square(size),
      painter: _LayersPainter(front: c.textPrimary, back: c.money),
    );
  }
}

/// Draws the mockup's 24 by 24 icon at any size.
class _LayersPainter extends CustomPainter {
  const _LayersPainter({required this.front, required this.back});

  final Color front;
  final Color back;

  static final _front = parseSvgPath(
    'M11 3.9a2 2 0 0 1 2 0l7.2 4.1a1.3 1.3 0 0 1 0 2.3L13 14.4a2 2 0 0 1-2 0l-7.2-4.1a1.3 1.3 0 0 1 0-2.3z',
  );
  static final _back = parseSvgPath('M4.1 15.2l6.9 3.9a2 2 0 0 0 2 0l6.9-3.9');

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24, size.height / 24)
      ..drawPath(
        _back,
        Paint()
          ..color = back
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(_front, Paint()..color = front)
      ..restore();
  }

  @override
  bool shouldRepaint(_LayersPainter old) => old.front != front || old.back != back;
}
