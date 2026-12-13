import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/platform/journey_platform.dart';
import '../../../../core/travel/travel_engine.dart';
import '../../../../core/travel/travel_types.dart';

part 'travel_providers.g.dart';

/// Which trips the Travel tab shows: all (null), trains or buses. The +
/// button adds a ticket of that kind (owner, 12 Dec 2026). Back to all when
/// the tab is left.
@Riverpod(keepAlive: true)
class TravelShows extends _$TravelShows {
  @override
  TripKind? build() => null;

  void set(TripKind? kind) => state = kind;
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
