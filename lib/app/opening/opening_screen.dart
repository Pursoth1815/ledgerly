import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';

import '../../core/platform/platform_api.g.dart';
import 'opening_scene.dart';

final _log = Logger('app.opening');

/// Today's festival scene, the first time Loopd is opened from its icon that
/// day; null on every other opening, and when the phone's animations are off.
Future<OpeningScene?> loadOpeningScene() async {
  // iOS has one icon and no festivals yet (Coming Soon).
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  if (WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations) return null;
  try {
    final festival = await DeviceApi().festivalOpening();
    if (festival == null) return null;
    return OpeningScene.parse(await rootBundle.loadString('assets/openings/$festival.json'));
  } on Object catch (error) {
    // Only decoration: Loopd opens without it.
    _log.warning('opening_failed type=${error.runtimeType}');
    return null;
  }
}

/// A festival's opening screen (ADR 0027): plays while Loopd loads, then
/// fades to [app]. A tap ends it early.
class OpeningScreen extends StatefulWidget {
  const OpeningScreen({super.key, required this.scene, this.app});

  final OpeningScene scene;

  /// Loopd itself; null until its data is open.
  final Widget? app;

  /// Long enough for every scene's story.
  static const playFor = Duration(milliseconds: 3500);

  @override
  State<OpeningScreen> createState() => _OpeningScreenState();
}

class _OpeningScreenState extends State<OpeningScreen> with TickerProviderStateMixin {
  // The drawings start again after 6 s, so a slow start waits just before.
  late final AnimationController _time = AnimationController(
    vsync: this,
    upperBound: 5.6,
    duration: const Duration(milliseconds: 5600),
  )..addListener(_watch);

  /// Loopd starts behind the scene, and has a moment to fill Today first.
  late final AnimationController _leave = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  late final Animation<double> _opacity = Tween<double>(
    begin: 1,
    end: 0,
  ).animate(CurvedAnimation(parent: _leave, curve: const Interval(0.4, 1)));

  /// The scene is over, so Loopd may start. Not before: its first frames are
  /// heavy, and its lock would ask for a fingerprint over the scene.
  bool _played = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _time.forward();
  }

  @override
  void didUpdateWidget(OpeningScreen old) {
    super.didUpdateWidget(old);
    _maybeLeave();
  }

  void _watch() {
    if (!_played && _time.value * 1000 >= OpeningScreen.playFor.inMilliseconds) _finish();
  }

  void _finish() {
    if (_played) return;
    setState(() => _played = true);
    _maybeLeave();
  }

  Future<void> _maybeLeave() async {
    if (!_played || widget.app == null || _leave.status != AnimationStatus.dismissed) return;
    await _leave.forward();
    if (!mounted) return;
    setState(() => _gone = true);
    _time.stop();
    widget.scene.dispose();
  }

  @override
  void dispose() {
    _time.dispose();
    _leave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (_played && widget.app != null) KeyedSubtree(key: const ValueKey('app'), child: widget.app!),
        if (!_gone)
          FadeTransition(
            key: const ValueKey('scene'),
            opacity: _opacity,
            child: BlockSemantics(
              child: Semantics(
                label: 'Loopd is opening',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _finish,
                  child: CustomPaint(painter: _ScenePainter(widget.scene, _time), child: const SizedBox.expand()),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, this.time) : super(repaint: time);

  final OpeningScene scene;
  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) => scene.paint(canvas, size, time.value);

  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}
