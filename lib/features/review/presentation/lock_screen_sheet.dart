import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// Explains, once, that the phone may keep notifications off the lock screen
/// (mockup `NoticeSetup.dc.html`, N6; owner, 30 Nov 2026). HiOS does, even
/// when they are allowed. Android has no question for it, and Loopd can't
/// turn it on or tell for sure, so it offers the phone's settings. True when
/// the owner wants to open them.
Future<bool> showLockScreenSheet(BuildContext context) async =>
    await showLoopdSheet<bool>(
      context: context,
      title: 'Show on the lock screen?',
      builder: (_) => const LockScreenSheet(),
    ) ??
    false;

class LockScreenSheet extends StatelessWidget {
  const LockScreenSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final body = LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Scrolls when the text is large, so the buttons always show.
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Your phone may keep Loopd’s notifications off the lock screen, even when they are allowed. Loopd '
                  'can’t change this for you.',
                  style: body,
                ),
                const SizedBox(height: LoopdSpace.lg),
                Text(
                  'In settings, turn on Lock screen for Loopd. It may be inside Payments to confirm and Not spending, '
                  'so check both. If it’s already on, choose Not now.',
                  style: LoopdType.body.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: LoopdSpace.lg),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
                  decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 18, color: c.vault),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Anyone who can see your phone can then read the amount and shop. If your phone shows all '
                          'content, they may see more.',
                          style: LoopdType.caption.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Row(
          children: [
            Expanded(
              child: LoopdButton(
                label: 'Not now',
                style: LoopdButtonStyle.outlined,
                onTap: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LoopdButton(
                label: 'Open settings',
                style: LoopdButtonStyle.solid,
                onTap: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
