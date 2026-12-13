import 'package:flutter/widgets.dart';

import '../loopd_colors.dart';
import '../loopd_motion.dart';

/// A thin light in Loopd's module colours round the edges of the screen, its
/// colours flowing round, while Loopd fetches something the owner is waiting
/// for (owner, 12 Dec 2026: on Today, while new payments are fetched from the
/// bank emails, in place of a shimmer). The top and bottom edges are bright,
/// the left and right ones lighter (owner, 13 Dec 2026, after a first try at
/// the bottom edge only). It fades in when [on] and out when done.
///
/// It takes no taps. With the phone's animations turned off, or in tests,
/// the colours stand still.
class LoopdEdgeGlow extends StatefulWidget {
  const LoopdEdgeGlow({required this.on, this.label = 'Checking for new payments', super.key});

  final bool on;

  /// Read by screen readers while it shows.
  final String label;

  /// Off in tests (`test/flutter_test_config.dart`), so `pumpAndSettle` is
  /// not kept waiting by the endless turn.
  static bool animate = true;

  /// The colours move one full width across in this time.
  static const period = Duration(milliseconds: 2600);

  /// How far the soft light reaches in from the top and bottom edges.
  static const depth = 22.0;

  /// How bright the left and right edges are, next to the top and bottom.
  static const sideStrength = 0.4;

  @override
  State<LoopdEdgeGlow> createState() => _LoopdEdgeGlowState();
}

class _LoopdEdgeGlowState extends State<LoopdEdgeGlow> with TickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: LoopdEdgeGlow.period);
  late final _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: widget.on ? 1 : 0,
  );

  bool get _still => !LoopdEdgeGlow.animate || LoopdMotion.of(context).reduced;

  @override
  void initState() {
    super.initState();
    // Gone from the screen: the colours stop turning.
    _fade.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) _turn.stop();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LoopdEdgeGlow old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) {
      if (widget.on) {
        _fade.forward();
      } else {
        _fade.reverse();
      }
    }
    _sync();
  }

  /// Turns only while it shows, and the phone allows motion.
  void _sync() {
    if (widget.on && !_still) {
      if (!_turn.isAnimating) _turn.repeat();
    } else if (widget.on) {
      _turn.stop();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colours = [c.money, c.cash, c.travel, c.creditCard, c.notes, c.lending];
    return IgnorePointer(
      child: Semantics(
        liveRegion: widget.on,
        label: widget.on ? widget.label : null,
        child: AnimatedBuilder(
          animation: Listenable.merge([_turn, _fade]),
          builder: (context, _) => _fade.value == 0
              ? const SizedBox.expand()
              : Opacity(
                  opacity: _fade.value,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _GlowPainter(colours: colours, turn: _turn.value),
                  ),
                ),
        ),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.colours, required this.turn});

  final List<Color> colours;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final width = size.width;
    final height = size.height;
    const depth = LoopdEdgeGlow.depth;
    // The colours repeat every screen width (or height) and slide one a
    // period, so each edge moves without a seam: right along the top, down
    // the right, left along the bottom and up the left, as if round the
    // screen.
    Shader across(double sign) => LinearGradient(
      colors: [...colours, colours.first],
      tileMode: TileMode.repeated,
      transform: _Slide(sign * turn * width, 0),
    ).createShader(Rect.fromLTWH(0, 0, width, depth));
    Shader down(double sign) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [...colours, colours.first],
      tileMode: TileMode.repeated,
      transform: _Slide(0, sign * turn * height),
    ).createShader(Rect.fromLTWH(0, 0, depth, height));
    final full = Offset.zero & size;
    // The sides first and lighter, so the corners show the top and bottom.
    canvas.saveLayer(full, Paint()..color = const Color.fromRGBO(0, 0, 0, LoopdEdgeGlow.sideStrength));
    _edge(canvas, down(-1), glow: Rect.fromLTWH(-depth / 2, 0, depth, height), line: Rect.fromLTWH(0, 0, 3, height));
    _edge(
      canvas,
      down(1),
      glow: Rect.fromLTWH(width - depth / 2, 0, depth, height),
      line: Rect.fromLTWH(width - 3, 0, 3, height),
    );
    canvas.restore();
    _edge(canvas, across(1), glow: Rect.fromLTWH(0, -depth / 2, width, depth), line: Rect.fromLTWH(0, 0, width, 3));
    _edge(
      canvas,
      across(-1),
      glow: Rect.fromLTWH(0, height - depth / 2, width, depth),
      line: Rect.fromLTWH(0, height - 3, width, 3),
    );
  }

  /// A soft glow over one edge, a little see-through, then its line.
  static void _edge(Canvas canvas, Shader shader, {required Rect glow, required Rect line}) {
    canvas
      ..saveLayer(glow.inflate(glow.shortestSide), Paint()..color = const Color.fromRGBO(0, 0, 0, 0.55))
      ..drawRect(
        glow,
        Paint()
          ..shader = shader
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..restore()
      ..drawRect(line, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.turn != turn || old.colours != colours;
}

/// Moves a gradient by [dx] and [dy].
class _Slide extends GradientTransform {
  const _Slide(this.dx, this.dy);

  final double dx;
  final double dy;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(dx, dy, 0);
}
