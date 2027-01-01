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
import 'bus_ticket.dart';
import 'providers/tickets_providers.dart';
import 'ticket_page.dart' show phoneText;
import 'ticket_tone.dart';
import 'tickets_parts.dart';
import 'train_ticket.dart';

/// Today's "Trips this week" (mockup `Main.dc.html`, screen 1; proposal
/// section 3): every ticket in the next seven days. The soonest is its
/// ticket, as in the Tickets list (owner, 1 Jan 2027); the others are a row each.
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
    void open(Trip trip) => context.push(RoutePaths.ticketOver(trip.id));
    final first = trips.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Trips this week', style: LoopdType.small.copyWith(color: ticketTone(c, first).accent)),
        ),
        const SizedBox(height: 10),
        _Soonest(trip: first, now: now, onTap: () => open(first), onCall: call),
        if (trips.length > 1) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(LoopdSpace.lg),
            decoration: BoxDecoration(
              color: c.surfaceRaised,
              borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
            ),
            child: Column(
              children: [
                for (final (i, trip) in trips.skip(1).indexed) ...[
                  if (i > 0) Divider(height: 29, thickness: 1, color: c.line),
                  _TripRow(trip: trip, now: now, onTap: () => open(trip), onCall: call),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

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

/// The soonest trip, as its ticket in the Tickets list. On the travel day a
/// bus's number, platform and conductor are under it.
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
    final label = [
      '${train ? 'Train' : 'Bus'} ${trip.from} to ${trip.to}',
      '${_when(trip, now)}, ${awayText(trip.date, now)}',
      if (seat.isNotEmpty) seat,
      if (busDay.isNotEmpty) busDay,
      if (train && trip.extras.chartPrepared == true) 'chart prepared',
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoopdPressable(
          onTap: onTap,
          label: label,
          child: ExcludeSemantics(
            child: train ? TrainPass(trip: trip, now: now) : BusPass(trip: trip, now: now),
          ),
        ),
        if (busDay.isNotEmpty || phone != null) ...[
          const SizedBox(height: LoopdSpace.sm),
          Row(
            children: [
              Expanded(
                // The ticket above already reads it out.
                child: ExcludeSemantics(
                  child: Text(busDay, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                ),
              ),
              if (phone != null) _CallButton(phone: phone, onCall: onCall, colour: ticketTone(c, trip).accent),
            ],
          ),
        ],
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
                    decoration: BoxDecoration(
                      color: ticketTone(c, trip).solid,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TripIcon(kind: trip.kind, color: onTicketSolid, size: 20),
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
        if (phone != null) ...[
          const SizedBox(width: LoopdSpace.md),
          _CallButton(phone: phone, onCall: onCall, colour: ticketTone(c, trip).accent),
        ],
      ],
    );
  }
}

/// Call conductor: an outlined round button that opens the dialer.
class _CallButton extends StatelessWidget {
  const _CallButton({required this.phone, required this.onCall, required this.colour});

  final Color colour;
  final String phone;
  final void Function(String phone)? onCall;

  @override
  Widget build(BuildContext context) {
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
          border: Border.all(color: colour, width: 1.5),
        ),
        child: Icon(Icons.call_rounded, size: 18, color: colour),
      ),
    );
  }
}
