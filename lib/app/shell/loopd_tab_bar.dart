import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../design_system/components/loopd_pressable.dart';
import '../../design_system/components/loopd_voice_art.dart';
import '../../design_system/loopd_colors.dart';
import '../../design_system/loopd_motion.dart';
import '../../design_system/loopd_typography.dart';
import 'app_tab.dart';
import 'tab_icon.dart';

/// The floating bar (canvas 42a; owner, 1 Jan 2027): two glass pills with the
/// mic's orb between them. On the way down a page, as [fold] goes to 1, the
/// names fold away and it gets smaller; on the way up they come back. The
/// active tab is bright with a bold name; the others are muted.
class LoopdTabBar extends StatefulWidget {
  const LoopdTabBar({
    required this.currentIndex,
    required this.onSelected,
    required this.onSpeak,
    required this.fold,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  /// The mic, and where it is on the screen: the listening screen opens from
  /// there.
  final ValueChanged<Rect> onSpeak;
  final Animation<double> fold;

  static const micKey = ValueKey('tab-bar-mic');

  static const _high = 72.0;

  /// The orb stands this much above the pills.
  static const _raise = 12.0;

  @override
  State<LoopdTabBar> createState() => _LoopdTabBarState();
}

class _LoopdTabBarState extends State<LoopdTabBar> with SingleTickerProviderStateMixin {
  /// The glass turns for a moment when a tab is chosen, and with the fold. It
  /// rests otherwise: an orb that never stops would use the battery all day.
  late final _turn = AnimationController.unbounded(vsync: this);
  final _orb = GlobalKey();

  @override
  void didUpdateWidget(LoopdTabBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex == widget.currentIndex || LoopdMotion.of(context).reduced) return;
    _turn
        .animateTo(_turn.value + 1.6, duration: const Duration(milliseconds: 1400), curve: Curves.easeOutCubic)
        .ignore();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _speak() {
    final box = _orb.currentContext!.findRenderObject()! as RenderBox;
    final centre = box.localToGlobal(box.size.center(Offset.zero));
    widget.onSpeak(Rect.fromCircle(center: centre, radius: box.size.width / 2));
  }

  @override
  Widget build(BuildContext context) {
    final below = max<double>(18, MediaQuery.viewPaddingOf(context).bottom);
    return Padding(
      padding: EdgeInsets.only(bottom: below),
      child: SizedBox(
        height: LoopdTabBar._high + LoopdTabBar._raise,
        child: AnimatedBuilder(
          animation: widget.fold,
          builder: (context, _) {
            final fold = widget.fold.value;
            final high = lerpDouble(LoopdTabBar._high, 56, fold)!;
            final orb = lerpDouble(70, 58, fold)!;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: lerpDouble(16, 34, fold)!),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: _pill(AppTab.values.take(2), fold, high)),
                  SizedBox(
                    width: 92,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: (high - orb) / 2 + lerpDouble(LoopdTabBar._raise, 6, fold)!),
                        child: LoopdPressable(
                          key: LoopdTabBar.micKey,
                          label: 'Speak',
                          pressedScale: 0.86,
                          onTap: _speak,
                          child: SizedBox.square(
                            key: _orb,
                            dimension: orb,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                LoopdVoiceOrb(time: Animation.fromValueListenable(_time)),
                                Icon(Icons.mic_none_rounded, size: orb * 0.42, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: _pill(AppTab.values.skip(2), fold, high)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  late final _time = _OrbTime(_turn, widget.fold);

  Widget _pill(Iterable<AppTab> tabs, double fold, double high) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(high / 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.4 : 0.14),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(high / 2),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: high,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(high / 2),
              color: dark ? const Color(0xB82C3142) : const Color(0xCCFFFFFF),
              border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.14 : 0.95)),
            ),
            child: Row(
              children: [
                for (final tab in tabs)
                  Expanded(
                    child: _TabButton(
                      tab: tab,
                      selected: tab.index == widget.currentIndex,
                      colors: c,
                      fold: fold,
                      onTap: () => widget.onSelected(tab.index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The orb's time: how far it turned, and a little more as the bar folds.
class _OrbTime extends ValueNotifier<double> {
  _OrbTime(this._turn, this._fold) : super(4) {
    _turn.addListener(_move);
    _fold.addListener(_move);
  }

  final Animation<double> _turn;
  final Animation<double> _fold;

  void _move() => value = 4 + _turn.value + _fold.value * 0.8;
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.colors,
    required this.fold,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final LoopdColors colors;
  final double fold;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? colors.textPrimary : colors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TabIcon(tab: tab, color: color, filled: selected),
            ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 1 - fold,
                child: Opacity(
                  opacity: (1 - fold * 1.6).clamp(0, 1),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    // Shrinks on a narrow phone with large text.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tab.label,
                        maxLines: 1,
                        style: LoopdType.micro.copyWith(
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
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
