import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/wellbeing/screen_time.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/screen_time_providers.dart';
import 'screen_time_parts.dart';
import 'usage_access_sheet.dart';

/// Screen time (mockup 11, `Wellbeing.dc.html`; round 34, W1 to W4),
/// opened from More's tile and Today's hourglass. Without usage access it
/// asks for it first (W1, W2), and goes back if the sheet is closed without
/// it. The figures are Android's, read when the page opens and when Loopd
/// comes back to the screen.
class ScreenTimeScreen extends ConsumerStatefulWidget {
  const ScreenTimeScreen({super.key});

  @override
  ConsumerState<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends ConsumerState<ScreenTimeScreen> {
  AppsSpan _span = AppsSpan.today;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(screenTimeDataProvider, (_, next) => _onData(next), fireImmediately: true);
    // Figures read for More's tile may be old by now.
    Future.microtask(() => ref.read(screenTimeDataProvider.notifier).refresh(ifOlderThan: const Duration(seconds: 5)));
  }

  Future<void> _askForAccess() async {
    if (_asking) return;
    _asking = true;
    final on = await showUsageAccessSheet(context);
    _asking = false;
    if (!mounted) return;
    if (on ?? false) {
      await ref.read(screenTimeDataProvider.notifier).refresh();
    } else {
      Navigator.of(context).maybePop().ignore();
    }
  }

  void _onData(AsyncValue<ScreenTime?> next) {
    if (next.isLoading) return;
    final data = next.value;
    if (next.hasValue && data == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _askForAccess();
      });
    } else if (data != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _iconsFor(data);
      });
    }
  }

  void _iconsFor(ScreenTime data) {
    final px = (36 * MediaQuery.devicePixelRatioOf(context)).round();
    ref.read(appLabelsProvider.notifier).ensure({
      for (final a in data.appsToday) a.packageName,
      for (final a in data.appsThisWeek) a.packageName,
    }, px).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final async = ref.watch(screenTimeDataProvider);
    final data = async.value;
    final labels = ref.watch(appLabelsProvider);
    final apps = data == null ? const <AppUse>[] : (_span == AppsSpan.today ? data.appsToday : data.appsThisWeek);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 120),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: LoopdRoundButton(
                icon: Icons.arrow_back_rounded,
                label: 'Back',
                background: c.surfaceRaised,
                foreground: c.textPrimary,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: Text('Screen time', style: LoopdType.pageTitle.copyWith(color: c.textPrimary)),
            ),
            const SizedBox(height: LoopdSpace.xl),
            if (async.hasError && data == null)
              const LoopdErrorNote('Screen time could not be read. Go back and open it again.')
            else if (data != null) ...[
              TodayPanel(day: data.today),
              const SizedBox(height: LoopdSpace.xl),
              WeekPanel(data: data),
              const SizedBox(height: LoopdSpace.xl),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text('Most used', style: LoopdType.small.copyWith(color: c.textMuted)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _span == AppsSpan.today ? 'Since midnight' : '${screenTimeDay(data.weekStart)} to today',
                          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  AppsSpanSwitch(span: _span, onChanged: (span) => setState(() => _span = span)),
                ],
              ),
              const SizedBox(height: 10),
              AppsCard(apps: apps, labels: labels),
              const SizedBox(height: 10),
              Text(
                'Totals can differ a little from Android’s own screen-time view. Data stays on this phone.',
                style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
