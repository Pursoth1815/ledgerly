import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../loopd_colors.dart';
import '../loopd_motion.dart';
import '../loopd_spacing.dart';

/// A card or a list's row that is thrown away with a slide (owner, 28 Dec
/// 2026): it follows the finger and tilts, the side of the screen it goes to
/// lights up (29l), and past a third of its width, or with a flick, it flies off and
/// its action runs. Let go sooner, it comes back.
///
/// The action says whether it worked; when it did not, the card comes back.
class LoopdThrow extends StatefulWidget {
  const LoopdThrow({required this.child, this.onLeft, this.onRight, this.onOpen, this.onMove, super.key})
    : _isRow = false,
      _onSurface = false;

  /// A row of a list: thrown to the left only, to delete it, and the list
  /// closes up after it. Give it a key of its own, so the row that takes its
  /// place is not the one thrown.
  ///
  /// [onSurface] is for a row with no background of its own: it gets one
  /// while it moves.
  const LoopdThrow.row({required this.child, required this.onLeft, this._onSurface = false, super.key})
    : onRight = null,
      onOpen = null,
      onMove = null,
      _isRow = true;

  final Widget child;
  final Future<bool> Function()? onLeft;
  final Future<bool> Function()? onRight;

  /// Without [onRight], a throw to the right comes back and opens the card
  /// instead: there is something to check first.
  final VoidCallback? onOpen;

  /// How far it is on its way: 0 in its place, 1 once letting go throws it to
  /// the right, -1 to the left.
  final ValueChanged<double>? onMove;
  final bool _isRow;
  final bool _onSurface;

  @override
  State<LoopdThrow> createState() => LoopdThrowState();
}

class LoopdThrowState extends State<LoopdThrow> with TickerProviderStateMixin {
  /// How far it is from its place, in pixels.
  late final _x = AnimationController.unbounded(vsync: this)..addListener(_moved);

  /// How much of a row's height is left: 1, then 0 once it is thrown.
  late final _height = AnimationController(vsync: this, value: 1);
  bool _thrown = false;

  /// The light at the screen's side, over everything else on it.
  final _light = OverlayPortalController();

  /// The part of its width that counts as a throw, and a flick's least speed
  /// and way.
  static const _far = 0.35;
  static const _flickSpeed = 700.0;
  static const _flickWay = 40.0;

  @override
  void dispose() {
    _x.dispose();
    _height.dispose();
    super.dispose();
  }

  bool _can({required bool right}) => right ? widget.onRight != null || widget.onOpen != null : widget.onLeft != null;

  /// See [LoopdThrow.onMove].
  double _way = 0;

  void _moved() {
    _way = (_x.value / (context.size!.width * _far)).clamp(-1, 1);
    if (_x.value == 0) {
      _light.hide();
    } else if (!_light.isShowing) {
      _light.show();
    }
    widget.onMove?.call(_way);
  }

  /// Moves it with the finger, also for a handle that moves with it.
  void drag(DragUpdateDetails details) {
    if (_thrown) return;
    final to = _x.value + details.primaryDelta!;
    _x.value = _can(right: to > 0) ? to : 0;
  }

  void release(DragEndDetails details) {
    if (_thrown) return;
    final (way, speed) = (_x.value, details.primaryVelocity ?? 0);
    final flicked = way.abs() > _flickWay && speed.abs() > _flickSpeed && speed.sign == way.sign;
    if (flicked || way.abs() > context.size!.width * _far) {
      throwOff(right: way > 0).ignore();
    } else {
      _back();
    }
  }

  /// Lets go of it with nothing done.
  void cancel() {
    if (!_thrown && _x.value != 0) _back();
  }

  void _back() => _x.animateTo(0, duration: LoopdMotion.of(context).emphasis, curve: Curves.easeOutBack).ignore();

  /// Throws it, as a slide does: for a button that does the same.
  Future<void> throwOff({required bool right}) async {
    if (_thrown || !_can(right: right)) return;
    final action = right ? widget.onRight : widget.onLeft;
    if (action == null) {
      _back();
      widget.onOpen!();
      return;
    }
    _thrown = true;
    final motion = LoopdMotion.of(context);
    final away = MediaQuery.sizeOf(context).width * 1.3;
    await _x.animateTo(right ? away : -away, duration: motion.standard, curve: Curves.easeIn);
    if (widget._isRow) await _height.animateTo(0, duration: motion.quick, curve: Curves.easeOut);
    var done = false;
    try {
      done = await action();
    } finally {
      if (mounted && !done) {
        _thrown = false;
        _height.value = 1;
        _back();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // A row is wide and low, so it turns less than a card.
    final turn = widget._isRow ? 0.0006 : 0.0016;
    final moving = AnimatedBuilder(
      animation: Listenable.merge([_x, _height]),
      builder: (context, child) {
        final x = _x.value;
        return Align(
          alignment: Alignment.topCenter,
          heightFactor: _height.value,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.translationValues(x, -x.abs() * 0.07, 0)
              ..rotateZ((x * turn).clamp(-math.pi / 7.5, math.pi / 7.5)),
            child: widget._onSurface
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: x == 0 ? null : c.surface,
                      borderRadius: BorderRadius.circular(LoopdRadius.tile),
                    ),
                    child: child,
                  )
                : child,
          ),
        );
      },
      child: widget.child,
    );
    return Semantics(
      customSemanticsActions: widget._isRow
          ? {const CustomSemanticsAction(label: 'Delete'): () => unawaited(throwOff(right: false))}
          : null,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: drag,
        onHorizontalDragEnd: release,
        onHorizontalDragCancel: cancel,
        child: OverlayPortal(
          controller: _light,
          overlayLocation: OverlayChildLocation.rootOverlay,
          overlayChildBuilder: (context) => Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _x,
                builder: (context, _) => CustomPaint(
                  painter: _LightPainter(
                    x: _x.value,
                    way: _way.abs(),
                    colour: _x.value < 0
                        ? c.danger
                        : widget.onRight == null
                        ? c.review
                        : c.money,
                  ),
                ),
              ),
            ),
          ),
          child: moving,
        ),
      ),
    );
  }
}

/// A narrow band of light down the side of the screen the card goes to (29l,
/// owner, 28 Dec 2026). It grows with the slide and fades as the card leaves.
class _LightPainter extends CustomPainter {
  const _LightPainter({required this.x, required this.way, required this.colour});

  final double x;
  final double way;
  final Color colour;

  static const _wide = 72.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (x == 0) return;
    final gone = ((x.abs() / size.width - 0.5) / 0.7).clamp(0.0, 1.0);
    final strength = way * (1 - gone);
    final band = Rect.fromLTWH(x < 0 ? 0 : size.width - _wide, 0, _wide, size.height);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: x < 0 ? Alignment.centerLeft : Alignment.centerRight,
          end: x < 0 ? Alignment.centerRight : Alignment.centerLeft,
          // Brightest at the very edge, then a slow, even fade.
          stops: const [0, 0.25, 0.5, 0.75, 1],
          colors: [
            for (final part in const [1.0, 0.78, 0.5, 0.2, 0.0]) colour.withValues(alpha: part * strength),
          ],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(_LightPainter old) => old.x != x || old.way != way || old.colour != colour;
}
