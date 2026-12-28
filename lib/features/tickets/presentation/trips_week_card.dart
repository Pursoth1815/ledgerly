import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/platform/journey_platform.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/tickets_providers.dart';
import 'ticket_page.dart';
import 'tickets_parts.dart';

/// Today's "Trips this week" (mockup `Main.dc.html`, screen 1; proposal
/// section 3): every ticket in the next seven days. The soonest is large,
/// with its route, when it leaves and its seat; the others are a row each.
/// A train shows its chart status once the railway SMS says so; a bus its
/// route, bus number and platform, and Call conductor once the travel-day
/// SMS has come. A tap opens the ticket. Nothing shows with no ticket this
/// week.
class TripsWeekCard extends ConsumerWidget {
  const TripsWeekCard({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = clock();
    final trips = tripsThisWeek(ref.watch(tripsProvider).value ?? const [], now);
    if (trips.isEmpty) return const SizedBox.shrink();
    final journeys = ref.read(journeyPlatformProvider);
    final call = journeys.isAvailable ? journeys.dial : null;
    void open(Trip trip) => context.go(RoutePaths.ticket(trip.id));
    final first = trips.first;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: c.travelTint, borderRadius: BorderRadius.circular(LoopdRadius.section)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Trips this week', style: LoopdType.small.copyWith(color: c.travel)),
                ),
              ),
              if (first.kind == TripKind.train && first.extras.chartPrepared == true)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: c.travel, borderRadius: BorderRadius.circular(999)),
                  child: Text('Chart prepared', style: LoopdType.caption.copyWith(color: c.onAccent)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _Soonest(trip: first, now: now, onTap: () => open(first), onCall: call),
          for (final trip in trips.skip(1)) ...[
            const SizedBox(height: 14),
            Container(height: 1, color: c.travel.withValues(alpha: 0.25)),
            const SizedBox(height: 14),
            _TripRow(trip: trip, now: now, onTap: () => open(trip), onCall: call),
          ],
        ],
      ),
    );
  }
}

/// The route line's widest: about four dashes either side of the train or
/// bus, as in the mockup.
const double _routeLine = 104;

/// "Thu 19 Nov · 23:30", or the day alone with no time.
String _when(Trip trip, DateTime now) =>
    [tripDay(trip.date, now), if (trip.departMinute case final minute?) departText(minute)].join(' · ');

/// "12653 · SL · S7 / 80" for a train; "Route 700A · Seat 14" for a bus.
String _seat(Trip trip) => trip.kind == TripKind.train
    ? [?trip.number, ?seatText(trip)].join(' · ')
    : [if (trip.number case final number?) 'Route $number', ?seatText(trip)].join(' · ');

/// What the travel-day SMS added to a bus: "Bus TN00N0000 · Platform 4".
String _busDay(Trip trip) => [
  if (trip.extras.vehicle case final vehicle?) 'Bus $vehicle',
  if (trip.extras.platform case final platform?) 'Platform $platform',
].join(' · ');

/// The soonest trip, large: the route with the train or bus between, then
/// when it leaves and the seat.
class _Soonest extends StatelessWidget {
  const _Soonest({required this.trip, required this.now, required this.onTap, required this.onCall});

  final Trip trip;
  final DateTime now;
  final VoidCallback onTap;
  final void Function(String phone)? onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final train = trip.kind == TripKind.train;
    final seat = _seat(trip);
    final busDay = train ? '' : _busDay(trip);
    final phone = train ? null : trip.extras.conductorPhone;
    // Each end at most a third of the width; the dashes fill the rest.
    Widget place(String text, {required bool start, required double width}) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width / 3),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: start ? Alignment.centerLeft : Alignment.centerRight,
        child: Text(text, style: LoopdType.display.copyWith(color: c.textPrimary, fontSize: 28, letterSpacing: -0.5)),
      ),
    );
    final label = [
      '${train ? 'Train' : 'Bus'} ${trip.from} to ${trip.to}',
      '${_when(trip, now)}, ${awayText(trip.date, now)}',
      if (seat.isNotEmpty) seat,
      if (busDay.isNotEmpty) busDay,
      if (train && trip.extras.chartPrepared == true) 'chart prepared',
    ].join(', ');
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              place(trip.from, start: true, width: constraints.maxWidth),
              // As in the mockup: a short line, a few dashes either side,
              // centred between the two ends.
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _routeLine),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm),
                      child: Row(
                        children: [
                          Expanded(child: _Dashes(color: c.travel)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: TripIcon(kind: trip.kind, color: c.travel, size: 22),
                          ),
                          Expanded(child: _Dashes(color: c.travel)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              place(trip.to, start: false, width: constraints.maxWidth),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: LoopdSpace.md,
          runSpacing: 2,
          children: [
            Text.rich(
              TextSpan(
                text: _when(trip, now),
                style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                children: [
                  TextSpan(
                    text: ' · ${awayText(trip.date, now)}',
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            if (seat.isNotEmpty)
              Text(
                seat,
                style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
              ),
          ],
        ),
        if (busDay.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            busDay,
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
      ],
    );
    final pressable = LoopdPressable(
      onTap: onTap,
      label: label,
      child: ExcludeSemantics(child: details),
    );
    if (phone == null) return pressable;
    return Row(
      children: [
        Expanded(child: pressable),
        const SizedBox(width: LoopdSpace.md),
        _CallButton(phone: phone, onCall: onCall),
      ],
    );
  }
}

/// Each later trip: the train or bus in a tile, the route and day, and what
/// is known about it.
class _TripRow extends StatelessWidget {
  const _TripRow({required this.trip, required this.now, required this.onTap, required this.onCall});

  final Trip trip;
  final DateTime now;
  final VoidCallback onTap;
  final void Function(String phone)? onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final train = trip.kind == TripKind.train;
    final title = [
      if (!train && trip.operator != null) trip.operator! else '${trip.from} → ${trip.to}',
      tripDay(trip.date, now),
    ].join(' · ');
    // As in the mockup: a bus's route number, bus and platform; a train's
    // number, class and berth, and its chart.
    final sub = [
      if (trip.departMinute case final minute?) departText(minute),
      if (train) ...[
        if (_seat(trip) case final seat when seat.isNotEmpty) seat,
        if (trip.extras.chartPrepared == true) 'Chart prepared',
      ] else ...[
        if (trip.number case final number?) 'Route $number',
        if (_busDay(trip) case final day when day.isNotEmpty) day,
      ],
    ].join(' · ');
    final phone = train ? null : trip.extras.conductorPhone;
    return Row(
      children: [
        Expanded(
          child: LoopdPressable(
            onTap: onTap,
            label: '${train ? 'Train' : 'Bus'}, $title, $sub',
            child: ExcludeSemantics(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.travel, borderRadius: BorderRadius.circular(12)),
                    child: TripIcon(kind: trip.kind, color: c.onAccent, size: 20),
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                        if (sub.isNotEmpty)
                          Text(
                            sub,
                            style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (phone != null) ...[const SizedBox(width: LoopdSpace.md), _CallButton(phone: phone, onCall: onCall)],
      ],
    );
  }
}

/// Call conductor: an outlined round button that opens the dialer.
class _CallButton extends StatelessWidget {
  const _CallButton({required this.phone, required this.onCall});

  final String phone;
  final void Function(String phone)? onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final call = onCall;
    return LoopdPressable(
      key: ValueKey('trips-week-call-$phone'),
      onTap: call == null ? null : () => call(phone),
      label: 'Call conductor, ${phoneText(phone)}',
      child: Container(
        width: LoopdSize.minTouch,
        height: LoopdSize.minTouch,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c.travel, width: 1.5),
        ),
        child: Icon(Icons.call_rounded, size: 18, color: c.travel),
      ),
    );
  }
}

/// The dashed line on either side of the train or bus.
class _Dashes extends StatelessWidget {
  const _Dashes({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(height: 2, child: CustomPaint(painter: _DashesPainter(color)));
}

class _DashesPainter extends CustomPainter {
  const _DashesPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset((x + 4).clamp(0, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashesPainter oldDelegate) => oldDelegate.color != color;
}
