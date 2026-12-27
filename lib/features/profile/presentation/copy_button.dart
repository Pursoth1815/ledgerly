import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';

/// The round Copy button of Profile (28). Once [copied], the copy icon
/// shrinks away, green fills the button from its middle and a tick draws
/// itself with a small pop; then it goes back (owner, 27 Dec 2026).
class CopyButton extends StatefulWidget {
  const CopyButton({required this.answer, required this.copied, required this.onTap, super.key});

  /// What it copies, such as Phone.
  final String answer;
  final bool copied;
  final VoidCallback onTap;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, value: widget.copied ? 1 : 0);

  static const _leave = Interval(0, 0.35, curve: Curves.easeIn);
  static const _fill = Interval(0.1, 0.6, curve: Curves.easeOutCubic);
  static const _draw = Interval(0.38, 0.9, curve: Curves.easeOutCubic);
  static const _pop = Interval(0.3, 1);

  @override
  void didUpdateWidget(CopyButton old) {
    super.didUpdateWidget(old);
    if (old.copied == widget.copied) return;
    if (LoopdMotion.of(context).reduced) {
      _turn.value = widget.copied ? 1 : 0;
    } else if (widget.copied) {
      _turn.animateTo(1, duration: const Duration(milliseconds: 480));
    } else {
      _turn.animateBack(0, duration: const Duration(milliseconds: 260));
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      liveRegion: widget.copied,
      child: LoopdPressable(
        onTap: widget.onTap,
        label: widget.copied ? '${widget.answer} copied' : 'Copy ${widget.answer}',
        pressedScale: 0.88,
        child: AnimatedBuilder(
          animation: _turn,
          builder: (context, _) {
            final t = _turn.value;
            final gone = _leave.transform(t);
            // Out and back to its own size: 8% at the most.
            final rise = _pop.transform(t);
            final pop = widget.copied ? 1 + 0.32 * rise * (1 - rise) : 1.0;
            return Transform.scale(
              scale: pop,
              child: CustomPaint(
                painter: _TickPainter(
                  ground: c.surface,
                  fill: c.moneyTint,
                  tick: c.money,
                  filled: _fill.transform(t),
                  drawn: _draw.transform(t),
                ),
                child: SizedBox.square(
                  dimension: LoopdSize.minTouch,
                  child: Opacity(
                    opacity: 1 - gone,
                    child: Transform.scale(
                      scale: 1 - 0.5 * gone,
                      child: Icon(Icons.copy_rounded, size: 20, color: c.textPrimary),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter({
    required this.ground,
    required this.fill,
    required this.tick,
    required this.filled,
    required this.drawn,
  });

  final Color ground;
  final Color fill;
  final Color tick;

  /// How far the green has spread, and how much of the tick is drawn: 0 to 1.
  final double filled;
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(middle, radius, Paint()..color = ground);
    if (filled > 0) canvas.drawCircle(middle, radius * filled, Paint()..color = fill);
    if (drawn == 0) return;
    // The mockup's tick, on its 24 px grid.
    final path = Path()
      ..moveTo(middle.dx - 6.5, middle.dy + 0.5)
      ..relativeLineTo(4.5, 4.5)
      ..relativeLineTo(9, -9);
    final PathMetric line = path.computeMetrics().single;
    canvas.drawPath(
      line.extractPath(0, line.length * drawn),
      Paint()
        ..color = tick
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.filled != filled || old.drawn != drawn || old.ground != ground || old.fill != fill || old.tick != tick;
}
