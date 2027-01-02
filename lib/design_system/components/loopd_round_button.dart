import 'package:flutter/widgets.dart';

import '../loopd_spacing.dart';
import 'loopd_pressable.dart';

/// A round icon button, such as the hourglass and theme buttons on Today's
/// header or the close button on a sheet (mockups: 44 or 40 px).
class LoopdRoundButton extends StatelessWidget {
  const LoopdRoundButton({
    this.icon,
    this.child,
    required this.label,
    required this.onTap,
    required this.background,
    required this.foreground,
    this.size = LoopdSize.minTouch,
    this.iconSize = 20,
    super.key,
  }) : assert((icon == null) != (child == null), 'Give an icon or a child');

  final IconData? icon;

  /// A drawn icon, in its own size and colours.
  final Widget? child;

  /// Read by screen readers.
  final String label;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => LoopdPressable(
    onTap: onTap,
    label: label,
    pressedScale: 0.92,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: child ?? Icon(icon, size: iconSize, color: foreground),
    ),
  );
}
