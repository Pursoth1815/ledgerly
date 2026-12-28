import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/platform/journey_platform.dart';
import '../../../../core/travel/travel_engine.dart';
import '../../../../core/travel/travel_types.dart';

part 'tickets_providers.g.dart';

/// What the Tickets tab can show alone.
enum TicketsFilter {
  train(TripKind.train),
  bus(TripKind.bus),
  shows(null);

  const TicketsFilter(this.kind);

  /// Null for shows: they are not trips.
  final TripKind? kind;
}

/// Which tickets the Tickets tab shows: all (null), trains, buses or shows.
/// The + button adds a ticket of that kind of trip (owner, 12 Dec 2026); a
/// show comes only from its email. Back to all when
/// the tab is left.
@Riverpod(keepAlive: true)
class TicketsShows extends _$TicketsShows {
  @override
  TicketsFilter? build() => null;

  void set(TicketsFilter? filter) => state = filter;
}

/// Every trip, as it changes.
@riverpod
Stream<List<Trip>> trips(Ref ref) => ref.watch(travelEngineProvider).watchTrips();

/// One trip, as it changes; null once it is deleted.
@riverpod
Stream<Trip?> trip(Ref ref, String id) => ref.watch(travelEngineProvider).watchTrip(id);

/// Whether Android lets Loopd ring at an exact minute, for the ticket's
/// Reminders list. Null where there are no journey notifications (iOS:
/// Coming Soon).
@riverpod
Future<bool?> exactAlarms(Ref ref) async {
  final platform = ref.watch(journeyPlatformProvider);
  if (!platform.isAvailable) return null;
  try {
    return await platform.exactAlarms();
  } on PlatformException {
    return null;
  }
}
