import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/travel/travel_engine.dart';
import '../../../../core/travel/travel_types.dart';

part 'travel_providers.g.dart';

/// Every trip, as it changes.
@riverpod
Stream<List<Trip>> trips(Ref ref) => ref.watch(travelEngineProvider).watchTrips();

/// One trip, as it changes; null once it is deleted.
@riverpod
Stream<Trip?> trip(Ref ref, String id) => ref.watch(travelEngineProvider).watchTrip(id);
