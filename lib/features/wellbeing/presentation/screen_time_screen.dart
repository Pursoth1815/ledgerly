import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/wellbeing/screen_time.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_page_header.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/screen_time_providers.dart';
import 'screen_time_parts.dart';
import 'usage_access_sheet.dart';

/// Screen time (mockup 11, `Wellbeing.dc.html`; round 34, W1 to W4; round
/// 35, W5), opened from More's tile and Today's hourglass. Without usage
/// access it asks for it first (W1, W2), and goes back if the sheet is
/// closed without it. The figures are read when the page opens and when
/// Loopd comes back to the screen. Tapping a day's bar shows that day at the
/// top and in Most used, until today's bar is tapped or the page is left.
class ScreenTimeScreen extends ConsumerStatefulWidget {
  const ScreenTimeScreen({super.key});

  /// The shimmer while the figures are read.
  static const loadingKey = ValueKey('screen-time-loading');

  @override
  ConsumerState<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends ConsumerState<ScreenTimeScreen> {
  AppsSpan _span = AppsSpan.today;
  bool _asking = false;

  /// The picked day's midnight; null for today (W5).
  DateTime? _pickedOn;

  /// The apps' names and icons have been asked for: until then the page
  /// shimmers, so it never fills in in steps (owner, 12 Dec 2026).
  bool _labelsAsked = false;

  /// How long the names and icons are waited for at most.
  static const _labelsWait = Duration(milliseconds: 1500);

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
        if (mounted) _iconsFor(data).ignore();
      });
    }
  }

  Future<void> _iconsFor(ScreenTime data) async {
    final px = (36 * MediaQuery.devicePixelRatioOf(context)).round();
    try {
      await ref
          .read(appLabelsProvider.notifier)
          .ensure({
            for (final d in data.lastSeven)
              for (final a in data.appsOn(d)) a.packageName,
            for (final a in data.appsThisWeek) a.packageName,
          }, px)
          .timeout(_labelsWait);
    } on TimeoutException {
      // The names come in later; the figures show now.
    }
    if (mounted && !_labelsAsked) setState(() => _labelsAsked = true);
  }

  /// The day shown at the top: the picked one while it is still among the
  /// seven days and has figures, otherwise today.
  UsageDay _picked(ScreenTime data) {
    final on = _pickedOn;
    if (on == null) return data.today;
    for (final d in data.lastSeven) {
      if (d.day == on && data.isKnown(d)) return d;
    }
    return data.today;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final async = ref.watch(screenTimeDataProvider);
    final data = async.value;
    final labels = ref.watch(appLabelsProvider);
    final picked = data == null ? null : _picked(data);
    final isToday = data != null && identical(picked, data.today);
    final apps = data == null || picked == null
        ? const <AppUse>[]
        : (_span == AppsSpan.today ? data.appsOn(picked) : data.appsThisWeek);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 120),
          children: [
            const LoopdPageHeader(title: 'Screen time'),
            const SizedBox(height: LoopdSpace.xl),
            if (async.hasError && data == null)
              const LoopdErrorNote('Screen time could not be read. Go back and open it again.')
            else if (data == null || !_labelsAsked)
              // Shimmers until the figures and the apps' names are read.
              const _Loading()
            else if (picked != null) ...[
              DayPanel(day: picked, isToday: isToday),
              const SizedBox(height: LoopdSpace.xl),
              WeekPanel(
                data: data,
                picked: picked,
                // Picking a day shows its apps, even from This week (owner).
                onPick: (day) => setState(() {
                  _pickedOn = identical(day, data.today) ? null : day.day;
                  _span = AppsSpan.today;
                }),
              ),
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
                        Text(switch (_span) {
                          AppsSpan.today when isToday => 'Since midnight',
                          AppsSpan.today => screenTimeDayName(picked.day),
                          AppsSpan.week => '${screenTimeDay(data.weekStart)} to today',
                        }, style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  AppsSpanSwitch(
                    span: _span,
                    dayLabel: isToday ? 'Today' : screenTimeWeekday(picked.day),
                    onChanged: (span) => setState(() => _span = span),
                  ),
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

/// Screen time while it reads: the same cards as the page, in the same
/// places, with grey shapes in them (owner, 31 Dec 2026).
class _Loading extends StatelessWidget {
  const _Loading();

  /// How tall the grey bars are: any shape a day or a week could have.
  static const _hours = [2, 2, 2, 2, 2, 4, 10, 22, 34, 18, 12, 20, 40, 26, 14, 18, 24, 30, 44, 56, 48, 36, 20, 8];
  static const _days = [84, 110, 70, 130, 96, 118, 76];

  static Widget _bars(List<int> heights, {required double gap, required double tall}) => SizedBox(
    height: tall,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, height) in heights.indexed) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(child: LoopdSkeleton(height: height.toDouble(), radius: 2)),
        ],
      ],
    ),
  );

  static Widget _ends(double left, double right, {double height = 12}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      LoopdSkeleton.line(width: left, height: height),
      LoopdSkeleton.line(width: right, height: height),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final line = Border.all(color: context.colors.line);
    Widget card({required EdgeInsets padding, required double radius, required List<Widget> children}) => Container(
      padding: padding,
      decoration: BoxDecoration(border: line, borderRadius: BorderRadius.circular(radius)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
    return LoopdShimmer(
      key: ScreenTimeScreen.loadingKey,
      label: 'Loading screen time',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The day: its total and its hours.
          card(
            padding: const EdgeInsets.all(LoopdSpace.xl),
            radius: 26,
            children: [
              _ends(52, 78),
              const SizedBox(height: 14),
              const LoopdSkeleton.line(width: 170, height: 38),
              const SizedBox(height: 23),
              _bars(_hours, gap: 2, tall: 56),
              const SizedBox(height: 10),
              const LoopdSkeleton.line(height: 8),
            ],
          ),
          const SizedBox(height: LoopdSpace.xl),
          // The last seven days.
          card(
            padding: const EdgeInsets.all(18),
            radius: LoopdRadius.section,
            children: [
              _ends(96, 130, height: 14),
              const SizedBox(height: 18),
              _bars(_days, gap: 10, tall: 160),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var i = 0; i < _days.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    const Expanded(child: LoopdSkeleton.line(height: 10)),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              const LoopdSkeleton.line(height: 11),
              const SizedBox(height: 9),
              const LoopdSkeleton.line(width: 190, height: 11),
            ],
          ),
          const SizedBox(height: LoopdSpace.xl),
          // Most used, with its Today | This week switch.
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LoopdSkeleton.line(width: 72),
                    SizedBox(height: LoopdSpace.sm),
                    LoopdSkeleton.line(width: 92, height: 10),
                  ],
                ),
              ),
              LoopdSkeleton(width: 176, height: 44, radius: 22),
            ],
          ),
          const SizedBox(height: 10),
          card(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 6),
            radius: LoopdRadius.cardLarge,
            children: [
              for (final name in const [110.0, 84.0, 128.0, 96.0])
                SizedBox(
                  height: 64,
                  child: Row(
                    children: [
                      const LoopdSkeleton(width: 36, height: 36, radius: 10),
                      const SizedBox(width: LoopdSpace.md),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _ends(name, 48),
                            const SizedBox(height: 10),
                            const Row(
                              children: [
                                Expanded(child: LoopdSkeleton(height: 6, radius: 3)),
                                SizedBox(width: 28),
                                LoopdSkeleton.line(width: 44, height: 9),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
