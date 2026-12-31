import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/card_bills/card_bills.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_typography.dart';
import 'bill_path.dart';
import 'short_dates.dart';
import 'wallet_card.dart';

const _white = Color(0xFFFFFFFF);
const _ink = Color(0xFF14161F);
const _soft = Color(0xD6FFFFFF);
const _line = [Color(0xFF7DD3FC), Color(0xFFC4A5FF), Color(0xFFF0ABFC)];
const _calendar = [Color(0xFF8B5CF6), Color(0xFFD946EF)];

/// Under an opened credit card with a billing date (mockup
/// `BillingDate.dc.html`, owner, 31 Dec 2026): when the bill running now
/// closes, its line growing day by day up to today, dotted from there to the
/// billing date, and what it reaches at this pace beside the last bill.
/// Violet, a colour no bank's card has, and the same in both themes.
class BillPanel extends StatefulWidget {
  const BillPanel({required this.item, required this.bill, required this.now, required this.drawn, super.key});

  final WalletItem item;
  final CardBill bill;
  final DateTime now;

  /// How much of the line is drawn, 0 to 1: it follows the card opening, and
  /// goes back with it.
  final double drawn;

  @override
  State<BillPanel> createState() => _BillPanelState();
}

class _BillPanelState extends State<BillPanel> with SingleTickerProviderStateMixin {
  static const _wait = 900;
  static const _drop = 700;
  static const _pulse = 2400;

  /// Then it rests, so an open card doesn't keep the screen drawing.
  static const _pulses = 3;
  static const _total = _wait + _drop + _pulse * _pulses;

  late final _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _total),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LoopdMotion.of(context).reduced) {
      _show.value = 1;
    } else if (_show.isDismissed) {
      _show.forward();
    }
  }

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (:item, :bill) = (item: widget.item, bill: widget.bill);
    final path = BillPath.of(bill, widget.now);
    final closes = path.closesIn == 1 ? '1 day' : '${path.closesIn} days';
    final count = item.expenses == 1 ? '1 expense' : '${item.expenses} expenses';
    final share = '${(item.share * 100).round()}% of your spending';
    final (pace, last) = (path.pacePaise, path.lastPaise);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: [
        'This bill closes in $closes, on ${shortDay(bill.due)}',
        formatRupees(bill.totalPaise),
        count,
        share,
        if (pace != null) 'At this pace it will reach about ${formatRupees(pace)}',
        if (last != null) 'Last bill ${formatRupees(last)}',
      ].join(', '),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [BoxShadow(color: Color(0x573B2A7A), blurRadius: 36, offset: Offset(0, 18))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: CustomPaint(
            painter: const _GlowPainter(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'This bill closes in',
                              style: LoopdType.small.copyWith(color: _soft, fontWeight: FontWeight.w600),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                closes,
                                style: LoopdType.amountLarge.copyWith(
                                  color: _white,
                                  fontSize: 36,
                                  letterSpacing: -1,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          '$count\n$share',
                          textAlign: TextAlign.end,
                          style: LoopdType.caption.copyWith(color: _soft, height: 1.55),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedBuilder(
                  animation: _show,
                  builder: (context, _) {
                    final ms = _show.value * _total - _wait;
                    final pulsing = ms > _drop && !_show.isCompleted;
                    return _Graph(
                      path: path,
                      due: bill.due,
                      drawn: widget.drawn,
                      drop: (ms / _drop).clamp(0, 1),
                      pulse: pulsing ? 0.5 - 0.5 * math.cos((ms - _drop) / _pulse * 2 * math.pi) : 0,
                    );
                  },
                ),
                if (pace != null || last != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                    child: _Pace(pace: pace, last: last),
                  )
                else
                  const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The violet, with a blue light top left and a pink one on the right.
class _GlowPainter extends CustomPainter {
  const _GlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.45, -1),
          end: Alignment(0.45, 1),
          colors: [Color(0xFF3B2A7A), Color(0xFF241A4E), Color(0xFF15102E)],
          stops: [0, 0.46, 1],
        ).createShader(all),
    );
    void light(Rect rect, Color colour) => canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(colors: [colour.withValues(alpha: 0.32), colour.withValues(alpha: 0)])
            .createShader(rect),
    );
    light(const Rect.fromLTWH(-70, -110, 260, 260), const Color(0xFF7DD3FC));
    light(Rect.fromLTWH(size.width - 210, -10, 290, 290), const Color(0xFFF0ABFC));
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => false;
}

class _Graph extends StatelessWidget {
  const _Graph({required this.path, required this.due, required this.drawn, required this.drop, required this.pulse});

  final BillPath path;
  final DateTime due;
  final double drawn;
  final double drop;
  final double pulse;

  static const _calendarWidth = 46.0;

  @override
  Widget build(BuildContext context) {
    // The labels sit on the drawing, so they grow with the text size only a little.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final fall = const Cubic(0.2, 1.2, 0.4, 1).transform(drop);
    return SizedBox(
      height: 154,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final today = _GraphPainter.point(path, width, path.growth.length);
          final half = scaler.scale(32);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _GraphPainter(path: path, drawn: drawn, pulse: pulse),
                    ),
                  ),
                ),
                Positioned(
                  left: today.dx.clamp(half + 8, width - _calendarWidth - 24 - half),
                  top: math.max(0, today.dy - 26 - scaler.scale(16)),
                  child: FractionalTranslation(
                    translation: const Offset(-0.5, 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(99)),
                      child: Text(
                        'Today',
                        style: LoopdType.small.copyWith(color: _ink, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 16,
                  child: Opacity(
                    opacity: drop,
                    child: Transform.translate(
                      offset: Offset(0, -26 * (1 - fall)),
                      child: Transform.rotate(angle: -0.17 * (1 - fall), child: _CalendarLeaf(due)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CalendarLeaf extends StatelessWidget {
  const _CalendarLeaf(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) => Container(
    width: _Graph._calendarWidth,
    height: 50,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: _white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 22, offset: Offset(0, 10))],
    ),
    child: Column(
      children: [
        Container(
          height: 17,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: const BoxDecoration(gradient: LinearGradient(colors: _calendar)),
          child: FittedBox(
            child: Text(
              shortMonth(day).toUpperCase(),
              style: LoopdType.micro.copyWith(
                color: _white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: FittedBox(
              child: Text('${day.day}', style: LoopdType.amount.copyWith(color: _ink, fontSize: 20)),
            ),
          ),
        ),
      ],
    ),
  );
}

class _GraphPainter extends CustomPainter {
  const _GraphPainter({required this.path, required this.drawn, required this.pulse});

  final BillPath path;
  final double drawn;
  final double pulse;

  static const _bottom = 126.0;
  static const _top = 40.0;
  static const _ticksTop = 135.0;

  /// Where the bill was at the end of [day] (1 is its first); 0 is its start.
  static Offset point(BillPath path, double width, int day) {
    final full = math.max(1, path.pacePaise ?? path.growth.last * 1.4);
    final paise = day == 0 ? 0 : path.growth[day - 1];
    return Offset(_x(path, width, day), _bottom - (_bottom - _top) * math.min(1, paise / full));
  }

  static double _x(BillPath path, double width, int day) => 20 + (width - 84) * day / path.days;

  @override
  void paint(Canvas canvas, Size size) {
    final points = [for (var day = 0; day <= path.growth.length; day++) point(path, size.width, day)];
    final end = points.last;
    final curve = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final (a, b) = (points[i - 1], points[i]);
      final middle = (a.dx + b.dx) / 2;
      curve.cubicTo(middle, a.dy, middle, b.dy, b.dx, b.dy);
    }
    final reach = Rect.fromLTRB(points.first.dx, _top, math.max(end.dx, points.first.dx + 1), _bottom);
    final shader = const LinearGradient(colors: _line, stops: [0, 0.55, 1]).createShader(reach);

    // The light under the line, coming in with it.
    canvas.drawPath(
      Path.from(curve)
        ..lineTo(end.dx, _bottom + 6)
        ..lineTo(points.first.dx, _bottom + 6)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _line[1].withValues(alpha: 0.5 * drawn),
            _line[1].withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTRB(reach.left, end.dy, reach.right, _bottom + 6)),
    );
    final metric = curve.computeMetrics().first;
    final shown = metric.extractPath(0, metric.length * drawn);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..shader = shader;
    canvas
      ..drawPath(
        shown,
        stroke
          ..strokeWidth = 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(
        shown,
        stroke
          ..strokeWidth = 3.6
          ..maskFilter = null,
      );

    // Dotted to the billing date, up to where it is heading.
    final dot = Paint()..color = _white.withValues(alpha: 0.7 * drawn);
    final goal = Offset(size.width - 66, path.pacePaise == null ? end.dy : _top + 3);
    final way = goal - end;
    for (var at = 14.0; at < way.distance; at += 7) {
      canvas.drawCircle(end + way * (at / way.distance), 1.2, dot);
    }
    // One mark a day, taller every fifth; the days gone are bright.
    for (var day = 0; day <= path.days; day++) {
      final tall = day % 5 == 0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(_x(path, size.width, day) - 1.2, tall ? _ticksTop : _ticksTop + 3, 2.4, tall ? 8 : 5),
          const Radius.circular(1.2),
        ),
        Paint()..color = _white.withValues(alpha: day <= path.growth.length ? 0.85 : 0.28),
      );
    }
    canvas
      ..drawCircle(end, 13, Paint()..color = _line[2].withValues(alpha: 0.2 + 0.3 * pulse))
      ..drawCircle(end, 6.5, Paint()..color = _white)
      ..drawCircle(end, 3, Paint()..color = _calendar.first);
  }

  @override
  bool shouldRepaint(_GraphPainter oldDelegate) =>
      oldDelegate.path != path || oldDelegate.drawn != drawn || oldDelegate.pulse != pulse;
}

/// "At this pace it will reach · About ₹22,800", beside the last bill.
class _Pace extends StatelessWidget {
  const _Pace({required this.pace, required this.last});

  final int? pace;
  final int? last;

  @override
  Widget build(BuildContext context) {
    final title = LoopdType.caption.copyWith(color: _soft, fontWeight: FontWeight.w600);
    Widget amount(String text, double size) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: LoopdType.amount.copyWith(color: _white, fontSize: size),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _white.withValues(alpha: 0.10)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (pace case final pace?)
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('At this pace it will reach', style: title),
                  amount('About ${formatRupees(pace)}', 20),
                ],
              ),
            ),
          if (pace != null && last != null) const SizedBox(width: 12),
          if (last case final last?)
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: pace == null ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  Text('Last bill', style: title),
                  amount(formatRupees(last), pace == null ? 20 : 15),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
