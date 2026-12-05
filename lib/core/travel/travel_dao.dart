import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/travel.dart';

part 'travel_dao.g.dart';

/// Reads and writes the trips table. Used only inside `core/travel`.
@DriftAccessor(tables: [Trips])
class TravelDao extends DatabaseAccessor<AppDatabase> with _$TravelDaoMixin {
  TravelDao(super.attachedDatabase);

  Stream<List<TripRow>> watchAll() => select(trips).watch();

  Future<TripRow?> byId(String id) => (select(trips)..where((trip) => trip.id.equals(id))).getSingleOrNull();

  Stream<TripRow?> watchById(String id) => (select(trips)..where((trip) => trip.id.equals(id))).watchSingleOrNull();

  Future<void> insert(TripsCompanion row) => into(trips).insert(row);

  Future<int> change(String id, TripsCompanion row) => (update(trips)..where((trip) => trip.id.equals(id))).write(row);

  Future<int> remove(String id) => (delete(trips)..where((trip) => trip.id.equals(id))).go();
}
