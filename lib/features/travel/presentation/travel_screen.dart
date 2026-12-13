import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_paths.dart';
import '../../../core/travel/travel_engine.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_swipe_action.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/travel_providers.dart';
import 'travel_parts.dart';

/// The Travel tab (mockup `Travel.dc.html`, 6): upcoming trips as passes,
/// soonest first, with planned trips dashed; then earlier trips in a short
/// list. All, Train and Bus filter both. A trip that is over can't be
/// changed; swipe it left to delete it.
class TravelScreen extends ConsumerStatefulWidget {
  const TravelScreen({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  ConsumerState<TravelScreen> createState() => _TravelScreenState();
}

class _TravelScreenState extends ConsumerState<TravelScreen> {
  void _open(Trip trip) {
    context.push(trip.planned ? RoutePaths.plannedTrip(trip.id) : RoutePaths.ticket(trip.id));
  }

  Future<void> _delete(Trip trip) async {
    final travel = ref.read(travelEngineProvider);
    final gone = await travel.delete(trip.id);
    if (!mounted) return;
    showLoopdToast(
      context,
      gone.planned ? 'Deleted planned trip' : 'Deleted ticket',
      action: 'Undo',
      onAction: () => travel.restore(gone),
      kind: LoopdToastKind.deleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = widget.clock();
    final tripsAsync = ref.watch(tripsProvider);
    final filter = ref.watch(travelShowsProvider);
    final shown = [
      for (final trip in tripsAsync.value ?? const <Trip>[])
        if (filter == null || trip.kind == filter) trip,
    ];
    final (:upcoming, :earlier) = splitTrips(shown, now);
    Widget heading(String text) => Semantics(
      header: true,
      child: Text(text, style: LoopdType.small.copyWith(color: c.textMuted)),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Room at the bottom for the capture button.
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, 28, LoopdSpace.gutter, 116),
          children: [
            // No Add trip button: the + button adds a trip on this tab
            // (owner, 6 Dec 2026).
            Semantics(
              container: true,
              header: true,
              child: Text('Travel', style: LoopdType.display.copyWith(color: c.textPrimary)),
            ),
            const SizedBox(height: 14),
            LoopdSegmented<TripKind?>(
              segments: [
                LoopdSegment(value: null, label: 'All', color: c.travel),
                LoopdSegment(value: TripKind.train, label: 'Train', color: c.travel),
                LoopdSegment(value: TripKind.bus, label: 'Bus', color: c.travel),
              ],
              selected: filter,
              onChanged: (kind) => ref.read(travelShowsProvider.notifier).set(kind),
            ),
            const SizedBox(height: 18),
            if (tripsAsync.hasError)
              const LoopdErrorNote('Trips could not be loaded. Switch tabs and come back.')
            else if (!tripsAsync.hasValue)
              const LoopdShimmer(
                label: 'Loading trips',
                child: Column(
                  children: [LoopdSkeleton.card(height: 150), SizedBox(height: 10), LoopdSkeleton.card(height: 150)],
                ),
              )
            else ...[
              heading('Upcoming'),
              const SizedBox(height: 10),
              if (upcoming.isEmpty)
                _Empty(filter: filter)
              else
                for (final (i, trip) in upcoming.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _TripPass(trip: trip, now: now, onTap: () => _open(trip), onDelete: () => _delete(trip)),
                ],
              if (earlier.isNotEmpty) ...[
                const SizedBox(height: 18),
                heading('Earlier'),
                const SizedBox(height: 10),
                // Each trip is its own card, so a swipe moves the whole
                // card (owner, 6 Dec 2026).
                for (final (i, trip) in earlier.indexed) ...[
                  if (i > 0) const SizedBox(height: LoopdSpace.sm),
                  _EarlierRow(trip: trip, now: now, onDelete: () => _delete(trip)),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// No upcoming trips, for this filter.
class _Empty extends StatelessWidget {
  const _Empty({required this.filter});

  final TripKind? filter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final what = switch (filter) {
      null => 'trips',
      TripKind.train => 'train trips',
      TripKind.bus => 'bus trips',
    };
    return Container(
      padding: const EdgeInsets.all(LoopdSpace.xl),
      decoration: BoxDecoration(color: c.travelTint, borderRadius: BorderRadius.circular(LoopdRadius.cardLarge)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No upcoming $what', style: LoopdType.heading.copyWith(color: c.textPrimary)),
          const SizedBox(height: LoopdSpace.xs),
          Text(
            'Tap + to add a ticket, or plan a trip you still have to book.',
            style: LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// One upcoming trip as a pass: tinted for a ticket, dashed for a planned
/// trip. Swiping it left shows Delete, as for an earlier trip (owner, 7 Dec
/// 2026).
class _TripPass extends StatelessWidget {
  const _TripPass({required this.trip, required this.now, required this.onTap, required this.onDelete});

  final Trip trip;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  static Key deleteKey(String tripId) => ValueKey('upcoming-delete-$tripId');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final planned = trip.planned;
    final label = planned
        ? 'Planned · no ticket yet'
        : switch (trip.kind) {
            TripKind.train => ['Train', ?trip.number].join(' · '),
            TripKind.bus => ['Bus', ?trip.operator].join(' · '),
          };
    final status = planned ? 'Book by ${shortTripDay(trip.bookBy ?? trip.date, now)}' : 'Booked';
    final route = '${trip.from} → ${trip.to}';
    final sub = !planned && trip.kind == TripKind.bus && trip.number != null ? 'Route ${trip.number}' : null;
    final when = [tripDay(trip.date, now), if (trip.departMinute case final minute?) departText(minute)].join(' · ');
    final seat = planned ? 'Add ticket' : seatText(trip);
    final card = Container(
      padding: const EdgeInsets.all(LoopdSpace.lg),
      decoration: planned
          ? null
          : BoxDecoration(color: c.travelTint, borderRadius: BorderRadius.circular(LoopdRadius.cardLarge)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TripGlyph(
                kind: trip.kind,
                background: planned ? c.surfaceRaised : c.travel,
                foreground: planned ? c.textSecondary : c.onAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label, style: LoopdType.small.copyWith(color: c.textSecondary)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: LoopdSpace.xs),
                decoration: BoxDecoration(
                  color: planned ? c.lendingTint : c.travel,
                  borderRadius: BorderRadius.circular(LoopdRadius.pill),
                ),
                child: Text(status, style: LoopdType.caption.copyWith(color: planned ? c.lending : c.onAccent)),
              ),
            ],
          ),
          const SizedBox(height: LoopdSpace.md),
          Text(route, style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 24)),
          if (sub != null)
            Text(
              sub,
              style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            ),
          const SizedBox(height: LoopdSpace.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: when,
                        style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: ' · ${awayText(trip.date, now)}'),
                    ],
                  ),
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
              if (seat != null)
                Text(
                  seat,
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
            ],
          ),
        ],
      ),
    );
    return LoopdSwipeAction(
      label: 'Delete',
      actionKey: deleteKey(trip.id),
      radius: LoopdRadius.cardLarge,
      onAction: onDelete,
      child: LoopdPressable(
        onTap: onTap,
        label: [label, status, route, when, awayText(trip.date, now), ?seat].join(', '),
        child: ExcludeSemantics(
          child: planned
              ? CustomPaint(foregroundPainter: LoopdDashedBorder(c.line, LoopdRadius.cardLarge), child: card)
              : card,
        ),
      ),
    );
  }
}

/// One trip that is over: the route, what it was, and the day. It can't be
/// opened or changed; swiping the card left shows Delete (owner, 6 Dec
/// 2026).
class _EarlierRow extends StatelessWidget {
  const _EarlierRow({required this.trip, required this.now, required this.onDelete});

  final Trip trip;
  final DateTime now;
  final VoidCallback onDelete;

  static Key deleteKey(String tripId) => ValueKey('earlier-delete-$tripId');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final route = '${trip.from} → ${trip.to}';
    final sub = trip.planned
        ? 'Planned · no ticket'
        : switch (trip.kind) {
            TripKind.train => [?trip.number, ?seatText(trip)].join(' · '),
            TripKind.bus => [?trip.operator, if (trip.number case final number?) 'Route $number'].join(' · '),
          };
    final day = shortTripDay(trip.date, now);
    return LoopdSwipeAction(
      label: 'Delete',
      actionKey: deleteKey(trip.id),
      radius: LoopdRadius.card,
      onAction: onDelete,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.xs),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.card),
          border: Border.all(color: c.line),
        ),
        child: Semantics(
          container: true,
          label: [route, if (sub.isNotEmpty) sub, day].join(', '),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Row(
                children: [
                  TripGlyph(
                    kind: trip.kind,
                    background: c.surfaceRaised,
                    foreground: c.textSecondary,
                    size: 32,
                    radius: 10,
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // One line each, so making room for Delete never
                        // wraps them.
                        Text(
                          route,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                        ),
                        if (sub.isNotEmpty)
                          Text(
                            sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    day,
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
