import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/travel/travel_types.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'bus_plans.dart';
import 'ticket_page.dart' show isTnstcTicket, referenceText, ticketCells;
import 'ticket_shape.dart';
import 'tickets_parts.dart';

const _white = Color(0xFFFFFFFF);
const _ink = Color(0xFF14110A);
const _yours = Color(0xFFFFCC1D);
const _amber = Color(0xFFFFB020);
const _dark = Color(0xFF0C1512);
const _road = Color(0xFFF2B632);

/// The ticket's own green, and its bright shade, for what is around it.
const busTone = (Color(0xFF0B7355), Color(0xFF2CC79A));

const _paper = [Color(0xFF159A73), Color(0xFF0B7355), Color(0xFF053F33)];
const _stops = [0.0, 0.45, 1.0];

String _name(Trip trip) => ['Bus', ?trip.operator].join(' · ');

/// A bus ticket in the Tickets list (39a): where it goes, and its bus on the
/// road that runs along the cut.
class BusPass extends StatelessWidget {
  const BusPass({required this.trip, required this.now, super.key});

  final Trip trip;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final when = [tripDay(trip.date, now), if (trip.departMinute case final minute?) departText(minute)].join(' · ');
    final town = LoopdType.title.copyWith(color: _white, fontSize: 25, letterSpacing: -0.5, height: 1.25);
    Widget place(String text) => Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: town);
    return TicketPaper(
      colours: _paper,
      stops: _stops,
      scene: (canvas, size, cut) => _paintRoad(canvas, size, cut, trip, scale: 0.78, right: 14),
      top: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 186),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TicketKicker(text: _name(trip), status: 'Booked'),
              const SizedBox(height: 14),
              Padding(
                // Room for the bus.
                padding: const EdgeInsets.only(right: 150),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    place(busTown(trip.from).$1),
                    Row(
                      children: [
                        const Icon(Icons.arrow_forward_rounded, size: 20, color: _amber),
                        const SizedBox(width: 6),
                        Expanded(child: place(busTown(trip.to).$1)),
                      ],
                    ),
                    if (trip.travelClass ?? (trip.number == null ? null : 'Route ${trip.number}') case final tag?) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0x4D000000),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          busClassText(tag),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.caption.copyWith(color: _white),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(18, 21, 18, 11),
        child: Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: when,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                  children: [
                    TextSpan(
                      text: ' · ${awayText(trip.date, now)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                style: LoopdType.small.copyWith(color: _white),
              ),
            ),
            if (seatText(trip) case final seat?) ...[
              const SizedBox(width: LoopdSpace.sm),
              Text(
                seat,
                style: LoopdType.small.copyWith(color: _white, fontWeight: FontWeight.w800),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A bus ticket, opened (39c): the way and the times, the bus with its
/// number plate, then the bus from above with your seat lit, and what the
/// stand asks for.
class BusTicket extends StatelessWidget {
  const BusTicket({required this.trip, required this.now, required this.onArrival, super.key});

  final Trip trip;
  final DateTime now;
  final VoidCallback onArrival;

  @override
  Widget build(BuildContext context) {
    final cells = ticketCells(trip, now);
    final reference = trip.reference;
    final arrive = trip.arriveMinute;
    final seats = busSeats(trip.seat);
    // redBus and AbhiBus sell many makes of bus: no plan for them.
    final plan = isTnstcTicket(trip) ? busPlan(trip.travelClass, seats) : null;
    final travelClass = trip.travelClass == null ? null : busClassText(trip.travelClass!);
    final time = LoopdType.heading.copyWith(color: _white, fontSize: 19);
    // The seat has its own place below.
    final facts = [
      for (final cell in cells)
        if (cell.$1 != 'Seat') cell,
    ];
    final (title, detail) = plan == null
        ? (seats.length > 1 ? 'Your seats' : 'Your seat', travelClass)
        : seats.length > 1
        ? ('Your seats', 'Lit on the bus above')
        : busSeatPlace(plan, seats.single);

    Widget place(String text, {required bool start}) {
      final (town, stop) = busTown(text);
      final align = start ? TextAlign.start : TextAlign.end;
      return Column(
        crossAxisAlignment: start ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              town,
              style: LoopdType.title.copyWith(color: _white, fontSize: 26, letterSpacing: -0.6, height: 1.2),
            ),
          ),
          if (stop != null)
            Text(
              stop,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: align,
              style: LoopdType.caption.copyWith(color: _white),
            ),
        ],
      );
    }

    return Semantics(
      container: true,
      label: [
        'Bus ticket, ${trip.from} to ${trip.to}',
        'booked',
        ?trip.operator,
        ?travelClass,
        if (trip.departMinute case final depart?) 'leaves ${departText(depart)}',
        if (arrive != null) 'arrives ${departText(arrive)}',
        for (final (key, value) in cells) '$key $value',
        if (plan != null && seats.length == 1) '$title, $detail',
        if (trip.boardingPoint case final point?) 'Board at $point',
        if (reference != null) 'PNR $reference',
      ].join(', '),
      child: TicketPaper(
        colours: _paper,
        stops: _stops,
        scene: (canvas, size, cut) => _paintRoad(canvas, size, cut, trip, scale: 0.87),
        top: Padding(
          // Room for the bus.
          padding: const EdgeInsets.fromLTRB(20, 17, 20, 152),
          child: Column(
            children: [
              ExcludeSemantics(
                child: Column(
                  children: [
                    TicketKicker(text: _name(trip), status: 'Booked'),
                    const SizedBox(height: LoopdSpace.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final most = BoxConstraints(maxWidth: constraints.maxWidth * 0.42);
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ConstrainedBox(constraints: most, child: place(trip.from, start: true)),
                            const Expanded(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(LoopdSpace.md, 15, LoopdSpace.md, 0),
                                child: CustomPaint(size: Size.fromHeight(2), painter: RouteDashes()),
                              ),
                            ),
                            ConstrainedBox(constraints: most, child: place(trip.to, start: false)),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 3),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ExcludeSemantics(
                    child: Text(switch (trip.departMinute) {
                      final minute? => departText(minute),
                      null => '',
                    }, style: time),
                  ),
                  ArrivalTime(trip: trip, onTap: onArrival, style: time),
                ],
              ),
            ],
          ),
        ),
        bottom: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (plan != null) ...[
                  Text(
                    travelClass!,
                    style: LoopdType.small.copyWith(color: _white, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: LoopdSpace.sm),
                  CustomPaint(size: const Size.fromHeight(104), painter: BusPlanPainter(plan, seats)),
                  const SizedBox(height: LoopdSpace.md),
                ],
                if (seats.isNotEmpty) ...[
                  Row(
                    children: [
                      Container(
                        constraints: const BoxConstraints(minWidth: 74, maxWidth: 140, minHeight: 58),
                        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: LoopdSpace.xs),
                        decoration: BoxDecoration(color: _yours, borderRadius: BorderRadius.circular(16)),
                        child: Center(
                          widthFactor: 1,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              seats.join(', '),
                              style: LoopdType.title.copyWith(color: _ink, fontSize: 24, letterSpacing: -0.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: LoopdType.heading.copyWith(color: _white, fontSize: 17)),
                            if (detail != null) Text(detail, style: LoopdType.small.copyWith(color: _white)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: LoopdSpace.md),
                ],
                if (facts.isNotEmpty || trip.boardingPoint != null || reference != null)
                  TicketBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (facts.isNotEmpty)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [for (final (key, value) in facts) Flexible(child: TicketFact(key, value))],
                          ),
                        if (trip.boardingPoint case final point?) ...[
                          if (facts.isNotEmpty) const SizedBox(height: 10),
                          TicketFact('Board at', point, wraps: true),
                        ],
                        if (reference != null) ...[
                          if (facts.isNotEmpty || trip.boardingPoint != null)
                            Divider(height: 21, thickness: 1, color: _white.withValues(alpha: 0.25)),
                          TicketFact('PNR', referenceText(reference), code: true),
                        ],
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

/// The bus from above, front to the right, with [seats] lit: the door on
/// top, the steering wheel behind the glass at the bottom.
class BusPlanPainter extends CustomPainter {
  const BusPlanPainter(this.plan, this.seats);

  final BusPlan plan;
  final List<String> seats;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height);
    Paint fill(Color colour) => Paint()..color = colour;
    Paint stroke(Color colour, double width) => Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    RRect rounded(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));

    final body = RRect.fromLTRBAndCorners(
      1,
      1,
      w - 1,
      h - 1,
      topLeft: const Radius.circular(13),
      bottomLeft: const Radius.circular(13),
      topRight: const Radius.circular(24),
      bottomRight: const Radius.circular(24),
    );
    canvas
      ..drawRRect(body, fill(const Color(0xFF032B22)))
      ..drawRRect(body, stroke(const Color(0x8C7FE3C0), 1.5))
      // The windscreen, the door, and the driver's wheel.
      ..drawRRect(
        RRect.fromLTRBAndCorners(
          w - 13,
          17,
          w - 7,
          h - 17,
          topRight: const Radius.circular(6),
          bottomRight: const Radius.circular(6),
        ),
        fill(const Color(0xBF8FDCF5)),
      )
      ..drawLine(Offset(w - 36, 1), Offset(w - 18, 1), stroke(_yours, 3.4));
    final wheel = Offset(w - 27, h - 26);
    canvas
      ..drawCircle(wheel, 11, stroke(_white, 2.8))
      ..drawLine(wheel.translate(0, -10), wheel.translate(0, 10), stroke(_white, 2.6))
      ..drawLine(wheel, wheel.translate(-10, 0), stroke(_white, 2.6))
      ..drawCircle(wheel, 3.6, fill(_white));

    final rows = plan.rows;
    final lanes = rows.fold(5, (most, row) => math.max(most, row.$1.length + row.$2.length));
    final lane = (h - 18) / lanes;
    final step = (w - 56) / rows.length;
    final mine = <(String, Rect)>[];
    for (final (i, (left, right)) in rows.indexed) {
      final x = 10 + (rows.length - 1 - i) * step;
      for (final (at, seat) in [
        ...left.indexed,
        for (final (k, seat) in right.indexed) (lanes - right.length + k, seat),
      ]) {
        if (seat == '-') continue;
        final berth = seat.endsWith('B');
        // A lower berth reaches back beside the next row's seats.
        final long = seat.endsWith('LB');
        final cell = Rect.fromLTWH(
          long ? x - step : x,
          9 + at * lane,
          (long ? 2 * step : step) - 3,
          // Alone on its side, it is wider.
          plan.decks && at == 0 && left.length == 1 ? lane + 1 : lane - 3,
        );
        if (seats.contains(seat)) {
          mine.add((seat, berth ? cell.inflate(2) : Rect.fromCenter(center: cell.center, width: 28, height: 22)));
          continue;
        }
        canvas
          ..drawRRect(RRect.fromRectAndRadius(cell, Radius.circular(berth ? 5 : 4)), fill(const Color(0xB82FA57F)))
          ..drawRRect(
            berth
                ? rounded(cell.right - 13, cell.top + 3, 10, cell.height - 6, 3)
                : rounded(cell.left, cell.top, 4.5, cell.height, 2.2),
            fill(const Color(0xCCA9EBD2)),
          );
      }
    }
    for (final (seat, at) in mine) {
      final box = at.translate(0, at.top.clamp(3.0, h - at.height - 3) - at.top);
      canvas
        ..drawRRect(RRect.fromRectAndRadius(box.inflate(4), const Radius.circular(10)), fill(const Color(0x4DFFCC1D)))
        ..drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(7)), fill(_yours));
      _text(canvas, seat, box, LoopdType.label.copyWith(color: _ink, fontSize: 13.5, fontWeight: FontWeight.w800));
    }
  }

  @override
  bool shouldRepaint(BusPlanPainter old) => old.plan != plan || old.seats.join() != seats.join();
}

/// [text] in the middle of [box], smaller when it is too wide.
void _text(Canvas canvas, String text, Rect box, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style.copyWith(height: 1)),
    textDirection: TextDirection.ltr,
  )..layout();
  final scale = math.min(1.0, box.width / painter.width);
  canvas
    ..save()
    ..translate(box.center.dx, box.center.dy)
    ..scale(scale);
  painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  canvas.restore();
  painter.dispose();
}

/// The hills, the road along the [cut] with its yellow line, and the bus on
/// it: in the middle, or [right] from the edge.
void _paintRoad(Canvas canvas, Size size, double cut, Trip trip, {required double scale, double? right}) {
  final w = size.width;
  final across = w / 350;
  Path hill(void Function(Path path) shape) {
    final path = Path();
    shape(path);
    path
      ..lineTo(350, 80)
      ..lineTo(0, 80)
      ..close();
    return path.transform((Matrix4.translationValues(0, cut - 62, 0)..scaleByDouble(across, 1, 1, 1)).storage);
  }

  canvas
    ..drawPath(
      hill(
        (path) => path
          ..moveTo(0, 26)
          ..quadraticBezierTo(60, 0, 130, 20)
          ..quadraticBezierTo(200, 40, 350, 8),
      ),
      Paint()..color = const Color(0xFF0A6148),
    )
    ..drawPath(
      hill(
        (path) => path
          ..moveTo(0, 44)
          ..quadraticBezierTo(170, 26, 350, 40),
      ),
      Paint()..color = const Color(0xFF064A38),
    )
    ..drawRect(Rect.fromLTRB(0, cut - 16, w, cut + 16), Paint()..color = const Color(0xFF04382B));
  final line = Paint()
    ..color = _road
    ..strokeWidth = 4;
  for (var x = 22.0; x < w - 22; x += 41) {
    canvas.drawLine(Offset(x, cut), Offset(math.min(x + 24, w - 22), cut), line);
  }
  canvas
    ..save()
    ..translate(right == null ? (w - 190 * scale) / 2 : w - right - 190 * scale, cut + 7 - 172 * scale)
    ..scale(scale);
  _paintBus(
    canvas,
    BusFront.of(trip.travelClass),
    board: busTown(trip.to).$1.toUpperCase(),
    // The travel-day SMS brings the number; the operator until then.
    plate: trip.extras.vehicle ?? trip.operator ?? '',
  );
  canvas.restore();
}

/// The front of a bus, 190 by 172.
void _paintBus(Canvas canvas, BusFront front, {required String board, required String plate}) {
  Paint fill(Color colour) => Paint()..color = colour;
  void box(double x, double y, double w, double h, double r, Paint paint) =>
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), paint);
  Path lines(List<Offset> points) => Path()..addPolygon(points, true);
  final volvo = front == BusFront.volvo;
  final skirt = fill(volvo ? const Color(0xFF1C2B33) : const Color(0xFF14A37A));

  canvas.drawOval(
    Rect.fromCenter(center: const Offset(95, 166), width: 172, height: 12),
    fill(const Color(0x4D000000)),
  );
  for (final x in const [22.0, 140.0]) {
    box(x, 146, 28, 21, 5, fill(_dark));
  }
  for (final x in const [1.0, 176.0]) {
    box(x, 58, 13, 32, 5, fill(_dark));
  }
  box(12, 4, 166, 150, 20, fill(const Color(0xFFF4F1E6)));
  canvas
    ..drawRRect(
      RRect.fromLTRBAndCorners(
        12,
        112,
        178,
        154,
        bottomLeft: const Radius.circular(20),
        bottomRight: const Radius.circular(20),
      ),
      skirt,
    )
    ..drawRect(const Rect.fromLTRB(12, 104, 178, 112), fill(_road));

  // The lit board.
  const sign = Rect.fromLTWH(28, 12, 134, 24);
  box(28, 12, 134, 24, 6, fill(const Color(0xFF0A0A08)));
  _text(
    canvas,
    board,
    sign.deflate(7),
    LoopdType.code.copyWith(color: _amber, fontSize: 14, fontWeight: FontWeight.w600),
  );
  final dots = Paint()
    ..color = const Color(0x800A0A08)
    ..strokeWidth = 0.6;
  for (var x = sign.left; x < sign.right; x += 3) {
    canvas.drawLine(Offset(x, sign.top), Offset(x, sign.bottom), dots);
  }
  for (var y = sign.top; y < sign.bottom; y += 3) {
    canvas.drawLine(Offset(sign.left, y), Offset(sign.right, y), dots);
  }

  Paint glass(Rect rect) => Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFBFEBFF), Color(0xFF4F8FA8), Color(0xFF17404F)],
      stops: [0, 0.5, 1],
    ).createShader(rect);
  void pane(double x, double y, double w, double h, double r) => box(x, y, w, h, r, glass(Rect.fromLTWH(x, y, w, h)));
  final wiper = Paint()
    ..color = _dark
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round;
  final shine = fill(const Color(0x4DFFFFFF));
  switch (front) {
    case BusFront.sleeper:
      pane(22, 40, 146, 20, 6);
      final post = fill(const Color(0xFFF4F1E6));
      final curtain = fill(const Color(0xD9FFCC1D));
      canvas
        ..drawRect(const Rect.fromLTWH(44.5, 40, 3, 20), post)
        ..drawRect(const Rect.fromLTWH(142.5, 40, 3, 20), post)
        ..drawPath(lines(const [Offset(50, 43), Offset(63, 43), Offset(59, 57), Offset(50, 57)]), curtain)
        ..drawPath(lines(const [Offset(140, 43), Offset(127, 43), Offset(131, 57), Offset(140, 57)]), curtain);
      pane(22, 64, 146, 36, 7);
      canvas
        ..drawLine(const Offset(40, 99), const Offset(66, 72), wiper)
        ..drawLine(const Offset(112, 99), const Offset(138, 72), wiper)
        ..drawPath(lines(const [Offset(27, 90), Offset(44, 66), Offset(57, 66), Offset(33, 97)]), shine);
    case BusFront.seater || BusFront.volvo:
      if (volvo) {
        canvas.drawPath(
          Path()
            ..moveTo(22, 48)
            ..quadraticBezierTo(22, 40, 30, 40)
            ..lineTo(160, 40)
            ..quadraticBezierTo(168, 40, 168, 48)
            ..lineTo(168, 88)
            ..quadraticBezierTo(95, 104, 22, 88)
            ..close(),
          glass(const Rect.fromLTRB(22, 40, 168, 96)),
        );
      } else {
        pane(22, 42, 71, 54, 8);
        pane(97, 42, 71, 54, 8);
      }
      canvas
        ..drawLine(const Offset(34, 95), const Offset(62, 58), wiper)
        ..drawLine(const Offset(110, 95), const Offset(138, 58), wiper)
        ..drawPath(lines(const [Offset(26, 74), Offset(52, 44), Offset(67, 44), Offset(30, 88)]), shine);
  }

  for (final x in const [38.0, 152.0]) {
    canvas.drawCircle(
      Offset(x, 130),
      11,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0xFFFFF8DC), Color(0xFFFFD65C)])
            .createShader(Rect.fromCircle(center: Offset(x, 130), radius: 11)),
    );
  }
  if (plate.isEmpty) return;
  box(57, 122, 76, 18, 3.5, fill(_white));
  canvas.drawRRect(
    RRect.fromRectAndRadius(const Rect.fromLTWH(57, 122, 76, 18), const Radius.circular(3.5)),
    Paint()
      ..color = _dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4,
  );
  _text(
    canvas,
    plate,
    const Rect.fromLTWH(61, 122, 68, 18),
    LoopdType.code.copyWith(color: _dark, fontSize: 11, fontWeight: FontWeight.w600),
  );
}
