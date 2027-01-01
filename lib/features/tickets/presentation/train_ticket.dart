import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/travel/travel_types.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'ticket_page.dart' show referenceText, ticketCells;
import 'ticket_shape.dart';
import 'tickets_parts.dart';

const _white = Color(0xFFFFFFFF);
const _ink = Color(0xFF14110A);

/// The yellow of Indian station signs, and of your own berth.
const _sign = Color(0xFFFFCC1D);

/// A train ticket's sky, by when the train leaves (round 94, owner, 1 Jan
/// 2027), with the colours of everything on it.
enum TrainSky {
  morning(
    paper: [Color(0xFF1C67A6), Color(0xFF2A78B4), Color(0xFF155072), Color(0xFF0D3A56)],
    stops: [0, 0.4, 0.62, 1],
    glow: Color(0xFFD6F5EC),
    hill: Color(0xFF2C7F86),
    palm: Color(0xFF14555E),
    bridge: Color(0xFF2A6D80),
    rail: Color(0xFF8FD0D2),
    arch: Color(0xFF114354),
    window: Color(0xFF24506F),
    box: Color(0xFF0A2F47),
    edge: Color(0xFF8FD0D2),
    seat: Color(0xFF256E8C),
    pillow: Color(0xFF6DB6CF),
    plate: Color(0xFFD5EEF0),
    plateInk: Color(0xFF0D3A56),
    band: Color(0xFFB4532A),
    tone: (Color(0xFF155072), Color(0xFF4BA3DC)),
    view: [Color(0xFF7CC4EA), Color(0xFFFFE3A3)],
  ),
  evening(
    paper: [Color(0xFF6E2A72), Color(0xFFA33A54), Color(0xFF6A2350), Color(0xFF3B153C)],
    stops: [0, 0.42, 0.62, 1],
    glow: Color(0xFFFF9A4D),
    hill: Color(0xFF7B2A55),
    palm: Color(0xFF3F1638),
    bridge: Color(0xFF702A56),
    rail: Color(0xFFF0A06A),
    arch: Color(0xFF3B153C),
    window: Color(0xFFFFD666),
    box: Color(0xFF34112F),
    edge: Color(0xFFF0A06A),
    seat: Color(0xFF8A3A63),
    pillow: Color(0xFFC77A9C),
    plate: Color(0xFFF9DCE4),
    plateInk: Color(0xFF4A1B3F),
    band: Color(0xFFB4532A),
    tone: (Color(0xFFA33A54), Color(0xFFF0728F)),
    view: [Color(0xFFB65A86), Color(0xFFFFC46B)],
  ),
  night(
    paper: [Color(0xFF2C62CF), Color(0xFF1D45A4), Color(0xFF0F2566)],
    stops: [0, 0.45, 1],
    glow: null,
    hill: Color(0xFF15347F),
    palm: Color(0xFF0F2768),
    bridge: Color(0xFF1D3F92),
    rail: Color(0xFF5B7CCB),
    arch: Color(0xFF0B1E52),
    window: Color(0xFFFFD666),
    box: Color(0xFF0B1C52),
    edge: Color(0xFF6F92E6),
    seat: Color(0xFF3E63BE),
    pillow: Color(0xFF7D9BE4),
    plate: Color(0xFFC9D8F7),
    plateInk: Color(0xFF0F2566),
    band: Color(0xFFC9303B),
    tone: (Color(0xFF1D45A4), Color(0xFF6F92E6)),
    view: [Color(0xFF0F2566), Color(0xFF3E63BE)],
  );

  const TrainSky({
    required this.paper,
    required this.stops,
    required this.glow,
    required this.hill,
    required this.palm,
    required this.bridge,
    required this.rail,
    required this.arch,
    required this.window,
    required this.box,
    required this.edge,
    required this.seat,
    required this.pillow,
    required this.plate,
    required this.plateInk,
    required this.band,
    required this.tone,
    required this.view,
  });

  /// Morning from 5:00, afternoon and evening from 12:00, night from 19:00.
  factory TrainSky.at(int? minute) => switch (minute) {
    null => night,
    >= 5 * 60 && < 12 * 60 => morning,
    >= 12 * 60 && < 19 * 60 => evening,
    _ => night,
  };

  final List<Color> paper;
  final List<double> stops;
  final Color? glow;
  final Color hill;
  final Color palm;
  final Color bridge;
  final Color rail;
  final Color arch;
  final Color window;
  final Color box;
  final Color edge;
  final Color seat;
  final Color pillow;
  final Color plate;
  final Color plateInk;
  final Color band;

  /// The ticket's own colour, and its bright shade, for what is around it.
  final (Color, Color) tone;

  /// Out of a seater's window.
  final List<Color> view;
}

/// The class as a word on the coach's plate; its code when it has none.
String trainClassName(String code) => switch (code) {
  'SL' => 'Sleeper',
  '1A' => '1 AC',
  '2A' => '2 AC',
  '3A' => '3 AC',
  '3E' => '3 AC eco',
  'CC' => 'Chair car',
  'EC' || 'EA' || 'EV' => 'Executive',
  '2S' => 'Seater',
  _ => code,
};

const _seaterClasses = {'2S', 'CC', 'EC', 'EA', 'EV'};

String _name(Trip trip) => ['Train', ?trip.number].join(' ');

/// The railway SMS says when the chart is prepared (6b).
String _status(Trip trip) => trip.extras.chartPrepared == true ? 'Chart prepared' : 'Booked';

/// "S7 · 35 UB": what is known of the place.
String? _place(Trip trip) {
  final seat = [?trip.seat, ?trip.berth].join(' ');
  final parts = [?trip.coach, if (seat.isNotEmpty) seat];
  return parts.isEmpty ? trip.travelClass : parts.join(' · ');
}

/// A train ticket in the Tickets list (39a and 39d): the station signs over
/// the train on its bridge, then when it leaves and where you sit.
class TrainPass extends StatelessWidget {
  const TrainPass({required this.trip, required this.now, super.key});

  final Trip trip;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final sky = TrainSky.at(trip.departMinute);
    final when = [tripDay(trip.date, now), if (trip.departMinute case final minute?) departText(minute)].join(' · ');
    return TicketPaper(
      colours: sky.paper,
      stops: sky.stops,
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 0),
            child: Column(
              children: [
                TicketKicker(text: _name(trip), status: _status(trip)),
                const SizedBox(height: LoopdSpace.md),
                _Signs(trip: trip, size: 22),
              ],
            ),
          ),
          _Scene(sky: sky, height: 106, moon: 186),
        ],
      ),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(18, 13, 18, 13),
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
            if (_place(trip) case final place?) ...[
              const SizedBox(width: LoopdSpace.sm),
              Text(
                place,
                style: LoopdType.small.copyWith(color: _white, fontWeight: FontWeight.w800),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A train ticket, opened (39b and 39e): the signs with both times, the
/// train, the coach's plate with your berth or seat lit, and the PNR.
class TrainTicket extends StatelessWidget {
  const TrainTicket({required this.trip, required this.now, required this.onArrival, super.key});

  final Trip trip;
  final DateTime now;
  final VoidCallback onArrival;

  @override
  Widget build(BuildContext context) {
    final sky = TrainSky.at(trip.departMinute);
    final status = _status(trip);
    final reference = trip.reference;
    final arrive = trip.arriveMinute;
    final time = LoopdType.heading.copyWith(color: _white, fontSize: 19);
    final hasSeat = trip.coach != null || trip.seat != null || trip.berth != null || trip.travelClass != null;
    return Semantics(
      container: true,
      label: [
        'Train ticket, ${trip.from} to ${trip.to}',
        status.toLowerCase(),
        if (trip.departMinute case final depart?) 'leaves ${departText(depart)}',
        if (arrive != null) 'arrives ${departText(arrive)}',
        for (final (key, value) in ticketCells(trip, now)) '$key $value',
        if (reference != null) 'PNR $reference',
      ].join(', '),
      child: TicketPaper(
        colours: sky.paper,
        stops: sky.stops,
        top: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 17, 20, 0),
              child: Column(
                children: [
                  ExcludeSemantics(
                    child: Column(
                      children: [
                        TicketKicker(text: _name(trip), status: status),
                        const SizedBox(height: 14),
                        _Signs(trip: trip, size: 28),
                      ],
                    ),
                  ),
                  const SizedBox(height: 9),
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
            _Scene(sky: sky, height: 126, moon: 284),
          ],
        ),
        bottom: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasSeat)
                  SizedBox(
                    height: 124,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (trip.coach != null || trip.travelClass != null) ...[
                          _Plate(sky: sky, coach: trip.coach, travelClass: trip.travelClass),
                          const SizedBox(width: LoopdSpace.sm),
                        ],
                        Expanded(
                          child: _Box(sky: sky, trip: trip),
                        ),
                      ],
                    ),
                  ),
                if (hasSeat && reference != null) const SizedBox(height: LoopdSpace.md),
                if (reference != null) TicketBox(child: TicketFact('PNR', referenceText(reference), code: true)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Both stations on yellow signs, as on their platforms. A long name typed
/// in place of a code gets smaller, so it never pushes the other one out.
class _Signs extends StatelessWidget {
  const _Signs({required this.trip, required this.size});

  final Trip trip;
  final double size;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      Widget sign(String text) => ConstrainedBox(
        constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: _sign,
              borderRadius: BorderRadius.circular(9),
              boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 14, offset: Offset(0, 6))],
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: _ink, width: 2),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                text,
                style: LoopdType.title.copyWith(color: _ink, fontSize: size, letterSpacing: 0.5, height: 1.25),
              ),
            ),
          ),
        ),
      );
      return Row(
        children: [
          sign(trip.from),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: CustomPaint(size: Size.fromHeight(2), painter: RouteDashes()),
            ),
          ),
          sign(trip.to),
        ],
      );
    },
  );
}

/// The coach, big, on a plate with its class, as painted beside the door.
class _Plate extends StatelessWidget {
  const _Plate({required this.sky, required this.coach, required this.travelClass});

  final TrainSky sky;
  final String? coach;
  final String? travelClass;

  @override
  Widget build(BuildContext context) => Container(
    width: 78,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: sky.plate, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(coach == null ? 'Class' : 'Coach', style: LoopdType.caption.copyWith(color: sky.plateInk)),
                  Text(
                    coach ?? travelClass!,
                    style: LoopdType.display.copyWith(color: sky.plateInk, fontSize: 33, letterSpacing: -1),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (travelClass case final travelClass?)
          ColoredBox(
            color: sky.band,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  trainClassName(travelClass),
                  style: LoopdType.caption.copyWith(color: _white, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Where you sit: your berth lit in its bay, your seat in a seater coach, or
/// only the number when the ticket doesn't say which berth it is.
class _Box extends StatelessWidget {
  const _Box({required this.sky, required this.trip});

  final TrainSky sky;
  final Trip trip;

  /// The berths of a bay: the three on the left, then the two at the side.
  static (List<String?>, List<String?>) _bay(String? travelClass) => switch (travelClass) {
    '1A' => (['UB', null, 'LB'], const []),
    '2A' => (['UB', null, 'LB'], ['SU', null, 'SL']),
    _ => (['UB', 'MB', 'LB'], ['SU', null, 'SL']),
  };

  @override
  Widget build(BuildContext context) {
    final (left, side) = _bay(trip.travelClass);
    final Widget inside;
    if (_seaterClasses.contains(trip.travelClass) && trip.seat != null) {
      inside = FittedBox(
        fit: BoxFit.scaleDown,
        child: _Seats(sky: sky, seat: trip.seat!, window: trip.berth == 'WS'),
      );
    } else if (trip.berth != null && (left.contains(trip.berth) || side.contains(trip.berth))) {
      Widget column(List<String?> berths) => Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final berth in berths)
            if (berth == null)
              const SizedBox(height: 26)
            else
              _Berth(sky: sky, berth: berth, seat: trip.seat, mine: berth == trip.berth),
        ],
      );
      inside = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 4, child: column(left)),
          if (side.isNotEmpty) ...[const SizedBox(width: 22), Expanded(flex: 3, child: column(side))],
        ],
      );
    } else {
      final cells = [
        if (trip.seat case final seat?) ('Seat', seat),
        if (trip.berth case final berth?) ('Berth', berth),
        // Nothing but the class or coach is known.
        if (trip.seat == null && trip.berth == null) ('Seat', '–'),
      ];
      inside = Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final (key, value) in cells)
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(key, style: LoopdType.caption.copyWith(color: _white)),
                    Text(value, style: LoopdType.display.copyWith(color: _sign, fontSize: 38, letterSpacing: -1)),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: sky.box,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: sky.edge.withValues(alpha: 0.5), width: 1.5),
      ),
      child: inside,
    );
  }
}

/// A berth with its pillow; yours is lit, with its number.
class _Berth extends StatelessWidget {
  const _Berth({required this.sky, required this.berth, required this.seat, required this.mine});

  final TrainSky sky;
  final String berth;
  final String? seat;
  final bool mine;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: mine ? _sign : sky.seat, borderRadius: BorderRadius.circular(8)),
    child: Row(
      children: [
        Container(
          width: 17,
          decoration: BoxDecoration(
            color: mine ? const Color(0xFFFFF3C4) : sky.pillow,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              mine ? [?seat, berth].join(' ') : berth,
              style: LoopdType.caption.copyWith(
                color: mine ? _ink : _white,
                fontSize: mine ? 15 : 12,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// A row of a seater coach with your seat lit, beside its window when the
/// ticket says it is one.
class _Seats extends StatelessWidget {
  const _Seats({required this.sky, required this.seat, required this.window});

  final TrainSky sky;
  final String seat;
  final bool window;

  @override
  Widget build(BuildContext context) {
    Widget chair({required bool mine}) => SizedBox(
      width: 56,
      height: 68,
      child: CustomPaint(
        painter: _SeatPainter(
          back: mine ? _sign : Color.lerp(sky.seat, sky.pillow, 0.3)!,
          side: mine ? const Color(0xFFE0A800) : sky.seat,
          head: mine ? const Color(0xFFFFF3C4) : sky.pillow,
        ),
        child: mine
            ? Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 18),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(seat, style: LoopdType.title.copyWith(color: _ink, fontSize: 22, height: 1.1)),
                ),
              )
            : null,
      ),
    );
    Widget other() => Transform.scale(scale: 0.86, alignment: Alignment.bottomCenter, child: chair(mine: false));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (window) ...[
          Container(
            width: 38,
            height: 66,
            margin: const EdgeInsets.only(bottom: 22, right: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sky.plate, width: 3),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky.view),
            ),
          ),
        ] else ...[
          other(),
          const SizedBox(width: 6),
        ],
        chair(mine: true),
        const SizedBox(width: 6),
        other(),
        if (window) other(),
      ],
    );
  }
}

class _SeatPainter extends CustomPainter {
  const _SeatPainter({required this.back, required this.side, required this.head});

  final Color back;
  final Color side;
  final Color head;

  @override
  void paint(Canvas canvas, Size size) {
    void part(double x, double y, double w, double h, double r, Color colour) => canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      Paint()..color = colour,
    );
    part(9, 0, 38, 16, 7, head);
    part(5, 11, 46, 44, 10, back);
    part(0, 36, 9, 30, 4.5, side);
    part(47, 36, 9, 30, 4.5, side);
    part(4, 52, 48, 16, 7, side);
  }

  @override
  bool shouldRepaint(_SeatPainter old) => old.back != back || old.side != side || old.head != head;
}

/// The train crossing its bridge under [sky], drawn 350 wide and scaled to
/// the ticket.
class _Scene extends StatelessWidget {
  const _Scene({required this.sky, required this.height, required this.moon});

  final TrainSky sky;
  final double height;

  /// Where the night's moon is, from the left.
  final double moon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: _ScenePainter.width / height,
      child: CustomPaint(painter: _ScenePainter(sky, height, moon)),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.sky, this.height, this.moon);

  static const width = 350.0;

  final TrainSky sky;
  final double height;
  final double moon;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(size.width / width);
    final h = height;
    // The top of the bridge.
    final base = h - 30;
    Paint fill(Color colour) => Paint()..color = colour;
    void box(double x, double y, double w, double h, double r, Color colour) =>
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), fill(colour));

    if (sky.glow case final glow?) {
      final rect = Rect.fromLTWH(0, 0, width, base);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [glow.withValues(alpha: 0), glow.withValues(alpha: 0.6)],
          ).createShader(rect),
      );
    }
    switch (sky) {
      case TrainSky.night:
        for (final (x, y, r) in const [(30, 20, 1.2), (86, 9, 1), (150, 24, 1.3), (205, 8, 1), (330, 30, 1.2)]) {
          canvas.drawCircle(Offset(x.toDouble(), y.toDouble()), r.toDouble(), fill(const Color(0xCCFFFFFF)));
        }
        canvas.drawPath(
          Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromCircle(center: Offset(moon, 22), radius: 14)),
            Path()..addOval(Rect.fromCircle(center: Offset(moon - 5, 17), radius: 13)),
          ),
          fill(const Color(0xFFFFF1C9)),
        );
      case TrainSky.morning:
        canvas
          ..drawCircle(Offset(146, base - 30), 44, fill(const Color(0x47FFE7B8)))
          ..drawCircle(Offset(146, base - 30), 25, fill(const Color(0xFFFFE3A3)));
        final bird = Paint()
          ..color = _white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (final (x, y, w) in const [(44.0, 30.0, 11.0), (78.0, 14.0, 9.0), (206.0, 22.0, 8.0)]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, y)
              ..relativeQuadraticBezierTo(w / 2, -w * 0.6, w, 0)
              ..relativeQuadraticBezierTo(w / 2, -w * 0.6, w, 0),
            bird,
          );
        }
      case TrainSky.evening:
        canvas
          ..drawCircle(Offset(150, base - 30), math.min(50, base - 30), fill(const Color(0x4DFFB36B)))
          ..drawCircle(Offset(150, base - 30), 31, fill(const Color(0xFFFFC46B)));
        const cloud = Color(0x8CFFD9A8);
        box(26, 26, 86, 5, 2.5, cloud);
        box(52, 36, 52, 4, 2, cloud);
        box(296, 10, 50, 5, 2.5, cloud);
    }

    canvas.drawPath(
      Path()
        ..moveTo(0, base - 12)
        ..quadraticBezierTo(46, base - 50, 98, base - 22)
        ..quadraticBezierTo(150, base + 6, 206, base - 32)
        ..quadraticBezierTo(262, base - 70, width, base - 18)
        ..lineTo(width, h)
        ..lineTo(0, h)
        ..close(),
      fill(sky.hill),
    );
    _palm(canvas, 318, base, 1);
    _palm(canvas, 336, base, 0.72);
    _palm(canvas, 22, base - 4, 0.62);

    box(0, base, width, 30, 0, sky.bridge);
    box(0, base - 3, width, 5, 0, sky.rail);
    for (var x = 6.0; x < width; x += 36) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          x,
          base,
          x + 26,
          h,
          topLeft: const Radius.circular(13),
          topRight: const Radius.circular(13),
        ),
        fill(sky.arch),
      );
    }

    const body = Color(0xFFC9D8F7);
    const stripe = Color(0xFFD43B45);
    const wheel = Color(0xFF0A1538);
    for (final x in const [-40.0, 55.0, 150.0]) {
      final y = base - 31;
      box(x, y, 92, 27, 4, body);
      box(x, y + 15, 92, 6, 0, stripe);
      for (var k = 0; k < 6; k++) {
        box(x + 8 + k * 13, y + 5, 8, 7, 1.5, sky.window);
      }
      box(x + 8, y + 27, 16, 4, 2, wheel);
      box(x + 68, y + 27, 16, 4, 2, wheel);
    }
    canvas
      ..save()
      ..translate(245, base - 33)
      ..drawPath(
        Path()
          ..lineTo(42, 0)
          ..cubicTo(55, 0, 66, 15, 68, 29)
          ..lineTo(0, 29)
          ..close(),
        fill(body),
      )
      ..drawPath(
        Path()
          ..moveTo(0, 17)
          ..lineTo(61, 17)
          ..lineTo(65, 23)
          ..lineTo(0, 23)
          ..close(),
        fill(stripe),
      )
      ..drawPath(
        Path()
          ..moveTo(40, 4)
          ..cubicTo(48, 5, 54, 10, 58, 16)
          ..lineTo(40, 16)
          ..close(),
        fill(const Color(0xFF14245C)),
      );
    box(8, 5, 22, 8, 2, sky.window);
    box(8, 29, 16, 4, 2, wheel);
    box(42, 29, 16, 4, 2, wheel);
    canvas.restore();
    // Its headlight, once the day is going.
    if (sky != TrainSky.morning) {
      const from = 311.0;
      canvas.drawPath(
        Path()
          ..moveTo(from, base - 8)
          ..lineTo(width + 10, base - 24)
          ..lineTo(width + 10, base + 2)
          ..close(),
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xD9FFE9A8), Color(0x00FFE9A8)])
              .createShader(Rect.fromLTRB(from, base - 24, width + 10, base + 2)),
      );
    }
  }

  void _palm(Canvas canvas, double x, double y, double scale) {
    canvas
      ..save()
      ..translate(x, y)
      ..scale(scale);
    final palm = Path()
      ..moveTo(-2, 0)
      ..lineTo(-1, -46)
      ..lineTo(2, -46)
      ..lineTo(4, 0)
      ..close();
    for (final (dx, dy) in const [
      (-22.0, 6.0),
      (-20.0, -6.0),
      (-12.0, -17.0),
      (0.0, -21.0),
      (12.0, -17.0),
      (20.0, -6.0),
      (22.0, 6.0),
    ]) {
      palm
        ..moveTo(0, -46)
        ..quadraticBezierTo(dx * 0.55, dy - 55, dx, dy - 46)
        ..quadraticBezierTo(dx * 0.45, dy * 0.4 - 46, 0, -44)
        ..close();
    }
    canvas
      ..drawPath(palm, Paint()..color = sky.palm)
      ..restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.sky != sky || old.height != height || old.moon != moon;
}
