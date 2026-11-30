import 'package:flutter/material.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// "Not a payment?" (mockup `ReviewPairs.dc.html`, S10): shows which messages
/// would be skipped from now on, and how many waiting ones leave too, before
/// anything is ignored. True when the owner goes ahead.
Future<bool> showIgnoreMessagesSheet(
  BuildContext context, {
  required String sender,
  required IgnorePreview preview,
}) async =>
    await showLoopdSheet<bool>(
      context: context,
      builder: (_) => _IgnoreMessagesSheet(sender: sender, preview: preview),
    ) ??
    false;

class _IgnoreMessagesSheet extends StatelessWidget {
  const _IgnoreMessagesSheet({required this.sender, required this.preview});

  final String sender;
  final IgnorePreview preview;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final others = switch (preview.others) {
      0 => '',
      1 => ' 1 more like this is waiting, and it leaves too.',
      final n => ' $n more like this are waiting, and they leave too.',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A long message scrolls, so the two buttons always show.
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text('Not a payment?', style: LoopdType.title.copyWith(color: c.textPrimary)),
                ),
                const SizedBox(height: 6),
                Text(
                  'This one leaves the inbox, and Loopd skips messages like it from now on.',
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.45),
                ),
                const SizedBox(height: LoopdSpace.lg),
                Text('Messages like this · $sender', style: LoopdType.small.copyWith(color: c.textSecondary)),
                const SizedBox(height: LoopdSpace.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
                  decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        for (final part in preview.parts)
                          part.varies
                              ? TextSpan(
                                  text: '•••',
                                  semanticsLabel: 'any number or date',
                                  style: TextStyle(color: c.review, fontWeight: FontWeight.w700),
                                )
                              : TextSpan(text: part.text),
                      ],
                    ),
                    style: LoopdType.code.copyWith(fontSize: 12, height: 1.7, color: c.textPrimary),
                  ),
                ),
                const SizedBox(height: LoopdSpace.lg),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
                  decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    'Only the dotted parts (numbers and dates) may differ. The sender, every word and who was paid '
                    'must be the same.$others',
                    style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.5),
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
                label: 'Cancel',
                style: LoopdButtonStyle.outlined,
                onTap: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LoopdButton(
                label: 'Ignore these',
                style: LoopdButtonStyle.danger,
                onTap: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
