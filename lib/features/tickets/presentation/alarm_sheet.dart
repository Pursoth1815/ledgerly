import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// Allow alarms (mockup `AlarmSheet.dc.html`, T7), asked once on each phone,
/// after the first ticket is saved. Android leaves exact alarms off until the
/// owner allows them, and the ticket needs them to come 15 minutes before.
/// True when the owner wants Android's settings.
Future<bool> showAllowAlarmsSheet(BuildContext context) async =>
    await showLoopdSheet<bool>(context: context, builder: (_) => const AllowAlarmsSheet()) ?? false;

class AllowAlarmsSheet extends StatelessWidget {
  const AllowAlarmsSheet({super.key});

  static const openKey = ValueKey('alarms-open');
  static const notNowKey = ValueKey('alarms-not-now');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const steps = [
      'Tap Open Android settings',
      'Turn on “Allow setting alarms and reminders” for Loopd, then come back',
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Scrolls when the text is large, so the buttons always show.
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: c.travelTint, borderRadius: BorderRadius.circular(22)),
                  child: Icon(Icons.alarm_rounded, size: 34, color: c.travel),
                ),
                const SizedBox(height: LoopdSpace.lg),
                Text('Ring on time', style: LoopdType.title.copyWith(color: c.textPrimary)),
                const SizedBox(height: 6),
                Text(
                  'Your ticket comes to the lock screen 15 minutes before departure. Android asks you to allow alarms '
                  'before an app can ring at an exact minute.',
                  style: LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
                ),
                const SizedBox(height: LoopdSpace.lg),
                for (final (index, step) in steps.indexed) ...[
                  if (index > 0) const SizedBox(height: LoopdSpace.md),
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.travel, shape: BoxShape.circle),
                        child: Text('${index + 1}', style: LoopdType.small.copyWith(color: c.onAccent)),
                      ),
                      const SizedBox(width: LoopdSpace.md),
                      Expanded(
                        child: Text(
                          step,
                          style: LoopdType.label.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: LoopdSpace.lg),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
                  decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    'Not now? The last reminder then comes 25 minutes before departure instead, so it is never late. '
                    'You can allow it later in Android’s settings for Loopd.',
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.lg),
        LoopdButton(
          key: AllowAlarmsSheet.openKey,
          label: 'Open Android settings',
          accent: c.travel,
          onTap: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: LoopdSpace.md),
        LoopdButton(
          key: AllowAlarmsSheet.notNowKey,
          label: 'Not now',
          style: LoopdButtonStyle.outlined,
          onTap: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
