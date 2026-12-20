import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/ledger/spending_trends.dart';
import '../../../core/routing/route_paths.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_glyph.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'category_sheet.dart';
import 'providers/expense_providers.dart';
import 'spending_parts.dart';
import 'spending_period.dart';

/// The Money tab's trends card under the spending card (round 47, B4,
/// owner, 19 Dec 2026): "Spending trends · See all", then three story rings
/// in the trends page's three colours: this month against last, the
/// category that moved the most, and the biggest weekday. A tap opens the
/// trends page. Hidden while nothing was ever spent.
class SpendingTrendsRow extends ConsumerWidget {
  const SpendingTrendsRow({required this.now, super.key});

  final DateTime now;

  static const rowKey = ValueKey('spending-trends-row');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final trends = ref.watch(spendingTrendsProvider(DateTime(now.year, now.month, now.day))).value;
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    if (trends != null && trends.isEmpty) return const SizedBox.shrink();
    // The rings' words are blank until they are read, so the card keeps its
    // height.
    final rings = trends == null ? null : _rings(trends, categories);
    return Padding(
      padding: const EdgeInsets.only(top: LoopdSpace.md),
      child: LoopdPressable(
        key: rowKey,
        label: trends == null
            ? 'Spending trends'
            : ['Spending trends. ${trendsLine(trends)}', for (final r in rings!.skip(1)) r.said].join('. '),
        onTap: () => context.push(RoutePaths.spendingTrends),
        child: Container(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 14, LoopdSpace.lg, LoopdSpace.lg),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
            border: Border.all(color: c.line),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Spending trends', style: LoopdType.small.copyWith(color: c.textMuted)),
                  ),
                  Text(
                    'See all',
                    style: LoopdType.small.copyWith(color: c.money, fontWeight: FontWeight.w800),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: c.money),
                ],
              ),
              const SizedBox(height: LoopdSpace.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, look) in _looks.indexed) ...[
                    if (i > 0) const SizedBox(width: LoopdSpace.sm),
                    Expanded(
                      child: _StoryRing(look: look, ring: rings?[i]),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The three rings' colours and icons, as the trends page's cards.
  static const _looks = [
    (colours: _MonthsCard.colours, icon: Icons.trending_up_rounded),
    (colours: _CategoriesCard.colours, icon: Icons.sell_outlined),
    (colours: _WeekdaysCard.colours, icon: Icons.calendar_today_rounded),
  ];

  static List<_Ring> _rings(SpendingTrends t, List<LedgerCategory> categories) {
    final change = t.changePaise;
    final short = _short(t.lastMonthDay);
    final month = change == null
        ? _Ring(formatRupees(t.soFarPaise), '${monthNames[t.today.month - 1].substring(0, 3)} so far', '')
        : change == 0
        ? _Ring('Same', 'as by $short', '')
        : _Ring('${change > 0 ? '▲' : '▼'} ${formatRupees(change.abs())}', 'than by $short', '');

    // The category that went up the most, else down the most, else the
    // biggest so far.
    final moved = t.mostUp ?? t.mostDown;
    final top = moved ?? t.categories.firstOrNull;
    final _Ring category;
    if (top == null) {
      category = const _Ring('Categories', 'Nothing yet', 'No categories this month yet');
    } else {
      final look = categoryLook(top.categoryId, categories);
      final moves = moved?.changePaise;
      final small = moves == null
          ? '${formatRupees(top.nowPaise)} so far'
          : '${moves > 0 ? '▲' : '▼'} ${formatRupees(moves.abs())}';
      category = _Ring(
        look.name,
        small,
        moves == null
            ? '${look.name} is the biggest, ${formatRupees(top.nowPaise)}'
            : '${look.name} ${moves > 0 ? 'up' : 'down'} ${formatRupees(moves.abs())}',
        icon: look.icon,
      );
    }

    final big = t.biggestWeekday;
    final weekday = big != null
        ? _Ring(weekdayNames[big - 1], 'your big day', '${weekdayNames[big - 1]} is your big day')
        : t.weekdayPaise.every((v) => v == null)
        ? const _Ring('Weekdays', 'from tomorrow', 'Weekdays show from tomorrow')
        : const _Ring('Weekdays', 'nothing yet', 'Nothing spent on these days yet');
    return [month, category, weekday];
  }
}

/// One ring's words: [big] and [small] under it, and what a screen reader
/// says for it; a category's own icon when it has one.
class _Ring {
  const _Ring(this.big, this.small, this.said, {this.icon});

  final String big;
  final String small;
  final String said;
  final String? icon;
}

/// A round gradient ring with a gap, its icon inside, and its words under
/// it.
class _StoryRing extends StatelessWidget {
  const _StoryRing({required this.look, required this.ring});

  final ({List<Color> colours, IconData icon}) look;
  final _Ring? ring;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final gradient = LinearGradient(
      begin: const Alignment(-0.5, -1),
      end: const Alignment(0.5, 1),
      colors: look.colours,
      stops: const [0, 0.55, 1],
    );
    final glyph = ring?.icon;
    return ExcludeSemantics(
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: gradient),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: gradient,
                border: Border.all(color: c.surface, width: 3),
              ),
              alignment: Alignment.center,
              child: glyph != null
                  ? LoopdGlyph(glyph, color: _white, size: 24)
                  : Icon(look.icon, size: 24, color: _white),
            ),
          ),
          const SizedBox(height: LoopdSpace.sm),
          Text(
            ring?.big ?? ' ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: LoopdType.label.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
          ),
          Text(
            ring?.small ?? ' ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: LoopdType.micro.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

/// "₹2,920 more than by 15 October", or this month so far when there is
/// nothing to compare with yet.
String trendsLine(SpendingTrends t) {
  final change = t.changePaise;
  final by = 'by ${_dayMonth(t.lastMonthDay)}';
  if (change == null) {
    final month = monthNames[t.today.month - 1];
    return t.soFarPaise == 0 ? 'Nothing spent in $month yet' : '$month so far ${formatRupees(t.soFarPaise)}';
  }
  if (change == 0) return 'The same as $by';
  return '${formatRupees(change.abs())} ${change > 0 ? 'more' : 'less'} than $by';
}

String _dayMonth(DateTime d) => '${d.day} ${monthNames[d.month - 1]}';
String _short(DateTime d) => '${d.day} ${monthNames[d.month - 1].substring(0, 3)}';

/// Spending trends (mockup `Trends.dc.html`, 5e; round 46, option A, story
/// cards, owner, 19 Dec 2026): three bold cards, one thing each. The last
/// six months, each category against the same days of last month, and an
/// average day of the week. It only shows; there are no limits or advice.
class SpendingTrendsPage extends ConsumerWidget {
  const SpendingTrendsPage({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = clock();
    final trendsAsync = ref.watch(spendingTrendsProvider(DateTime(now.year, now.month, now.day)));
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    final trends = trendsAsync.value;
    // Over the tabs, so there is no tab bar or capture button to leave room
    // for (owner, 19 Dec 2026).
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xxl, LoopdSpace.gutter, LoopdSpace.xxxl),
          children: [
            Row(
              children: [
                LoopdRoundButton(
                  icon: Icons.arrow_back_rounded,
                  label: 'Back',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Spending trends',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 26, letterSpacing: -0.4),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (trendsAsync.hasError && trends == null)
              const LoopdErrorNote('Spending trends could not be loaded. Go back and open them again.')
            else if (trends == null)
              const LoopdShimmer(
                label: 'Loading spending trends',
                child: Column(
                  children: [LoopdSkeletonCard(height: 330), SizedBox(height: 18), LoopdSkeletonCard(height: 440)],
                ),
              )
            else if (trends.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.xxl),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
                  border: Border.all(color: c.line),
                ),
                child: Text(
                  'Nothing is spent yet. Your trends show here once expenses are added.',
                  textAlign: TextAlign.center,
                  style: LoopdType.body.copyWith(color: c.textSecondary),
                ),
              )
            else ...[
              _MonthsCard(trends: trends),
              const SizedBox(height: 18),
              _CategoriesCard(trends: trends, categories: categories),
              const SizedBox(height: 18),
              _WeekdaysCard(trends: trends),
              if (trends.topShops.isNotEmpty) ...[
                const SizedBox(height: 18),
                _ShopsCard(trends: trends, categories: categories),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

const _white = Color(0xFFFFFFFF);
const _soft = Color(0xB8FFFFFF);
const _softer = Color(0xD9FFFFFF);

/// One bold gradient card with its small capital heading.
class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.heading, required this.colours, required this.shadow, required this.children});

  final String heading;
  final List<Color> colours;
  final Color shadow;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(LoopdSpace.xl),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: LinearGradient(
        begin: const Alignment(-0.5, -1),
        end: const Alignment(0.5, 1),
        colors: colours,
        stops: const [0, 0.55, 1],
      ),
      boxShadow: [BoxShadow(color: shadow, blurRadius: 40, offset: const Offset(0, 18))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(heading, style: LoopdType.caption.copyWith(color: _soft, letterSpacing: 0.6)),
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );
}

/// A pill on a story card.
class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: 6),
    decoration: BoxDecoration(
      color: strong ? const Color(0x29FFFFFF) : const Color(0x2E000000),
      borderRadius: BorderRadius.circular(LoopdRadius.pill),
      border: strong ? Border.all(color: const Color(0x38FFFFFF)) : null,
    ),
    child: Text(
      text,
      style: LoopdType.caption.copyWith(color: strong ? _white : _softer, fontWeight: strong ? FontWeight.w800 : null),
    ),
  );
}

/// Violet: this month so far over a line through the last six months, this
/// month dotted as it is not over, and the average month dashed.
class _MonthsCard extends StatelessWidget {
  const _MonthsCard({required this.trends});

  final SpendingTrends trends;

  /// Indigo, violet and plum, from the top left.
  static const colours = [Color(0xFF3730A3), Color(0xFF5B21B6), Color(0xFF9D174D)];

  @override
  Widget build(BuildContext context) {
    final t = trends;
    final month = monthNames[t.today.month - 1];
    final change = t.changePaise;
    final recorded = [
      for (final m in t.months)
        if (m.recorded) '${monthNames[m.month.month - 1]} ${formatRupees(m.paise)}',
    ];
    return _StoryCard(
      heading: 'MONTH BY MONTH',
      colours: colours,
      shadow: const Color(0x595B21B6),
      children: [
        Text('$month so far', style: LoopdType.label.copyWith(color: _softer)),
        const SizedBox(height: 2),
        Text(formatRupees(t.soFarPaise), style: LoopdType.amountLarge.copyWith(color: _white, fontSize: 42)),
        const SizedBox(height: 14),
        Semantics(
          container: true,
          label: 'Spending each month: ${recorded.join(', ')}',
          excludeSemantics: true,
          child: Column(
            children: [
              SizedBox(
                height: 130,
                width: double.infinity,
                child: CustomPaint(painter: _MonthsPainter(t.months, t.averagePaise)),
              ),
              const SizedBox(height: LoopdSpace.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final (i, m) in t.months.indexed)
                    SizedBox(
                      width: 40,
                      child: Text(
                        monthNames[m.month.month - 1].substring(0, 3),
                        textAlign: TextAlign.center,
                        style: LoopdType.caption.copyWith(
                          color: i == 5 ? _white : (m.recorded ? _soft : const Color(0x59FFFFFF)),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: LoopdSpace.sm,
          runSpacing: LoopdSpace.sm,
          children: [
            if (change != null)
              _Pill(
                change == 0
                    ? 'The same as by ${_short(t.lastMonthDay)}'
                    : '${change > 0 ? '▲' : '▼'} ${formatRupees(change.abs())} '
                          '${change > 0 ? 'more' : 'less'} than by ${_short(t.lastMonthDay)}',
                strong: true,
              ),
            if (t.averagePaise != null) _Pill('- - - average ${formatRupees(t.averagePaise!)}'),
          ],
        ),
      ],
    );
  }
}

class _MonthsPainter extends CustomPainter {
  _MonthsPainter(this.months, this.average);

  final List<MonthSpend> months;
  final int? average;

  @override
  void paint(Canvas canvas, Size size) {
    const side = 20.0;
    final step = (size.width - side * 2) / (months.length - 1);
    final top = [
      for (final m in months)
        if (m.recorded) m.paise,
      ?average,
    ].fold(0, math.max);
    final scale = top <= 0 ? 1.0 : top * 1.1;
    double x(int i) => side + i * step;
    double y(int paise) => size.height - 12 - paise / scale * (size.height - 24);
    final shown = [
      for (final (i, m) in months.indexed)
        if (m.recorded) (i, m.paise),
    ];

    if (average != null) {
      final ay = y(average!);
      _dashed(canvas, Offset(0, ay), Offset(size.width, ay), const Color(0x73FFFFFF), 1.2, 4, 4);
    }
    // The whole months: a line with a soft fill under it.
    final whole = shown.where((p) => p.$1 < months.length - 1).toList();
    if (whole.length > 1) {
      final line = Path()..moveTo(x(whole.first.$1), y(whole.first.$2));
      for (final p in whole.skip(1)) {
        line.lineTo(x(p.$1), y(p.$2));
      }
      final area = Path.from(line)
        ..lineTo(x(whole.last.$1), size.height)
        ..lineTo(x(whole.first.$1), size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), const [
            Color(0x8CF0ABFC),
            Color(0x00F0ABFC),
          ]),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = _white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    // This month, dotted from last month.
    final last = months.length - 1;
    if (whole.isNotEmpty && whole.last.$1 == last - 1) {
      _dashed(canvas, Offset(x(last - 1), y(whole.last.$2)), Offset(x(last), y(months[last].paise)), _white, 3, 2, 6);
    }
    for (final (i, paise) in shown) {
      final now = i == last;
      final centre = Offset(x(i), y(paise));
      canvas
        ..drawCircle(centre, now ? 7 : 4.5, Paint()..color = now ? const Color(0xFFDB2777) : const Color(0xFF5B21B6))
        ..drawCircle(
          centre,
          now ? 7 : 4.5,
          Paint()
            ..color = _white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }
  }

  static void _dashed(Canvas canvas, Offset a, Offset b, Color colour, double width, double dash, double gap) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final length = (b - a).distance;
    if (length == 0) return;
    final dir = (b - a) / length;
    for (var d = 0.0; d < length; d += dash + gap) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, length), paint);
    }
  }

  @override
  bool shouldRepaint(_MonthsPainter old) => old.months != months || old.average != average;
}

/// Orange into rose: what went up and down the most, then each category
/// this month so far with what it was by the same day of last month.
class _CategoriesCard extends StatelessWidget {
  const _CategoriesCard({required this.trends, required this.categories});

  final SpendingTrends trends;
  final List<LedgerCategory> categories;

  /// Orange, rose and pink.
  static const colours = [Color(0xFFC2410C), Color(0xFFE11D48), Color(0xFFBE185D)];

  @override
  Widget build(BuildContext context) {
    final t = trends;
    final compared = t.lastByNowPaise != null;
    final up = t.mostUp;
    final down = t.mostDown;
    String name(String id) => categoryLook(id, categories).name;
    final (first, second) = !compared
        ? (
            t.categories.isEmpty
                ? 'Nothing spent this month yet.'
                : '${name(t.categories.first.categoryId)} is the biggest so far.',
            null,
          )
        : up == null && down == null
        ? ('The same as by ${_dayMonth(t.lastMonthDay)}.', null)
        : up == null
        ? ('${name(down!.categoryId)} is down ${formatRupees(-down.changePaise!)}.', null)
        : (
            '${name(up.categoryId)} is up ${formatRupees(up.changePaise!)}.',
            down == null ? null : '${name(down.categoryId)} is down ${formatRupees(-down.changePaise!)}.',
          );
    final today = t.today.day;
    final days = today == 1 ? '1' : '1 to $today';
    final thenDays = t.lastMonthDay.day == 1 ? '1' : '1 to ${t.lastMonthDay.day}';
    final note = compared
        ? '$days ${monthNames[t.today.month - 1]}, against $thenDays ${monthNames[t.lastMonthDay.month - 1]}'
        : 'From ${_dayMonth(t.comparedFrom!)}, each category is set against the same days of the month before.';
    return _StoryCard(
      heading: compared ? 'THIS MONTH AGAINST LAST' : 'THIS MONTH SO FAR',
      colours: colours,
      shadow: const Color(0x4DE11D48),
      children: [
        Text.rich(
          TextSpan(
            text: first,
            children: [
              if (second != null)
                TextSpan(
                  text: '\n$second',
                  style: const TextStyle(color: _soft),
                ),
            ],
          ),
          style: LoopdType.title.copyWith(color: _white, fontSize: 24, height: 1.25),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          note,
          style: LoopdType.caption.copyWith(color: _soft, fontWeight: FontWeight.w600),
        ),
        if (t.categories.isNotEmpty) const SizedBox(height: 14),
        for (final (i, k) in t.categories.indexed) ...[
          if (i > 0) const SizedBox(height: LoopdSpace.sm),
          _CategoryRow(trend: k, category: categoryLook(k.categoryId, categories), by: _short(t.lastMonthDay)),
        ],
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.trend, required this.category, required this.by});

  final CategoryTrend trend;
  final LedgerCategory category;
  final String by;

  @override
  Widget build(BuildContext context) {
    final change = trend.changePaise;
    final now = formatRupees(trend.nowPaise);
    final then = trend.thenPaise == null ? null : formatRupees(trend.thenPaise!);
    final changeText = change == null
        ? null
        : change == 0
        ? 'Same'
        : '${change > 0 ? '▲' : '▼'} ${formatRupees(change.abs())}';
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: ['${category.name}, $now', if (then != null) 'by $by $then'].join(', '),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: 9),
        decoration: BoxDecoration(color: const Color(0x21FFFFFF), borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            CategoryTile(colour: category.colour, icon: category.icon, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.label.copyWith(color: _white, fontWeight: FontWeight.w800),
                  ),
                  if (then != null) Text('By $by $then', style: LoopdType.micro.copyWith(color: _soft)),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  now,
                  style: LoopdType.amount.copyWith(color: _white, fontSize: 14, fontWeight: FontWeight.w800),
                ),
                if (changeText != null)
                  Text(
                    changeText,
                    style: LoopdType.micro.copyWith(
                      fontWeight: FontWeight.w800,
                      color: change! > 0
                          ? const Color(0xFFFED7AA)
                          : change < 0
                          ? const Color(0xFFA7F3D0)
                          : _soft,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Green into teal: an average day of each weekday, the biggest one white.
class _WeekdaysCard extends StatelessWidget {
  const _WeekdaysCard({required this.trends});

  final SpendingTrends trends;

  /// Green, teal and sea blue.
  static const colours = [Color(0xFF047857), Color(0xFF0F766E), Color(0xFF0E7490)];

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final t = trends;
    final big = t.biggestWeekday;
    final values = t.weekdayPaise;
    final top = values.fold(0, (m, v) => math.max(m, v ?? 0));
    final none = values.every((v) => v == null);
    final (first, second) = none
        ? ('Each day of the week shows here from tomorrow.', null)
        : big == null
        ? ('Nothing spent on these days yet.', null)
        : ('${weekdayNames[big - 1]} is your big day.', '${formatRupees(values[big - 1]!)} on an average one.');
    return _StoryCard(
      heading: 'BY DAY OF THE WEEK',
      colours: colours,
      shadow: const Color(0x590D9488),
      children: [
        Text.rich(
          TextSpan(
            text: first,
            children: [
              if (second != null)
                TextSpan(
                  text: '\n$second',
                  style: const TextStyle(color: _soft),
                ),
            ],
          ),
          style: LoopdType.title.copyWith(color: _white, fontSize: 24, height: 1.25),
        ),
        if (!none) ...[
          const SizedBox(height: 14),
          Semantics(
            container: true,
            label:
                'An average day: '
                '${[for (var i = 0; i < 7; i++) '${weekdayNames[i]} ${values[i] == null ? 'none yet' : formatRupees(values[i]!)}'].join(', ')}',
            excludeSemantics: true,
            child: SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              values[i] == null ? '–' : formatRupees(values[i]!),
                              style: LoopdType.micro.copyWith(
                                color: const Color(0xE6FFFFFF),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: math.max(8, 112 * (top <= 0 ? 0 : (values[i] ?? 0) / top)),
                            decoration: BoxDecoration(
                              color: i + 1 == big ? _white : const Color(0x52FFFFFF),
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: LoopdSpace.sm),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _days[i],
                      textAlign: TextAlign.center,
                      style: LoopdType.caption.copyWith(
                        color: i + 1 == big ? _white : _soft,
                        fontWeight: i + 1 == big ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            t.weekdaysShort
                ? 'An average day since ${_dayMonth(t.weekdaysFrom)}'
                : 'An average day over the last 8 weeks',
            style: LoopdType.caption.copyWith(color: _soft, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}

/// Top shops (round 51, C, owner, 20 Dec 2026): the three shops paid most
/// this month so far as pillars, the first in the middle and tallest under a
/// crown. Fuel, Rent, Subscriptions, Insurance and Investments are left out.
/// A tap opens the shop's page.
class _ShopsCard extends StatelessWidget {
  const _ShopsCard({required this.trends, required this.categories});

  final SpendingTrends trends;
  final List<LedgerCategory> categories;

  /// Sky, blue and violet.
  static const colours = [Color(0xFF0369A1), Color(0xFF1D4ED8), Color(0xFF6D28D9)];

  static const _heights = [166.0, 126.0, 106.0];

  @override
  Widget build(BuildContext context) {
    final shops = trends.topShops;
    // Second, first, third, as on a podium.
    final order = [if (shops.length > 1) 1, 0, if (shops.length > 2) 2];
    final today = trends.today;
    Widget column(int rank, Widget Function(ShopSpending s) child) => Expanded(
      child: LoopdPressable(
        label:
            'Number ${rank + 1}, ${shops[rank].name}, ${formatRupees(shops[rank].paise)}, '
            '${_payments(shops[rank].count)}. Open',
        pressedScale: 1,
        onTap: () => context.push(RoutePaths.shop(shops[rank].key)),
        child: child(shops[rank]),
      ),
    );
    return _StoryCard(
      heading: 'TOP SHOPS',
      colours: colours,
      shadow: const Color(0x591D4ED8),
      children: [
        Text(
          '${shops.first.name} is your number one.',
          style: LoopdType.title.copyWith(color: _white, fontSize: 24, height: 1.25),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          '1 to ${_dayMonth(today)} · Fuel, Rent, Subscriptions, Insurance and Investments left out',
          style: LoopdType.caption.copyWith(color: _soft, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, rank) in order.indexed) ...[
              if (i > 0) const SizedBox(width: 14),
              column(
                rank,
                (s) => Column(
                  children: [
                    if (rank == 0) ...[
                      const CustomPaint(size: Size(26, 20), painter: _CrownPainter()),
                      const SizedBox(height: 6),
                    ],
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: LoopdCategoryColours.expenseAt(categoryLook(s.categoryId, categories).colour),
                        shape: BoxShape.circle,
                        border: Border.all(color: _softer, width: 3),
                      ),
                      child: Text(
                        s.name.characters.first.toUpperCase(),
                        style: LoopdType.bodyStrong.copyWith(color: CategoryTile.glyph, fontSize: 18),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: _heights[rank],
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: LoopdSpace.md),
                      decoration: BoxDecoration(
                        color: rank == 0 ? const Color(0x52FFFFFF) : const Color(0x2EFFFFFF),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatRupees(s.paise),
                              style: LoopdType.amount.copyWith(color: _white, fontSize: 15),
                            ),
                          ),
                          Text('${rank + 1}', style: LoopdType.title.copyWith(color: _softer, fontSize: 22)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: LoopdSpace.sm),
        ExcludeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, rank) in order.indexed) ...[
                if (i > 0) const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        shops[rank].name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LoopdType.small.copyWith(color: _white, fontWeight: FontWeight.w800),
                      ),
                      Text(_payments(shops[rank].count), style: LoopdType.micro.copyWith(color: _soft)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

String _payments(int count) => count == 1 ? '1 payment' : '$count payments';

/// A small gold crown over the first shop.
class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(2, 18)
      ..lineTo(24, 18)
      ..lineTo(22, 6)
      ..lineTo(17, 11)
      ..lineTo(13, 2)
      ..lineTo(9, 11)
      ..lineTo(4, 6)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = const Color(0xFFFDE68A))
      ..drawPath(
        path,
        Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => false;
}
