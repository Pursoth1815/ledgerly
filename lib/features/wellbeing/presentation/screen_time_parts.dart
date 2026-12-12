import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/platform/platform_api.g.dart';
import '../../../core/wellbeing/screen_time.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "Mon 7 Dec".
String screenTimeDay(DateTime day) => '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';

/// The line under the seven days (mockup 11, W3).
String screenTimeSummary(ScreenTime data) {
  final known = data.knownDays;
  const later = 'The comparison with last week starts once Loopd has two weeks.';
  if (known == 0) return 'No figures yet. They fill in as you use your phone.';
  if (known < 7) return '$known ${known == 1 ? 'day' : 'days'} so far. $later';
  final heaviest = data.heaviest;
  final heavy = heaviest == null
      ? ''
      : 'Heaviest day: ${identical(heaviest, data.today) ? 'today' : _weekdayNames[heaviest.day.weekday - 1]}.';
  final change = data.changeOnLastWeek;
  final compared = switch (change) {
    null => null,
    0 => 'The same as last week.',
    < 0 => '${-change}% less than last week.',
    _ => '$change% more than last week.',
  };
  return [compared ?? '', heavy, if (compared == null) later].where((s) => s.isNotEmpty).join(' ');
}

/// Today's teal card: the total, unlocks and the hour bars (mockup 11).
class TodayPanel extends StatelessWidget {
  const TodayPanel({required this.day, super.key});

  final UsageDay day;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final busiest = day.hours.fold(Duration.zero, (a, b) => b > a ? b : a);
    final busiestHour = busiest == Duration.zero ? null : day.hours.indexOf(busiest);
    String two(int h) => h.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(LoopdSpace.xl),
      decoration: BoxDecoration(color: c.wellbeingTint, borderRadius: BorderRadius.circular(26)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Today', style: LoopdType.small.copyWith(color: c.wellbeing)),
                    const SizedBox(height: 2),
                    Text(
                      screenTimeText(day.total),
                      style: LoopdType.amountLarge.copyWith(fontSize: 44, letterSpacing: -1, color: c.textPrimary),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: LoopdSpace.sm),
                child: Text(
                  '${day.unlocks} ${day.unlocks == 1 ? 'unlock' : 'unlocks'}',
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Semantics(
            label: busiestHour == null
                ? 'Screen time by hour today: none yet'
                : 'Screen time by hour today, busiest between ${two(busiestHour)}:00 and '
                      '${two((busiestHour + 1) % 24)}:00',
            child: ExcludeSemantics(
              child: SizedBox(
                height: 56,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var h = 0; h < 24; h++) ...[
                      if (h > 0) const SizedBox(width: 2),
                      Expanded(
                        child: Container(
                          height: busiest == Duration.zero
                              ? 2
                              : (day.hours[h].inMilliseconds / busiest.inMilliseconds * 56).clamp(2, 56).toDouble(),
                          decoration: BoxDecoration(
                            color: c.wellbeing,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final hour in const ['00', '06', '12', '18', '23'])
                  Text(hour, style: LoopdType.micro.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The last seven days, with today last (mockup 11; dashed days in W3).
class WeekPanel extends StatelessWidget {
  const WeekPanel({required this.data, super.key});

  final ScreenTime data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = data.lastSeven;
    final known = data.knownDays;
    final average = data.dailyAverage;
    final heaviest = data.heaviest;
    final top = heaviest?.total ?? Duration.zero;
    String name(UsageDay d) => identical(d, data.today) ? 'Today' : _weekdays[d.day.weekday - 1];
    final label = [
      for (final d in days)
        '${identical(d, data.today) ? 'today' : name(d)} '
            '${data.isKnown(d) ? screenTimeText(d.total) : 'no figures yet'}',
    ].join(', ');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(LoopdRadius.section),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Last 7 days', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                ),
              ),
              if (average != null)
                Text(
                  '${screenTimeText(average)} a day${known < 7 ? ' · $known ${known == 1 ? 'day' : 'days'}' : ''}',
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label: 'Daily screen time: $label',
            child: ExcludeSemantics(
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, d) in days.indexed) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: _DayBar(
                          day: d,
                          known: data.isKnown(d),
                          isToday: identical(d, data.today),
                          labelled: data.isKnown(d) && (identical(d, data.today) || identical(d, heaviest)),
                          top: top,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final (i, d) in days.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    // "Today" is a little wider than a bar: it shrinks
                    // rather than wrapping.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name(d),
                        maxLines: 1,
                        style: LoopdType.caption.copyWith(
                          color: identical(d, data.today) ? c.textPrimary : c.textMuted,
                          fontWeight: identical(d, data.today) ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            screenTimeSummary(data),
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.known,
    required this.isToday,
    required this.labelled,
    required this.top,
  });

  final UsageDay day;
  final bool known;
  final bool isToday;
  final bool labelled;
  final Duration top;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const radius = BorderRadius.vertical(top: Radius.circular(4));
    final Widget bar = known
        ? Container(
            height: top == Duration.zero
                ? 2
                : (day.total.inMilliseconds / top.inMilliseconds * 130).clamp(2, 130).toDouble(),
            decoration: BoxDecoration(color: isToday ? c.wellbeing : c.wellbeingSoft, borderRadius: radius),
          )
        : SizedBox(
            height: 18,
            width: double.infinity,
            child: CustomPaint(painter: LoopdDashedBorder(c.textMuted, 4)),
          );
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (labelled) ...[
          Text(
            screenTimeBarLabel(day.total),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: LoopdType.micro.copyWith(color: c.textSecondary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
        ],
        SizedBox(width: double.infinity, child: bar),
      ],
    );
  }
}

/// Today or This week, for the apps list (W4).
enum AppsSpan { today, week }

/// The Today | This week pill (W4).
class AppsSpanSwitch extends StatelessWidget {
  const AppsSpanSwitch({required this.span, required this.onChanged, super.key});

  final AppsSpan span;
  final ValueChanged<AppsSpan> onChanged;

  static ValueKey<String> keyOf(AppsSpan span) => ValueKey('screen-time-span-${span.name}');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(22)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, text) in const [(AppsSpan.today, 'Today'), (AppsSpan.week, 'This week')])
            LoopdPressable(
              key: keyOf(value),
              selected: span == value,
              label: text,
              onTap: () => onChanged(value),
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: span == value ? c.wellbeing : null,
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Text(text, style: LoopdType.small.copyWith(color: span == value ? c.onAccent : c.textSecondary)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The ranked apps, each with its icon, time, a bar and opens (mockup 11).
class AppsCard extends StatelessWidget {
  const AppsCard({required this.apps, required this.labels, super.key});

  final List<AppUse> apps;
  final Map<String, UsageAppInfo> labels;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final most = apps.isEmpty ? Duration.zero : apps.first.time;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
      ),
      child: apps.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Text(
                'No app was used for a minute yet.',
                style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
              ),
            )
          : Column(
              children: [
                for (final (i, app) in apps.indexed)
                  _AppRow(
                    app: app,
                    info: labels[app.packageName],
                    share: most == Duration.zero ? 0 : app.time.inMilliseconds / most.inMilliseconds,
                    divider: i < apps.length - 1,
                  ),
              ],
            ),
    );
  }
}

class _AppRow extends StatelessWidget {
  const _AppRow({required this.app, required this.info, required this.share, required this.divider});

  final AppUse app;
  final UsageAppInfo? info;
  final double share;
  final bool divider;

  /// "com.example.chat" shows as "chat" until Android gives its name.
  String get _name => info?.label ?? app.packageName.split('.').last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final time = screenTimeText(app.time);
    final opens = '${app.opens} ${app.opens == 1 ? 'open' : 'opens'}';
    return MergeSemantics(
      child: Semantics(
        label: '$_name, $time, $opens',
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            decoration: BoxDecoration(
              border: divider ? Border(bottom: BorderSide(color: c.line)) : null,
            ),
            child: Row(
              children: [
                AppIcon(name: _name, icon: info?.icon),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LoopdType.label.copyWith(color: c.textPrimary),
                            ),
                          ),
                          const SizedBox(width: LoopdSpace.sm),
                          Text(time, style: LoopdType.label.copyWith(color: c.textPrimary)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 6,
                              alignment: Alignment.centerLeft,
                              decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(3)),
                              child: FractionallySizedBox(
                                widthFactor: share.clamp(0.0, 1.0),
                                heightFactor: 1,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(color: c.wellbeing, borderRadius: BorderRadius.circular(3)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 62,
                            child: Text(
                              opens,
                              textAlign: TextAlign.right,
                              style: LoopdType.micro.copyWith(color: c.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ],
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

/// The app's own icon from the phone, or its first letter on a grey tile
/// (the mockups draw only letters).
class AppIcon extends StatelessWidget {
  const AppIcon({required this.name, required this.icon, this.size = 36, super.key});

  final String name;
  final Uint8List? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bytes = icon;
    if (bytes != null && bytes.isNotEmpty) {
      return SizedBox.square(
        dimension: size,
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          gaplessPlayback: true,
          errorBuilder: (context, _, _) => _letter(c),
        ),
      );
    }
    return _letter(c);
  }

  Widget _letter(LoopdColors c) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(size * 10 / 36)),
    child: Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w800),
    ),
  );
}
