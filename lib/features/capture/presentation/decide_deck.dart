import 'dart:async';
import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_typography.dart';

/// Decide for me's cards (mockup 34, card 3): the choices are dealt as they
/// are typed. [pick] turns them face down, shuffles them, and the picked one
/// rises face up. With animations off on the phone, the answer shows at once.
class DecideDeck extends StatefulWidget {
  const DecideDeck({required this.choices, required this.picked, super.key});

  static const height = 264.0;

  /// Tests turn this off, or the light behind the answer never settles.
  static bool animate = true;

  final List<String> choices;

  /// The answer on show, or null before the first pick.
  final int? picked;

  @override
  State<DecideDeck> createState() => DecideDeckState();
}

class DecideDeckState extends State<DecideDeck> with TickerProviderStateMixin {
  static const _card = Size(114, 156);

  /// From the middle to the outer cards, on the drawing's 350 wide deck. A
  /// narrower phone brings them closer.
  static const _reach = 112.0;
  static const _deckWidth = 350.0;
  static const _pile = _Pose();
  static const _below = _Pose(dy: 210, opacity: 0);

  /// The parts of a pick: the cards gather, shuffle, and the answer rises.
  static const _gathered = 0.18;
  static const _shuffled = 0.68;

  late final _move = AnimationController(vsync: this);
  late final _pick = AnimationController(vsync: this);

  /// The light behind the answer breathes.
  late final _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  /// Where the cards come from, and where they lie.
  List<_Pose> _from = [];
  List<_Pose> _to = [];

  /// The answer being picked, while [_pick] runs.
  int? _next;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_to.isEmpty) _lay();
  }

  @override
  void didUpdateWidget(DecideDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Typed on: the cards make room, or come back from an answer. A new name
    // alone doesn't move them.
    if (oldWidget.choices.length != widget.choices.length ||
        (oldWidget.picked != null && widget.picked == null) ||
        (_next != null && !listEquals(oldWidget.choices, widget.choices))) {
      _lay();
    }
  }

  @override
  void dispose() {
    _move.dispose();
    _pick.dispose();
    _breath.dispose();
    super.dispose();
  }

  /// Fans the cards out, new ones from below.
  void _lay() {
    final now = [for (var i = 0; i < _to.length; i++) _poseOf(i).$1];
    _next = null;
    _pick.stop();
    _breath.reset();
    final count = widget.choices.length;
    final gap = min(_reach, 2 * _reach / max(1, count - 1));
    _from = [for (var i = 0; i < count; i++) i < now.length ? now[i] : _below];
    _to = [
      for (var i = 0; i < count; i++)
        if (i - (count - 1) / 2 case final place)
          _Pose(dx: place * gap, dy: 12 * min(1, place.abs()), angle: place * gap / _reach * 0.157),
    ];
    _move.duration = LoopdMotion.of(context).reduced ? Duration.zero : Duration(milliseconds: 420 + 70 * count);
    unawaited(_move.forward(from: 0));
  }

  /// Shows [index] as the answer, and completes once it has landed. False if
  /// the line changed meanwhile.
  Future<bool> pick(int index) async {
    final again = widget.picked != null;
    _from = [for (var i = 0; i < _to.length; i++) _poseOf(i).$1];
    _move.stop();
    setState(() => _next = index);
    _pick.duration = LoopdMotion.of(context).reduced ? Duration.zero : Duration(milliseconds: again ? 1500 : 2100);
    await _pick.forward(from: 0).orCancel.then((_) {}, onError: (_) {});
    if (!mounted || _next != index) return false;
    setState(() {
      _to = [for (var i = 0; i < _to.length; i++) _answerPose(i, index)];
      _from = _to;
      _next = null;
    });
    if (DecideDeck.animate && !LoopdMotion.of(context).reduced) unawaited(_breath.repeat(reverse: true));
    HapticFeedback.mediumImpact().ignore();
    return true;
  }

  /// The answer in front with a card half hidden on each side. Any more
  /// would be names on top of names, so they fade away.
  _Pose _answerPose(int i, int answer) {
    if (i == answer) return const _Pose(dy: -4, scale: 1.28, z: 100);
    final place = i < answer ? i : i - 1;
    final side = place.isEven ? -1.0 : 1.0;
    return _Pose(dx: side * _reach, dy: 30, angle: side * 0.26, scale: 0.8, opacity: place < 2 ? 0.42 : 0);
  }

  /// Where card [i] is now, and how far it is turned: 0 face up, 1 face down.
  (_Pose, double) _poseOf(int i) {
    final next = _next;
    if (next == null) {
      final count = _to.length;
      // One after another.
      final start = _from[i].dy == _below.dy ? 0.35 * i / count : 0.0;
      final t = ((_move.value - start) / (1 - 0.35)).clamp(0.0, 1.0);
      return (_Pose.lerp(_from[i], _to[i], const Cubic(0.2, 1.2, 0.4, 1).transform(t)), 0);
    }
    final t = _pick.value;
    if (t < _gathered) {
      final part = Curves.easeInOut.transform(t / _gathered);
      return (_Pose.lerp(_from[i], _pile, part), part);
    }
    if (t < _shuffled) {
      // They circle each other, in front and behind in turn.
      final part = (t - _gathered) / (_shuffled - _gathered);
      final turn = 2 * pi * (1.75 * Curves.easeInOut.transform(part) + i / _to.length);
      final reach = sqrt(sin(pi * part));
      return (
        _Pose(
          dx: 98 * reach * sin(turn),
          dy: -6 * reach * cos(turn),
          angle: 0.23 * reach * sin(turn),
          scale: 1 + 0.05 * reach * cos(turn),
          z: cos(turn),
        ),
        1,
      );
    }
    final part = (t - _shuffled) / (1 - _shuffled);
    final rise = i == next ? const Cubic(0.2, 1.4, 0.4, 1) : Curves.easeOutCubic;
    return (
      _Pose.lerp(_pile, _answerPose(i, next), rise.transform(part)),
      1 - Curves.easeInOut.transform((part / 0.6).clamp(0, 1)),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: switch (_next == null ? widget.picked : null) {
      final picked? => 'Loopd picked ${widget.choices[picked]}',
      null => widget.choices.join(', '),
    },
    excludeSemantics: true,
    child: SizedBox(
      height: DecideDeck.height,
      child: LayoutBuilder(
        builder: (context, box) => AnimatedBuilder(
          animation: Listenable.merge([_move, _pick, _breath]),
          builder: (context, _) => _cards(context, min(1, box.maxWidth / _deckWidth)),
        ),
      ),
    ),
  );

  Widget _cards(BuildContext context, double squeeze) {
    final poses = [for (var i = 0; i < widget.choices.length; i++) (i, _poseOf(i))]
      // Equal ones keep their order.
      ..sort((a, b) => a.$2.$1.z != b.$2.$1.z ? a.$2.$1.z.compareTo(b.$2.$1.z) : a.$1.compareTo(b.$1));
    // How far the answer has landed; the light stays once it has.
    final landed = _next == null
        ? (widget.picked == null ? 0.0 : 1.0)
        : ((_pick.value - _shuffled) / (1 - _shuffled)).clamp(0.0, 1.0);
    // Again: the last answer's light goes out as the cards gather.
    final leaving = widget.picked != null && _next != null ? max(0.0, 1 - _pick.value / _gathered) : 0.0;
    return CustomPaint(
      painter: _LightPainter(context.colors.parking, landed, max(landed, leaving), _breath.value),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          for (final (i, (pose, turned)) in poses)
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..translateByDouble(pose.dx * squeeze, pose.dy, 0, 1)
                ..rotateZ(pose.angle)
                ..scaleByDouble(pose.scale, pose.scale, 1, 1)
                ..rotateY(pi * turned),
              child: Opacity(
                opacity: pose.opacity.clamp(0, 1),
                child: SizedBox.fromSize(
                  size: _card,
                  child: turned > 0.5
                      // Seen from behind, so it is turned round again.
                      ? Transform.flip(flipX: true, child: const _CardFace.back())
                      : _CardFace(
                          name: widget.choices[i],
                          light: _lights[i % _lights.length],
                          shine: i == _next ? landed : 0,
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Each card's light, in turn.
  static const _lights = [
    Color(0xFFFF9F6E),
    Color(0xFFE58CFF),
    Color(0xFF7DB8FF),
    Color(0xFF5EEAB5),
    Color(0xFFFFD866),
    Color(0xFFFF8FA8),
  ];
}

/// Where a card lies, from the middle of the deck.
@immutable
class _Pose {
  const _Pose({this.dx = 0, this.dy = 0, this.angle = 0, this.scale = 1, this.opacity = 1, this.z = 0});

  final double dx;
  final double dy;
  final double angle;
  final double scale;
  final double opacity;

  /// Higher is in front.
  final double z;

  static _Pose lerp(_Pose a, _Pose b, double t) => _Pose(
    dx: lerpDouble(a.dx, b.dx, t)!,
    dy: lerpDouble(a.dy, b.dy, t)!,
    angle: lerpDouble(a.angle, b.angle, t)!,
    scale: lerpDouble(a.scale, b.scale, t)!,
    opacity: lerpDouble(a.opacity, b.opacity, t)!,
    z: lerpDouble(a.z, b.z, t)!,
  );
}

/// A dark card lit from below, the same in both themes, like the parked card.
class _CardFace extends StatelessWidget {
  const _CardFace({required String this.name, required this.light, required this.shine});

  /// Face down: a question mark.
  const _CardFace.back() : name = null, light = const Color(0xFF7E3FA8), shine = 0;

  final String? name;
  final Color light;

  /// How far a band of light has crossed the card, 0 to 1: none at the ends.
  final double shine;

  static const _dark = Color(0xFF1C2030);

  @override
  Widget build(BuildContext context) {
    final name = this.name;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x610A0814), blurRadius: 28, offset: Offset(0, 14))],
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.alphaBlend(const Color(0x29FFFFFF), _dark), light],
        ),
      ),
      child: Container(
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.all(10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: RadialGradient(
            center: Alignment.bottomCenter,
            radius: 0.8,
            colors: [Color.lerp(_dark, light, 0.8)!, _dark],
          ),
        ),
        foregroundDecoration: shine == 0 || shine == 1
            ? null
            : BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment(4 * shine - 3, -0.3),
                  end: Alignment(4 * shine - 1, 0.3),
                  colors: const [Color(0x00FFFFFF), Color(0x73FFFFFF), Color(0x00FFFFFF)],
                ),
              ),
        child: name == null
            ? Text(
                '?',
                textScaler: TextScaler.noScaling,
                style: LoopdType.title.copyWith(fontSize: 46, height: 1, color: const Color(0xFFF0ABFC)),
              )
            : _Name(name),
      ),
    );
  }
}

/// A choice on its card: smaller for a long word or many of them, so it is
/// never cut.
class _Name extends StatelessWidget {
  const _Name(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final longest = name.split(RegExp(r'\s+')).map((word) => word.length).reduce(max);
    final size = min(MediaQuery.textScalerOf(context).scale(21), 142 / longest);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 90,
        child: Text(
          name,
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: LoopdType.title.copyWith(fontSize: size, height: 1.2, color: const Color(0xFFFFFFFF)),
        ),
      ),
    );
  }
}

/// The light behind the answer: a glow that stays, and a ring and rays that
/// open as it lands.
class _LightPainter extends CustomPainter {
  const _LightPainter(this.color, this.landed, this.glow, this.breath);

  final Color color;

  /// 0 before the answer, 1 once it has landed.
  final double landed;

  /// How bright the glow is.
  final double glow;

  /// 0 to 1 and back, while the answer shows.
  final double breath;

  @override
  void paint(Canvas canvas, Size size) {
    if (glow == 0) return;
    final centre = size.center(Offset.zero);
    final around = Rect.fromCenter(center: centre, width: 300 + 16 * breath, height: 240 + 12 * breath);
    canvas.drawOval(
      around,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: (0.42 - 0.08 * breath) * glow),
            color.withValues(alpha: 0),
          ],
        ).createShader(around),
    );
    if (landed == 0 || landed == 1) return;
    final fade = sin(pi * landed);
    canvas.drawCircle(
      centre,
      50 + 105 * Curves.easeOut.transform(landed),
      Paint()
        ..color = color.withValues(alpha: 0.9 * fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final rays = Paint()
      ..color = color.withValues(alpha: fade)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final near = 70 + 70 * Curves.easeOut.transform(landed);
    for (var i = 0; i < 12; i++) {
      final way = Offset.fromDirection(i * pi / 6);
      canvas.drawLine(centre + way * near, centre + way * (near + 26 * fade), rays);
    }
  }

  @override
  bool shouldRepaint(_LightPainter oldDelegate) =>
      oldDelegate.landed != landed ||
      oldDelegate.glow != glow ||
      oldDelegate.breath != breath ||
      oldDelegate.color != color;
}
