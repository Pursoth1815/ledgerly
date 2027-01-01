import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/animation.dart' show Cubic;

import '../../design_system/svg_path.dart';

/// A festival's moving opening screen, drawn exactly as on the canvas: made
/// from the approved drawing by `tool/opening_scenes.py` (ADR 0027).
///
/// What stands still is recorded once, so a frame only moves the pieces.
class OpeningScene {
  OpeningScene.parse(String json) : _layers = _compile(jsonDecode(json) as List);

  /// The size it is drawn at; [paint] fills any phone with it.
  static const size = Size(390, 904);

  final List<_Layer> _layers;

  void paint(Canvas canvas, Size screen, double seconds) {
    final scale = math.max(screen.width / size.width, screen.height / size.height);
    canvas
      ..save()
      ..clipRect(Offset.zero & screen)
      ..translate((screen.width - size.width * scale) / 2, (screen.height - size.height * scale) / 2)
      ..scale(scale);
    for (final layer in _layers) {
      layer.paint(canvas, seconds, 1);
    }
    canvas.restore();
  }

  void dispose() {
    for (final layer in _layers) {
      layer.dispose();
    }
  }
}

/// One piece of a scene, or a group of them.
abstract class _Layer {
  void paint(Canvas canvas, double seconds, double opacity);

  /// What it covers; null when something in it moves.
  Rect? get bounds;

  /// How many shapes it holds.
  int get shapes;

  void dispose() {}
}

List<_Layer> _compile(List<Object?> nodes, {bool record = true}) {
  final out = <_Layer>[];
  final still = <_Layer>[];
  void flush() {
    if (still.isNotEmpty) out.add(_Still(List.of(still)));
    still.clear();
  }

  for (final node in nodes) {
    final layer = _layer(node! as Map<String, Object?>);
    if (record && layer.bounds != null) {
      still.add(layer);
    } else {
      flush();
      out.add(layer);
    }
  }
  flush();
  return out;
}

_Layer _layer(Map<String, Object?> node) {
  final motion = _Motion.read(node['a']);
  final matrix = node['m'] == null ? null : _doubles(node['m']!);
  final opacity = (node['o'] as num?)?.toDouble() ?? 1;
  final clip = node['c'] as Map<String, Object?>?;
  final _Layer inner;
  if (node['k'] case final List<Object?> kids) {
    // A few shapes fade one by one, which needs them unrecorded.
    final loose = _compile(kids, record: false);
    final few = (motion?.fades ?? false) && loose.fold(0, (sum, kid) => sum + kid.shapes) <= _Group.few;
    inner = _Group(few ? loose : _compile(kids));
  } else {
    inner = _Shape(node, motion);
  }
  if (motion == null && matrix == null && opacity == 1 && clip == null) return inner;
  return _Placed(
    inner,
    matrix: matrix == null ? null : _affine(matrix[0], matrix[1], matrix[2], matrix[3], matrix[4], matrix[5]),
    // The matrix places it, and its motion happens inside that place.
    motion: motion,
    opacity: opacity,
    clip: clip == null ? null : _outline(clip),
    clipMotion: clip == null ? null : _Motion.read(clip['a']),
  );
}

/// Shapes that never move, recorded once.
class _Still extends _Layer {
  _Still(List<_Layer> layers)
    : bounds = layers.map((l) => l.bounds!).reduce((a, b) => a.expandToInclude(b)),
      shapes = layers.fold(0, (sum, l) => sum + l.shapes) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final layer in layers) {
      layer.paint(canvas, 0, 1);
    }
    _picture = recorder.endRecording();
  }

  late final Picture _picture;

  @override
  final Rect bounds;

  @override
  final int shapes;

  @override
  void paint(Canvas canvas, double seconds, double opacity) =>
      _faded(canvas, bounds, opacity, () => canvas.drawPicture(_picture));

  @override
  void dispose() => _picture.dispose();
}

/// Draws through a layer of [opacity]; slow, so only where it is needed.
void _faded(Canvas canvas, Rect? bounds, double opacity, void Function() draw) {
  if (opacity >= 1) return draw();
  canvas.saveLayer(bounds, Paint()..color = Color.from(alpha: opacity, red: 0, green: 0, blue: 0));
  draw();
  canvas.restore();
}

class _Group extends _Layer {
  _Group(this.layers);

  /// Up to this many shapes are faded one by one instead of in a layer.
  static const few = 3;

  final List<_Layer> layers;

  @override
  late final Rect? bounds = layers.any((l) => l.bounds == null)
      ? null
      : layers.map((l) => l.bounds!).reduce((a, b) => a.expandToInclude(b));

  @override
  late final int shapes = layers.fold(0, (sum, l) => sum + l.shapes);

  @override
  void paint(Canvas canvas, double seconds, double opacity) {
    void draw(double opacity) {
      for (final layer in layers) {
        layer.paint(canvas, seconds, opacity);
      }
    }

    if (shapes <= few) return draw(opacity);
    _faded(canvas, bounds, opacity, () => draw(1));
  }

  @override
  void dispose() {
    for (final layer in layers) {
      layer.dispose();
    }
  }
}

/// A layer put in its place, moved, faded or cut to a shape.
class _Placed extends _Layer {
  _Placed(this.inner, {this.matrix, this.motion, this.opacity = 1, this.clip, this.clipMotion});

  final _Layer inner;
  final Float64List? matrix;
  final _Motion? motion;
  final double opacity;
  final Path? clip;
  final _Motion? clipMotion;

  @override
  late final Rect? bounds = _bounds();

  Rect? _bounds() {
    final inside = inner.bounds;
    if (motion != null || clipMotion != null || inside == null) return null;
    final cut = clip == null ? inside : inside.intersect(clip!.getBounds());
    return matrix == null ? cut : (Path()..addRect(cut)).transform(matrix!).getBounds();
  }

  @override
  int get shapes => inner.shapes;

  @override
  void paint(Canvas canvas, double seconds, double opacity) {
    final now = motion?.at(seconds);
    final alpha = opacity * this.opacity * (now?.opacity ?? 1);
    if (alpha <= 0) return;
    canvas.save();
    if (matrix case final matrix?) canvas.transform(matrix);
    if (now != null) canvas.transform(now.matrix);
    if (clip case final clip?) {
      canvas.clipPath(clipMotion == null ? clip : clip.transform(clipMotion!.at(seconds).matrix));
    }
    inner.paint(canvas, seconds, alpha);
    canvas.restore();
  }

  @override
  void dispose() => inner.dispose();
}

class _Shape extends _Layer {
  _Shape(Map<String, Object?> node, this._motion) {
    final dash = node['dash'] as List?;
    _path = dash == null ? _outline(node) : _dashed(_outline(node), _doubles(dash));
    final box = _path.getBounds();
    // Rectangles and circles have quicker ways to be drawn than a path.
    _rect = dash == null && node.containsKey('r') ? _rounded(_doubles(node['r']!)) : null;
    _oval = dash == null && node.containsKey('e') ? box : null;
    _fill = node.containsKey('f') ? _paint(node['f']!, box) : null;
    final width = (node['w'] as num?)?.toDouble() ?? 0;
    _stroke = node.containsKey('s')
        ? (_paint(node['s']!, box)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = node.containsKey('cap') ? StrokeCap.round : StrokeCap.butt
            ..strokeJoin = node.containsKey('join') ? StrokeJoin.round : StrokeJoin.miter)
        : null;
    bounds = box.inflate(width);
  }

  final _Motion? _motion;
  late final Path _path;
  late final RRect? _rect;
  late final Rect? _oval;
  late final Paint? _fill, _stroke;

  /// The line drawn so far, kept while it does not grow.
  Path? _drawn;
  double _drawnTo = -1;

  @override
  late final Rect bounds;

  @override
  int get shapes => 1;

  @override
  void paint(Canvas canvas, double seconds, double opacity) {
    var path = _path;
    if (_motion case final motion? when motion.draws) {
      final to = motion.at(seconds).drawn;
      if (to != _drawnTo) {
        _drawnTo = to;
        _drawn = Path();
        // Each part of the line is drawn at the same time, as in a browser.
        final metrics = _path.computeMetrics().toList();
        final length = metrics.fold(0.0, (sum, m) => sum + m.length) * to;
        for (final metric in metrics) {
          _drawn!.addPath(metric.extractPath(0, math.min(length, metric.length)), Offset.zero);
        }
      }
      path = _drawn!;
    }
    for (final paint in [?_fill, ?_stroke]) {
      final faded = opacity >= 1
          ? paint
          : (Paint.from(paint)..color = paint.color.withValues(alpha: paint.color.a * opacity));
      if (_rect case final rect?) {
        canvas.drawRRect(rect, faded);
      } else if (_oval case final oval?) {
        canvas.drawOval(oval, faded);
      } else {
        canvas.drawPath(path, faded);
      }
    }
  }
}

/// Where a moving piece is at one moment.
typedef _Pose = ({Float64List matrix, double opacity, double drawn});

/// A piece's movement, as the drawing's CSS animation.
class _Motion {
  _Motion._(this._seconds, this._frames, this._ease, this._ahead, this._back);

  static _Motion? read(Object? data) {
    if (data == null) return null;
    final node = data as Map<String, Object?>;
    final ease = node['e'] == null ? null : _doubles(node['e']!);
    return _Motion._(
      (node['t']! as num).toDouble(),
      [
        for (final row in node['k']! as List) [..._doubles(row as List), ..._still.skip(row.length)],
      ],
      ease == null ? null : Cubic(ease[0], ease[1], ease[2], ease[3]),
      (node['d'] as num?)?.toDouble() ?? 0,
      node.containsKey('b'),
    );
  }

  /// When, then x, y, turn, scale x, scale y, skew, opacity and how much of
  /// the line is drawn.
  static const _still = <double>[0, 0, 0, 0, 1, 1, 0, 1, 1];

  final double _seconds;
  final List<List<double>> _frames;
  final Cubic? _ease;
  final double _ahead;

  /// Runs there and back.
  final bool _back;

  late final bool fades = _frames.any((f) => f[7] != 1);
  late final bool draws = _frames.any((f) => f[8] != 1);

  _Pose at(double seconds) {
    final runs = (seconds + _ahead) / _seconds;
    var at = runs - runs.floor();
    if (_back && runs.floor().isOdd) at = 1 - at;
    final next = _frames.indexWhere((f) => f[0] >= at);
    final after = _frames[next < 0 ? _frames.length - 1 : next];
    final before = _frames[next < 0 ? _frames.length - 1 : math.max(0, next - 1)];
    final gap = after[0] - before[0];
    var part = gap == 0 ? 1.0 : ((at - before[0]) / gap).clamp(0.0, 1.0);
    part = _ease?.transform(part) ?? part;
    double now(int i) => before[i] + (after[i] - before[i]) * part;

    final turn = now(3) * math.pi / 180;
    final c = math.cos(turn), s = math.sin(turn);
    final scaleX = now(4), scaleY = now(5), skew = math.tan(now(6) * math.pi / 180) * scaleY;
    return (
      matrix: _affine(c * scaleX - s * skew, s * scaleX + c * skew, -s * scaleY, c * scaleY, now(1), now(2)),
      opacity: now(7).clamp(0.0, 1.0),
      drawn: now(8).clamp(0.0, 1.0),
    );
  }
}

List<double> _doubles(Object numbers) => [for (final n in numbers as List) (n as num).toDouble()];

Float64List _affine(double a, double b, double c, double d, double e, double f) =>
    Float64List.fromList([a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, e, f, 0, 1]);

RRect _rounded(List<double> r) => RRect.fromRectAndRadius(
  Rect.fromLTWH(r[0], r[1], r[2], r[3]),
  // No rounder than half its shorter side, as in a browser.
  Radius.circular(math.min(r[4], math.min(r[2], r[3]) / 2)),
);

Path _outline(Map<String, Object?> node) {
  if (node['d'] case final String d) return parseSvgPath(d);
  if (node['r'] case final Object r) return Path()..addRRect(_rounded(_doubles(r)));
  final e = _doubles(node['e']!);
  return Path()..addOval(Rect.fromLTRB(e[0] - e[2], e[1] - e[3], e[0] + e[2], e[1] + e[3]));
}

Path _dashed(Path path, List<double> pattern) {
  final out = Path();
  for (final metric in path.computeMetrics()) {
    for (var at = 0.0; at < metric.length; at += pattern[0] + pattern[1]) {
      out.addPath(metric.extractPath(at, at + pattern[0]), Offset.zero);
    }
  }
  return out;
}

Color _colour(Object? argb) => Color(int.parse(argb! as String, radix: 16));

/// A colour, or a gradient across the shape's own box.
Paint _paint(Object data, Rect box) {
  if (data is String) return Paint()..color = _colour(data);
  final gradient = data as Map<String, Object?>;
  final rows = (gradient['s']! as List).cast<List<Object?>>();
  final stops = [for (final row in rows) (row[0]! as num).toDouble()];
  final colours = [for (final row in rows) _colour(row[1])];
  final place = _affine(box.width, 0, 0, box.height, box.left, box.top);
  final at = _doubles(gradient['l'] ?? gradient['g']!);
  return Paint()
    ..shader = gradient.containsKey('l')
        ? Gradient.linear(Offset(at[0], at[1]), Offset(at[2], at[3]), colours, stops, TileMode.clamp, place)
        : Gradient.radial(Offset(at[0], at[1]), at[2], colours, stops, TileMode.clamp, place);
}
