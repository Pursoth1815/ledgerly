import 'package:flutter/material.dart';

import '../loopd_colors.dart';
import '../loopd_spacing.dart';
import '../loopd_typography.dart';
import 'loopd_round_button.dart';

/// The top line of a page opened over a tab, such as Screen time, the Review
/// Inbox or the Vault (owner, 12 Dec 2026): the round Back button on the
/// left, the title in the middle of the same line, and an optional
/// [trailing] button on the right. The title stays centred whatever is on
/// either side, and a long one ends in an ellipsis rather than wrap onto a
/// second line.
class LoopdPageHeader extends StatelessWidget {
  const LoopdPageHeader({required this.title, this.backLabel = 'Back', this.onBack, this.trailing, super.key});

  final String title;

  /// Read by screen readers, such as "Back to More".
  final String backLabel;

  /// Defaults to going back one page.
  final VoidCallback? onBack;

  /// Such as Edit or Details.
  final Widget? trailing;

  static const height = LoopdSize.minTouch;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // NavigationToolbar keeps the title in the middle of the line, whatever
    // the widths on either side.
    return SizedBox(
      height: height,
      child: NavigationToolbar(
        middleSpacing: LoopdSpace.md,
        // Read apart from the title beside it.
        leading: Semantics(
          container: true,
          child: LoopdRoundButton(
            icon: Icons.arrow_back_rounded,
            label: backLabel,
            background: c.surfaceRaised,
            foreground: c.textPrimary,
            onTap: onBack ?? () => Navigator.of(context).maybePop(),
          ),
        ),
        middle: Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 20),
          ),
        ),
        trailing: trailing,
      ),
    );
  }
}
