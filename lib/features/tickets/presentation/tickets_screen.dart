import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/capture_inbox/bank_emails.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/shows/show_types.dart';
import '../../../core/shows/shows_engine.dart';
import '../../../core/travel/travel_engine.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_throw.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'bus_ticket.dart';
import 'providers/tickets_providers.dart';
import 'show_cards.dart';
import 'show_ticket.dart';
import 'tickets_parts.dart';
import 'train_ticket.dart';
import 'trip_sheet.dart';

/// The Tickets tab (mockup `Travel.dc.html`, 6): upcoming trips as passes,
/// soonest first; then the trips still to book, and earlier trips in a short
/// list. All, Train, Bus and Shows filter both. A show is a red or
/// purple ticket among them (29b). A trip that is over can't be
/// changed; a slide to the left deletes it.
class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  void _open(Trip trip) {
    context.push(trip.planned ? RoutePaths.plannedTrip(trip.id) : RoutePaths.ticket(trip.id));
  }

  Future<bool> _delete(Trip trip) async {
    final travel = ref.read(travelEngineProvider);
    final gone = await travel.delete(trip.id);
    if (!mounted) return true;
    showLoopdToast(
      context,
      gone.planned ? 'Deleted planned trip' : 'Deleted ticket',
      action: 'Undo',
      onAction: () => travel.restore(gone),
      kind: LoopdToastKind.deleted,
    );
    return true;
  }

  Future<bool> _deleteShow(ShowTicket show) async {
    final shows = ref.read(showsEngineProvider);
    final was = await shows.setStatus(show.id, ShowStatus.deleted);
    if (was == null || !mounted) return was != null;
    showLoopdToast(
      context,
      'Deleted ticket',
      action: 'Undo',
      onAction: () => shows.setStatus(show.id, was),
      kind: LoopdToastKind.deleted,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = widget.clock();
    final tripsAsync = ref.watch(tripsProvider);
    final showsAsync = ref.watch(savedShowsProvider);
    final filter = ref.watch(ticketsShowsProvider);
    final trips = splitTrips([
      for (final trip in tripsAsync.value ?? const <Trip>[])
        if (filter == null || trip.kind == filter.kind) trip,
    ], now);
    final allShows = showsAsync.value ?? const <ShowTicket>[];
    final shows = filter == null || filter == TicketsFilter.shows ? allShows : const <ShowTicket>[];
    // Trips and shows are one list, in time order.
    final upcoming = <(DateTime, Widget)>[
      for (final trip in trips.upcoming)
        if (!trip.planned)
          (
            trip.sortTime,
            _TripPass(
              key: ValueKey('trip-${trip.id}'),
              trip: trip,
              now: now,
              onTap: () => _open(trip),
              onDelete: () => _delete(trip),
            ),
          ),
      for (final show in shows)
        if (show.isUpcoming(now))
          (
            show.startsAt,
            _ShowRow(
              key: ValueKey('show-${show.id}'),
              show: show,
              now: now,
              onTap: () => showShowSheet(context, show, clock: widget.clock),
              onDelete: () => _deleteShow(show),
            ),
          ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final earlier = <(DateTime, Widget)>[
      for (final trip in trips.earlier) (trip.sortTime, _EarlierRow.trip(trip, now, () => _delete(trip))),
      for (final show in shows)
        if (!show.isUpcoming(now)) (show.startsAt, _EarlierRow.show(show, now, () => _deleteShow(show))),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    // A plan is not a ticket: it waits under its own heading (39a, owner, 1
    // Jan 2027).
    final toBook = [
      for (final trip in trips.upcoming)
        if (trip.planned)
          _PlanRow(
            key: ValueKey('trip-${trip.id}'),
            trip: trip,
            now: now,
            onTap: () => _open(trip),
            onBooked: () => showTripSheet(context, trip: trip, addTicket: true, clock: widget.clock),
            onDelete: () => _delete(trip),
          ),
    ];
    // Shows come only from Gmail, so a build without it has no Shows.
    final hasShows = allShows.isNotEmpty || ref.watch(bankEmailsAvailableProvider);
    Widget heading(String text) => Semantics(
      header: true,
      child: Text(text, style: LoopdType.small.copyWith(color: c.textMuted)),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Room at the bottom for the capture button.
          padding: EdgeInsets.fromLTRB(
            LoopdSpace.gutter,
            28,
            LoopdSpace.gutter,
            116 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            // No Add trip button: the + button adds a trip on this tab
            // (owner, 6 Dec 2026).
            Semantics(
              container: true,
              header: true,
              child: Text('Tickets', style: LoopdType.display.copyWith(color: c.textPrimary)),
            ),
            const SizedBox(height: 14),
            LoopdSegmented<TicketsFilter?>(
              segments: [
                LoopdSegment(value: null, label: 'All', color: c.travel),
                LoopdSegment(value: TicketsFilter.train, label: 'Train', color: c.travel),
                LoopdSegment(value: TicketsFilter.bus, label: 'Bus', color: c.travel),
                if (hasShows) LoopdSegment(value: TicketsFilter.shows, label: 'Shows', color: c.travel),
              ],
              selected: filter,
              onChanged: (filter) => ref.read(ticketsShowsProvider.notifier).set(filter),
            ),
            const SizedBox(height: 18),
            if (tripsAsync.hasError || showsAsync.hasError)
              const LoopdErrorNote('Trips could not be loaded. Switch tabs and come back.')
            else if (!tripsAsync.hasValue || !showsAsync.hasValue)
              const LoopdShimmer(
                label: 'Loading trips',
                child: Column(
                  children: [LoopdSkeleton.card(height: 150), SizedBox(height: 10), LoopdSkeleton.card(height: 150)],
                ),
              )
            else ...[
              if (upcoming.isNotEmpty || toBook.isEmpty) ...[
                heading('Upcoming'),
                const SizedBox(height: 10),
                if (upcoming.isEmpty) _Empty(filter: filter) else for (final (_, card) in upcoming) card,
              ],
              if (toBook.isNotEmpty) ...[
                if (upcoming.isNotEmpty) const SizedBox(height: LoopdSpace.sm),
                heading('To book'),
                const SizedBox(height: 10),
                ...toBook,
              ],
              if (earlier.isNotEmpty) ...[
                const SizedBox(height: LoopdSpace.sm),
                heading('Earlier'),
                const SizedBox(height: 10),
                // Each trip is its own card, so a swipe moves the whole
                // card (owner, 6 Dec 2026).
                for (final (_, row) in earlier) row,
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

  final TicketsFilter? filter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final what = switch (filter) {
      null => 'trips',
      TicketsFilter.train => 'train trips',
      TicketsFilter.bus => 'bus trips',
      TicketsFilter.shows => 'shows',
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
            filter == TicketsFilter.shows
                ? 'Book on BookMyShow or District, and the ticket from its email comes to the Review Inbox.'
                : 'Tap + to add a ticket, or plan a trip you still have to book.',
            style: LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// One upcoming ticket: a train under its sky, or a bus on its road.
/// Throwing it to the left deletes it, as for an earlier trip.
class _TripPass extends StatelessWidget {
  const _TripPass({required this.trip, required this.now, required this.onTap, required this.onDelete, super.key});

  final Trip trip;
  final DateTime now;
  final VoidCallback onTap;
  final Future<bool> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final label = switch (trip.kind) {
      TripKind.train => ['Train', ?trip.number].join(' · '),
      TripKind.bus => ['Bus', ?trip.operator].join(' · '),
    };
    final status = trip.extras.chartPrepared == true ? 'Chart prepared' : 'Booked';
    final route = '${trip.from} → ${trip.to}';
    final when = [tripDay(trip.date, now), if (trip.departMinute case final minute?) departText(minute)].join(' · ');
    final seat = seatText(trip);
    return _Row(
      onDelete: onDelete,
      child: LoopdPressable(
        onTap: onTap,
        label: [label, status, route, when, awayText(trip.date, now), ?seat].join(', '),
        child: ExcludeSemantics(
          child: trip.kind == TripKind.train ? TrainPass(trip: trip, now: now) : BusPass(trip: trip, now: now),
        ),
      ),
    );
  }
}

/// A trip still to book (39a): its day, when the reminder comes, and a tap
/// once it is booked.
class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.trip,
    required this.now,
    required this.onTap,
    required this.onBooked,
    required this.onDelete,
    super.key,
  });

  final Trip trip;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onBooked;
  final Future<bool> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final to = trip.to.isEmpty ? '' : ' to ${trip.to}';
    final title = 'Book your ${trip.kind == TripKind.train ? 'train' : 'bus'}$to';
    final by = tripDay(trip.bookBy ?? trip.date, now);
    final reminder = switch (trip.remindMinute) {
      final minute? => '$by, ${reminderText(minute)}',
      null => 'By $by',
    };
    return _Row(
      onDelete: onDelete,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
          border: Border.all(color: c.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: LoopdPressable(
                onTap: onTap,
                label:
                    '$title${trip.from.isEmpty ? '' : ' from ${trip.from}'}, ${tripDay(trip.date, now)}. Reminder $reminder',
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 14, LoopdSpace.sm, 14),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            children: [
                              Container(
                                width: double.infinity,
                                color: c.travel,
                                alignment: Alignment.center,
                                child: Text(
                                  shortTripDay(trip.date, now).split(' ')[1],
                                  style: LoopdType.caption.copyWith(color: c.onAccent, fontWeight: FontWeight.w800),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Text(
                                  '${trip.date.day}',
                                  style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 22),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(Icons.notifications_none_rounded, size: 16, color: c.lending),
                                  const SizedBox(width: LoopdSpace.xs),
                                  Expanded(
                                    child: Text(reminder, style: LoopdType.small.copyWith(color: c.lending)),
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
            ),
            LoopdPressable(
              onTap: onBooked,
              label: 'Booked? Add the ticket',
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(LoopdSpace.sm, 0, LoopdSpace.lg, 0),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'Booked?',
                        style: LoopdType.small.copyWith(color: c.travel, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A card of the list, thrown to the left to delete it (owner, 28 Dec 2026).
/// The gap under it goes with it, so the list closes up evenly.
class _Row extends StatelessWidget {
  const _Row({required this.onDelete, required this.child, this.gap = 10});

  final Future<bool> Function() onDelete;
  final Widget child;
  final double gap;

  @override
  Widget build(BuildContext context) => LoopdThrow.row(
    onLeft: onDelete,
    child: Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: child,
    ),
  );
}

/// One upcoming show: its ticket's top. A tap opens the full ticket.
class _ShowRow extends StatelessWidget {
  const _ShowRow({required this.show, required this.now, required this.onTap, required this.onDelete, super.key});

  final ShowTicket show;
  final DateTime now;
  final VoidCallback onTap;
  final Future<bool> Function() onDelete;

  @override
  Widget build(BuildContext context) => _Row(
    onDelete: onDelete,
    child: MergeSemantics(
      child: LoopdPressable(
        onTap: onTap,
        child: ShowPass(show: show, now: now),
      ),
    ),
  );
}

/// One trip or show that is over: the route or name, what it was, and the day. It can't be
/// opened or changed, only thrown away.
class _EarlierRow extends StatelessWidget {
  const _EarlierRow({
    required this.kind,
    required this.title,
    required this.sub,
    required this.day,
    required this.onDelete,
    super.key,
  });

  factory _EarlierRow.trip(Trip trip, DateTime now, Future<bool> Function() onDelete) => _EarlierRow(
    key: ValueKey('trip-${trip.id}'),
    kind: trip.kind,
    title: trip.route,
    sub: trip.planned
        ? 'Planned · no ticket'
        : switch (trip.kind) {
            TripKind.train => [?trip.number, ?seatText(trip)].join(' · '),
            TripKind.bus => [?trip.operator, if (trip.number case final number?) 'Route $number'].join(' · '),
          },
    day: shortTripDay(trip.date, now),
    onDelete: onDelete,
  );

  factory _EarlierRow.show(ShowTicket show, DateTime now, Future<bool> Function() onDelete) => _EarlierRow(
    key: ValueKey('show-${show.id}'),
    kind: null,
    title: show.title,
    sub: showSeats(show) ?? show.venue,
    day: shortTripDay(show.day, now),
    onDelete: onDelete,
  );

  /// Null for a show.
  final TripKind? kind;
  final String title;
  final String sub;
  final String day;
  final Future<bool> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Row(
      gap: LoopdSpace.sm,
      onDelete: onDelete,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.xs),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(LoopdRadius.card),
          border: Border.all(color: c.line),
        ),
        child: Semantics(
          container: true,
          label: [title, if (sub.isNotEmpty) sub, day].join(', '),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Row(
                children: [
                  TripGlyph(kind: kind, background: c.surfaceRaised, foreground: c.textSecondary, size: 32, radius: 10),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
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
