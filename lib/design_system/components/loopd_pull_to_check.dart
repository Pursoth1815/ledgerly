import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';

import '../loopd_colors.dart';
import '../loopd_motion.dart';
import '../loopd_typography.dart';

final _log = Logger('app.pull_to_check');

/// Two lines beside the envelope: what is happening, and a quieter detail.
class PullText {
  const PullText(this.title, [this.detail]);

  final String title;
  final String? detail;
}

/// How a check went: a green tick when [good], an orange mark when not.
class PullOutcome {
  const PullOutcome(this.title, {this.detail, this.good = true});

  final String title;
  final String? detail;
  final bool good;
}

/// Pull the page down to check for something new (owner, 13 Dec 2026:
/// option H of round 38, `PullRefresh.dc.html`; on Today, the bank emails).
///
/// An envelope grows as the page is pulled, and the phone gives a light tick
/// once it is pulled far enough. Let go there and the envelope opens while a
/// beam of light scans it, until [onCheck] answers; then a tick, or an orange
/// mark, with what was found, and the page goes back up.
///
/// [child] is the page's scroll view: give it
/// `AlwaysScrollableScrollPhysics`, so a short page can be pulled too. With
/// no [onCheck] the page can still be pulled to read [idle], and nothing is
/// checked.
class LoopdPullToCheck extends StatefulWidget {
  const LoopdPullToCheck({
    required this.child,
    required this.idle,
    required this.ready,
    required this.checking,
    this.onCheck,
    super.key,
  });

  final Widget child;
  final Future<PullOutcome> Function()? onCheck;

  /// While pulling, before it is far enough.
  final PullText idle;

  /// Far enough: letting go checks.
  final PullText ready;

  /// While [onCheck] runs.
  final PullText checking;

  /// Off in tests (`test/flutter_test_config.dart`), so `pumpAndSettle` is
  /// not kept waiting by the beam.
  static bool animate = true;

  /// How far the page is pulled before letting go checks.
  static const reach = 84.0;

  /// Where the page waits while it checks, and the envelope's room.
  static const hold = 76.0;

  /// How long the answer shows before the page goes back up.
  static const answerFor = Duration(milliseconds: 1600);

  @override
  State<LoopdPullToCheck> createState() => _LoopdPullToCheckState();
}

enum _Stage { idle, ready, checking, answered }

class _LoopdPullToCheckState extends State<LoopdPullToCheck> with TickerProviderStateMixin {
  static const _most = 132.0;

  late final _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final _beam = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  double _pull = 0;
  double _settleFrom = 0;
  double _settleTo = 0;
  bool _dragging = false;
  _Stage _stage = _Stage.idle;
  PullOutcome? _outcome;

  bool get _busy => _stage == _Stage.checking || _stage == _Stage.answered;

  @override
  void initState() {
    super.initState();
    _settle.addListener(() {
      final t = Curves.easeOutCubic.transform(_settle.value);
      setState(() => _pull = _settleFrom + (_settleTo - _settleFrom) * t);
    });
  }

  @override
  void dispose() {
    _settle.dispose();
    _beam.dispose();
    super.dispose();
  }

  Future<void> _settleAt(double target) {
    _settleFrom = _pull;
    _settleTo = target;
    return _settle.forward(from: 0).orCancel.catchError((Object _) {});
  }

  void _pullTo(double value) {
    final pull = value.clamp(0.0, _most);
    final far = widget.onCheck != null && pull >= LoopdPullToCheck.reach;
    if (far && _stage == _Stage.idle) unawaitedHaptic();
    setState(() {
      _pull = pull;
      _stage = far ? _Stage.ready : _Stage.idle;
    });
  }

  /// A light tick of the phone, once, as the pull gets far enough.
  void unawaitedHaptic() => HapticFeedback.lightImpact().ignore();

  bool _onScroll(ScrollNotification note) {
    if (note.depth != 0 || _busy) return false;
    switch (note) {
      case ScrollStartNotification(dragDetails: _?) when note.metrics.extentBefore == 0:
        _settle.stop();
        _dragging = true;
      case OverscrollNotification(:final overscroll, dragDetails: _?) when _dragging && overscroll < 0:
        // Harder to pull the further it goes.
        final give = 0.6 * (1 - _pull / (_most * 1.6));
        _pullTo(_pull - overscroll * give);
      case ScrollUpdateNotification(:final scrollDelta?, dragDetails: _?)
          when _dragging && _pull > 0 && scrollDelta > 0:
        // Pushed back up while pulled: the pull gives way first.
        _pullTo(_pull - scrollDelta);
      case ScrollEndNotification() || UserScrollNotification(direction: ScrollDirection.idle):
        if (_dragging) {
          _dragging = false;
          _letGo();
        }
      default:
    }
    return false;
  }

  Future<void> _letGo() async {
    final check = widget.onCheck;
    if (_stage != _Stage.ready || check == null) {
      setState(() => _stage = _Stage.idle);
      await _settleAt(0);
      return;
    }
    setState(() => _stage = _Stage.checking);
    if (LoopdPullToCheck.animate && !LoopdMotion.of(context).reduced) _beam.repeat();
    final settled = _settleAt(LoopdPullToCheck.hold);
    PullOutcome outcome;
    try {
      outcome = await check();
    } on Object catch (error, stack) {
      _log.warning('check_failed', error, stack);
      outcome = const PullOutcome('Couldn’t check', detail: 'Try again in a moment', good: false);
    }
    await settled;
    if (!mounted) return;
    _beam.stop();
    setState(() {
      _stage = _Stage.answered;
      _outcome = outcome;
    });
    await Future<void>.delayed(LoopdPullToCheck.answerFor);
    if (!mounted) return;
    await _settleAt(0);
    if (!mounted) return;
    setState(() {
      _stage = _Stage.idle;
      _outcome = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = switch (_stage) {
      _Stage.idle => widget.idle,
      _Stage.ready => widget.ready,
      _Stage.checking => widget.checking,
      _Stage.answered => PullText(_outcome!.title, _outcome!.detail),
    };
    final shown = (_pull / LoopdPullToCheck.reach).clamp(0.0, 1.0);
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _pull,
          child: ClipRect(
            child: OverflowBox(
              minHeight: LoopdPullToCheck.hold,
              maxHeight: LoopdPullToCheck.hold,
              child: Opacity(
                opacity: _busy ? 1 : shown,
                child: _Indicator(stage: _stage, grown: _busy ? 1 : shown, beam: _beam, outcome: _outcome, text: text),
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: Offset(0, _pull),
          child: NotificationListener<OverscrollIndicatorNotification>(
            onNotification: (note) {
              // The page itself moves: no stretch or glow at the top.
              if (note.leading) note.disallowIndicator();
              return false;
            },
            child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
          ),
        ),
      ],
    );
  }
}

class _Indicator extends StatelessWidget {
  const _Indicator({
    required this.stage,
    required this.grown,
    required this.beam,
    required this.outcome,
    required this.text,
  });

  final _Stage stage;
  final double grown;
  final Animation<double> beam;
  final PullOutcome? outcome;
  final PullText text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final answered = stage == _Stage.answered;
    final good = outcome?.good ?? true;
    return Semantics(
      liveRegion: true,
      label: [text.title, ?text.detail].join(', '),
      excludeSemantics: true,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween(begin: 0.4, end: 1.0).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: answered
                    ? _Answer(key: const ValueKey('answer'), good: good)
                    : Transform.scale(
                        key: const ValueKey('envelope'),
                        scale: 0.45 + 0.55 * grown,
                        child: _Envelope(open: stage == _Stage.checking, beam: beam),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 210,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                layoutBuilder: (current, previous) =>
                    Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
                child: Column(
                  key: ValueKey(text.title),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      text.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.label.copyWith(
                        fontWeight: FontWeight.w700,
                        color: answered ? (good ? c.money : c.review) : c.textPrimary,
                      ),
                    ),
                    if (text.detail case final detail?)
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LoopdType.caption.copyWith(color: c.textMuted),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The envelope in Travel's blue fading to Credit Card's violet. Open, its
/// flap turns up and a beam of light runs over it.
class _Envelope extends StatelessWidget {
  const _Envelope({required this.open, required this.beam});

  final bool open;
  final Animation<double> beam;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Container(
        width: 40,
        height: 30,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.travel, c.creditCard],
          ),
          boxShadow: [BoxShadow(color: c.travel.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Stack(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: open ? -1 : 1),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              builder: (context, flip, _) => Transform(
                alignment: Alignment.topCenter,
                transform: Matrix4.diagonal3Values(1, flip, 1),
                child: const CustomPaint(size: Size(40, 30), painter: _FlapPainter()),
              ),
            ),
            if (open)
              AnimatedBuilder(
                animation: beam,
                builder: (context, _) => Positioned(
                  left: 0,
                  right: 0,
                  top: 13 + 13 * math.sin(beam.value * 2 * math.pi),
                  height: 4,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)]),
                      boxShadow: [BoxShadow(color: Color(0xCCFFFFFF), blurRadius: 10)],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FlapPainter extends CustomPainter {
  const _FlapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(2, 2)
      ..lineTo(size.width / 2, 16)
      ..lineTo(size.width - 2, 2);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_FlapPainter old) => false;
}

/// The answer: a green tick, or an orange mark when something went wrong.
class _Answer extends StatelessWidget {
  const _Answer({required this.good, super.key});

  final bool good;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colour = good ? c.money : c.review;
    return Center(
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colour,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: colour.withValues(alpha: 0.45), blurRadius: 22)],
        ),
        child: Icon(good ? Icons.check_rounded : Icons.priority_high_rounded, size: 22, color: c.onAccent),
      ),
    );
  }
}
