import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';

/// Loads a fragment shader once; until then [drawn] is null and its painter
/// draws a plain stand-in.
class _Shader extends ChangeNotifier {
  _Shader(this._asset);

  final String _asset;
  FragmentShader? drawn;
  bool _asked = false;

  void load() {
    if (_asked) return;
    _asked = true;
    unawaited(
      FragmentProgram.fromAsset(_asset).then((program) {
        drawn = program.fragmentShader();
        notifyListeners();
      }),
    );
  }
}

/// The mic's orb of moving glass and the light the listening screen rises
/// in (canvas group 42; owner, 1 Jan 2027).
abstract final class LoopdVoiceArt {
  static final _orb = _Shader('shaders/voice_orb.frag');
  static final _light = _Shader('shaders/voice_light.frag');

  static const cool = Color(0xFF4262FF);

  /// Its light falls this many times as far as the glass.
  static const reach = 1.7;

  /// Whether the light moves by itself. Off in tests, which would otherwise
  /// wait for it for ever.
  static bool animate = true;
}

/// The orb: [time] moves the glass, and [level], 0 to 1, lights it up. The
/// glass fills this widget, and its light falls around it.
class LoopdVoiceOrb extends StatelessWidget {
  const LoopdVoiceOrb({required this.time, this.level = 0.15, super.key});

  final Animation<double> time;
  final double level;

  @override
  Widget build(BuildContext context) {
    LoopdVoiceArt._orb.load();
    return CustomPaint(
      painter: VoiceOrbPainter(time: time, level: level),
    );
  }
}

class VoiceOrbPainter extends CustomPainter {
  VoiceOrbPainter({required this.time, required this.level})
    : super(repaint: Listenable.merge([time, LoopdVoiceArt._orb]));

  final Animation<double> time;
  final double level;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size.center(Offset.zero), size.width / 2, time.value, level);

  static void draw(Canvas canvas, Offset centre, double radius, double time, double level) {
    final shader = LoopdVoiceArt._orb.drawn;
    if (shader == null) {
      canvas.drawCircle(centre, radius, Paint()..color = const Color(0xFF1A2050));
      return;
    }
    final side = radius * 2 * LoopdVoiceArt.reach;
    shader
      ..setFloat(0, side)
      ..setFloat(1, side)
      ..setFloat(2, time)
      ..setFloat(3, level);
    canvas
      ..save()
      ..translate(centre.dx - side / 2, centre.dy - side / 2)
      ..drawRect(Offset.zero & Size.square(side), Paint()..shader = shader)
      ..restore();
  }

  @override
  bool shouldRepaint(VoiceOrbPainter old) => old.time != time || old.level != level;
}

/// What the listening screen's light looks like now.
typedef VoiceLight = ({
  /// Seconds, which move it.
  double time,

  /// How loud it is, 0 to 1.
  double level,

  /// 0 the orb in the bar, 1 the open line.
  double open,
  Color tint,
});

/// The orb at [from] lifts to [line], flattens and opens into the light, as
/// [VoiceLight.open] goes from 0 to 1.
class VoiceLightPainter extends CustomPainter {
  VoiceLightPainter({required this.light, required this.from, required this.line})
    : super(repaint: Listenable.merge([light, LoopdVoiceArt._light, LoopdVoiceArt._orb])) {
    LoopdVoiceArt._light.load();
    LoopdVoiceArt._orb.load();
  }

  final ValueNotifier<VoiceLight> light;

  /// The orb's place in the bar; null when it is not opened from there.
  final Rect? from;

  /// How far down the line is, in parts of the height.
  final double line;

  @override
  void paint(Canvas canvas, Size size) {
    final (:time, :level, open: o, :tint) = light.value;
    final y = size.height * line;
    final opening = Curves.easeInOutCubic.transform(((o - 0.42) / 0.58).clamp(0, 1));
    if (opening > 0) {
      if (LoopdVoiceArt._light.drawn case final shader?) {
        shader
          ..setFloat(0, size.width)
          ..setFloat(1, size.height)
          ..setFloat(2, time)
          ..setFloat(3, level)
          ..setFloat(4, y)
          ..setFloat(5, opening)
          ..setFloat(6, tint.r)
          ..setFloat(7, tint.g)
          ..setFloat(8, tint.b);
        canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
      } else {
        canvas.drawLine(
          Offset(0, y),
          Offset(size.width, y),
          Paint()
            ..color = tint
            ..strokeWidth = 2,
        );
      }
    }
    final from = this.from;
    if (from == null || opening >= 1) return;
    final lift = Curves.easeInOutCubic.transform((o / 0.55).clamp(0, 1));
    final centre = Offset.lerp(from.center, Offset(size.width / 2, y), lift)!;
    canvas
      ..saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - opening))
      ..translate(centre.dx, centre.dy)
      ..scale(1 + 2.6 * opening, 1 - 0.95 * opening);
    VoiceOrbPainter.draw(canvas, Offset.zero, from.width / 2 * (1 + 0.5 * lift), time, 0.3);
    canvas.restore();
  }

  @override
  bool shouldRepaint(VoiceLightPainter old) => old.light != light || old.from != from || old.line != line;
}
