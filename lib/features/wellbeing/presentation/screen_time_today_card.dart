import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/usage_platform.dart';
import '../../../core/wellbeing/screen_time.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/screen_time_providers.dart';
import 'screen_time_parts.dart';

/// Today's Screen time card (mockup 1, `Main.dc.html`): today's total and
/// the three most-used apps with their icons. Tapping it opens Screen time.
///
/// It shows only when it has something to say: on Android, with usage
/// access on, once an app was used for a minute today. Shown, it brings its
/// own space below, so Today places it without knowing whether it shows.
class ScreenTimeTodayCard extends ConsumerStatefulWidget {
  const ScreenTimeTodayCard({required this.onOpen, super.key});

  /// Opens Screen time; passed in by `app/`.
  final void Function(BuildContext context) onOpen;

  /// How many apps it lists.
  static const shown = 3;

  @override
  ConsumerState<ScreenTimeTodayCard> createState() => _ScreenTimeTodayCardState();
}

class _ScreenTimeTodayCardState extends ConsumerState<ScreenTimeTodayCard> {
  @override
  void initState() {
    super.initState();
    if (!ref.read(usagePlatformProvider).isAvailable) return;
    ref.listenManual(screenTimeDataProvider, (_, next) {
      final data = next.value;
      if (data == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // The same size as Screen time's list, so both share one icon.
        final px = (36 * MediaQuery.devicePixelRatioOf(context)).round();
        ref.read(appLabelsProvider.notifier).ensure([
          for (final a in data.appsToday.take(ScreenTimeTodayCard.shown)) a.packageName,
        ], px).ignore();
      });
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(usagePlatformProvider).isAvailable) return const SizedBox.shrink();
    final data = ref.watch(screenTimeDataProvider).value;
    final apps = data?.appsToday.take(ScreenTimeTodayCard.shown).toList() ?? const <AppUse>[];
    if (data == null || apps.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final labels = ref.watch(appLabelsProvider);
    final total = screenTimeText(data.today.total);
    String name(AppUse a) => labels[a.packageName]?.label ?? a.packageName.split('.').last;
    final most = apps.first.time.inMilliseconds;
    return Padding(
      padding: const EdgeInsets.only(bottom: LoopdSpace.lg),
      child: LoopdPressable(
        label:
            'Screen time today, $total. ${[for (final a in apps) '${name(a)} ${screenTimeText(a.time)}'].join(', ')}',
        onTap: () => widget.onOpen(context),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: c.wellbeingTint, borderRadius: BorderRadius.circular(LoopdRadius.section)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text('Screen time today', style: LoopdType.small.copyWith(color: c.wellbeing)),
                  ),
                  Text(total, style: LoopdType.title.copyWith(color: c.textPrimary)),
                ],
              ),
              for (final a in apps) ...[
                const SizedBox(height: LoopdSpace.md),
                Row(
                  children: [
                    AppIcon(name: name(a), icon: labels[a.packageName]?.icon, size: 30),
                    const SizedBox(width: LoopdSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  name(a),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LoopdType.label.copyWith(color: c.textPrimary, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const SizedBox(width: LoopdSpace.sm),
                              Text(screenTimeText(a.time), style: LoopdType.label.copyWith(color: c.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Container(
                            height: 4,
                            alignment: Alignment.centerLeft,
                            decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(2)),
                            child: FractionallySizedBox(
                              widthFactor: most == 0 ? 0 : (a.time.inMilliseconds / most).clamp(0.0, 1.0),
                              heightFactor: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(color: c.wellbeing, borderRadius: BorderRadius.circular(2)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
