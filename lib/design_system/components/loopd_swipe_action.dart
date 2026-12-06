import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../loopd_colors.dart';
import '../loopd_motion.dart';
import 'loopd_pressable.dart';

/// A card that slides left, whole, to show one action beside it, such as
/// Delete (owner, 6 Dec 2026). It moves only a little: the action is a red
/// pill [actionWidth] wide with a small gap, behind the card's right end.
/// Once the card is past halfway the icon pops in from the pill's centre and
/// bounces to its size (owner, 6 Dec 2026). It follows the finger, then settles open or shut quickly; a fast
/// flick decides on its own. Tapping the card while it is open shuts it. The
/// action is also offered to screen readers, so it never needs the swipe.
class LoopdSwipeAction extends StatefulWidget {
  const LoopdSwipeAction({
    required this.child,
    required this.label,
    required this.onAction,
    this.icon = Icons.delete_outline_rounded,
    this.actionWidth = 56,
    this.gap = 8,
    this.radius = 20,
    this.actionKey,
    super.key,
  });

  /// The whole card, which moves.
  final Widget child;

  /// The action's name, such as "Delete".
  final String label;
  final IconData icon;
  final VoidCallback onAction;

  /// The red pill's width.
  final double actionWidth;

  /// The space between the card and the pill once open.
  final double gap;

  /// The card's corner radius, which the pill matches.
  final double radius;
  final Key? actionKey;

  @override
  State<LoopdSwipeAction> createState() => _LoopdSwipeActionState();
}

class _LoopdSwipeActionState extends State<LoopdSwipeAction> with TickerProviderStateMixin {
  late final _open = AnimationController(vsync: this)..addListener(_popIcon);
  late final _icon = AnimationController(vsync: this);

  /// The bounce: past its size, back, and settling.
  late final _iconScale = CurvedAnimation(parent: _icon, curve: Curves.elasticOut);

  double get _travel => widget.actionWidth + widget.gap;

  @override
  void dispose() {
    _iconScale.dispose();
    _icon.dispose();
    _open.dispose();
    super.dispose();
  }

  /// Pops the icon in once the card is past halfway, and hides it again when
  /// the card is nearly shut.
  void _popIcon() {
    if (_open.value >= 0.5 && _icon.status != AnimationStatus.forward && _icon.value == 0) {
      final reduced = LoopdMotion.of(context).reduced;
      _icon.animateTo(1, duration: reduced ? Duration.zero : const Duration(milliseconds: 550)).ignore();
    } else if (_open.value < 0.25 && _icon.value > 0) {
      _icon.value = 0;
    }
  }

  Future<void> _settle(bool open) =>
      _open.animateTo(open ? 1 : 0, duration: LoopdMotion.of(context).standard, curve: Curves.easeOutCubic);

  void _drag(DragUpdateDetails details) {
    _open.value = (_open.value - details.primaryDelta! / _travel).clamp(0.0, 1.0);
  }

  void _release(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    _settle(speed.abs() > 300 ? speed < 0 : _open.value > 0.4).ignore();
  }

  void _act() {
    _settle(false).ignore();
    widget.onAction();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      customSemanticsActions: {CustomSemanticsAction(label: widget.label): _act},
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: _release,
        child: Stack(
          children: [
            // The red pill at the right end, under the card and hidden while
            // shut, so no red shows at its corners.
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: widget.actionWidth,
              child: AnimatedBuilder(
                animation: _open,
                builder: (context, child) => Visibility(
                  visible: _open.value > 0,
                  maintainState: true,
                  maintainAnimation: true,
                  maintainSize: true,
                  child: child!,
                ),
                child: ExcludeSemantics(
                  child: LoopdPressable(
                    key: widget.actionKey,
                    onTap: _act,
                    label: widget.label,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: c.danger, borderRadius: BorderRadius.circular(widget.radius)),
                      child: Center(
                        child: ScaleTransition(
                          scale: _iconScale,
                          child: Icon(widget.icon, size: 24, color: c.onAccent),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _open,
              builder: (context, child) => Transform.translate(offset: Offset(-_open.value * _travel, 0), child: child),
              child: GestureDetector(
                // While open, a tap on the card shuts it.
                onTap: () {
                  if (_open.value > 0) _settle(false).ignore();
                },
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
