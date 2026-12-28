import 'package:flutter/widgets.dart';

import '../loopd_spacing.dart';
import 'loopd_pressable.dart';

/// The cards waiting on Today (29f; owner, 28 Dec 2026): the first one in
/// front, and up to two plain ones behind it, turned a little like a hand of
/// cards. The whole of it is one button that opens the list.
class LoopdCardStack extends StatelessWidget {
  const LoopdCardStack({
    required this.top,
    required this.onOpen,
    required this.openLabel,
    this.behind = const [],
    super.key,
  });

  /// The card in front. It has no buttons of its own.
  final Widget top;

  /// What the cards behind look like, the next one first; two are drawn.
  final List<BoxDecoration> behind;
  final VoidCallback onOpen;

  /// Read by screen readers in place of the card, such as "Zomato, ₹482.
  /// 3 waiting, open the Review Inbox".
  final String openLabel;

  static const _shadow = [BoxShadow(color: Color(0x47000000), blurRadius: 18, offset: Offset(0, 8))];

  @override
  Widget build(BuildContext context) {
    Widget plain(BoxDecoration look, {required double top, required double turn, required double about}) =>
        Positioned.fill(
          top: top,
          bottom: 46 - top,
          child: Transform.rotate(
            angle: turn * 3.14159 / 180,
            alignment: Alignment(about, 1),
            child: DecoratedBox(
              decoration: look.copyWith(borderRadius: BorderRadius.circular(LoopdRadius.cardLarge), boxShadow: _shadow),
            ),
          ),
        );
    return LoopdPressable(
      onTap: onOpen,
      label: openLabel,
      child: behind.isEmpty
          ? top
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (behind.length > 1) plain(behind[1], top: 16, turn: 8, about: -0.2),
                  plain(behind[0], top: 18, turn: -7, about: 0.2),
                  Padding(
                    padding: const EdgeInsets.only(top: 30, bottom: 16),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
                        boxShadow: _shadow,
                      ),
                      child: top,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
