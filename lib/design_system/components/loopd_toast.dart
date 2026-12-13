import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../loopd_colors.dart';
import '../loopd_motion.dart';
import '../loopd_spacing.dart';
import '../loopd_typography.dart';

/// What a toast is about: its disc's colour and icon (round 40, T1).
enum LoopdToastKind {
  /// Saved, added or done: green with a tick, as for Save and Looks Good.
  done,

  /// Deleted, removed or dismissed: red.
  deleted,

  /// Something went wrong or needs another step: orange.
  problem,

  /// News, such as "No new bank emails": blue.
  info,
}

/// A short message at the top of the screen, such as "Added Savings" (owner,
/// 18 Nov 2026: toasts sit at the top, clear of the capture button and the
/// tab bar). It shows over every page and sheet, one at a time: a new toast
/// replaces the one on screen. It leaves by itself after two seconds, or
/// when tapped or swiped up.
///
/// Frosted glass (round 40, T1, owner, 13 Dec 2026): a disc in [kind]'s
/// colour, the message in bold, and a thin line along the bottom that runs
/// out with the time left. A message with " · " shows its first part in
/// bold and the rest under it, such as "Deleted Food" over "expenses moved
/// to Misc".
///
/// With an [action], such as Undo after a save or a delete (mockup
/// `Review.dc.html`), it stays four seconds and shows the action as a pill
/// on the right; tapping it runs [onAction] and closes the toast.
void showLoopdToast(
  BuildContext context,
  String message, {
  String? action,
  VoidCallback? onAction,
  LoopdToastKind kind = LoopdToastKind.done,
}) {
  assert((action == null) == (onAction == null), 'an action needs both a label and a callback');
  final overlay = Overlay.of(context, rootOverlay: true);
  _dismiss(_current);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) =>
        _Toast(message: message, kind: kind, action: action, onAction: onAction, onGone: () => _dismiss(entry)),
  );
  _current = entry;
  overlay.insert(entry);
}

/// The toast on screen, if any.
OverlayEntry? _current;

void _dismiss(OverlayEntry? entry) {
  if (entry == null) return;
  if (_current == entry) _current = null;
  // An entry whose overlay has gone (the app was rebuilt) is left alone.
  if (entry.mounted) {
    entry
      ..remove()
      ..dispose();
  }
}

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.kind, required this.onGone, this.action, this.onAction});

  final String message;
  final LoopdToastKind kind;
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback onGone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with TickerProviderStateMixin {
  static const _shown = Duration(seconds: 2);
  static const _shownWithAction = Duration(seconds: 4);

  late final AnimationController _slide = AnimationController(vsync: this);

  /// The line along the bottom, running out with the time left.
  late final AnimationController _time = AnimationController(vsync: this, value: 1);
  Timer? _timer;
  bool _leaving = false;

  Duration get _stays => widget.action == null ? _shown : _shownWithAction;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = LoopdMotion.of(context);
    _slide
      ..duration = motion.standard
      ..reverseDuration = motion.quick;
    if (_slide.isDismissed && !_leaving) {
      _slide.forward();
      if (LoopdToast.animate && !motion.reduced) {
        _time
          ..duration = _stays
          ..reverse(from: 1);
      }
      _timer = Timer(_stays, _leave);
    }
  }

  Future<void> _leave() async {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    _time.stop();
    await _slide.reverse();
    if (mounted) widget.onGone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slide.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final curve = CurvedAnimation(parent: _slide, curve: Curves.easeOutCubic);
    final (colour, icon) = switch (widget.kind) {
      LoopdToastKind.done => (c.money, Icons.check_rounded),
      LoopdToastKind.deleted => (c.danger, Icons.close_rounded),
      LoopdToastKind.problem => (c.review, Icons.priority_high_rounded),
      LoopdToastKind.info => (c.travel, Icons.info_outline_rounded),
    };
    final split = widget.message.indexOf(' · ');
    final (title, detail) = split < 0
        ? (widget.message, null)
        : (widget.message.substring(0, split), widget.message.substring(split + 3));
    final action = widget.action;
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(LoopdToast.radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          constraints: const BoxConstraints(minHeight: LoopdSize.minTouch + 8),
          decoration: BoxDecoration(
            color: c.surfaceRaised.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(LoopdToast.radius),
            border: Border.all(color: c.line),
          ),
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(12, 10, action == null ? 16 : 10, 12),
                child: Row(
                  children: [
                    // The disc pops in as the toast arrives.
                    ScaleTransition(
                      scale: CurvedAnimation(parent: _slide, curve: Curves.easeOutBack),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
                        child: Icon(icon, size: 17, color: c.onAccent),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      // The whole message is read out as one, though it shows as two lines.
                      child: Semantics(
                        key: LoopdToast.keyFor(widget.message),
                        label: widget.message,
                        excludeSemantics: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: LoopdType.label.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                            ),
                            if (detail != null)
                              Text(
                                detail,
                                style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (action != null) ...[
                      const SizedBox(width: LoopdSpace.sm),
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.onAction!();
                            _leave();
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: ShapeDecoration(
                                  shape: StadiumBorder(side: BorderSide(color: c.line, width: 1.5)),
                                ),
                                child: Text(
                                  action,
                                  style: LoopdType.label.copyWith(color: colour, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 3,
                child: AnimatedBuilder(
                  animation: _time,
                  builder: (context, _) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _time.value,
                    child: ColoredBox(color: colour),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, LoopdSpace.sm, LoopdSpace.lg, 0),
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -1.4), end: Offset.zero).animate(curve),
            child: FadeTransition(
              opacity: curve,
              child: Semantics(
                liveRegion: true,
                container: true,
                child: GestureDetector(
                  onTap: _leave,
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) < 0) _leave();
                  },
                  child: Material(
                    type: MaterialType.transparency,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(LoopdToast.radius),
                        boxShadow: const [BoxShadow(color: Color(0x47000000), blurRadius: 34, offset: Offset(0, 14))],
                      ),
                      child: card,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The toast's settings.
abstract final class LoopdToast {
  /// Off in tests (`test/flutter_test_config.dart`), so `pumpAndSettle`
  /// does not wait out the line that runs out with the time left.
  static bool animate = true;

  static const radius = 20.0;

  /// The key on a toast's message, the whole of it, so tests can find a
  /// message that shows as a title and a detail line.
  static Key keyFor(String message) => ValueKey('loopd-toast: $message');
}
