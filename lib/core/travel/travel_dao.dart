import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/travel.dart';

part 'travel_dao.g.dart';

/// Reads and writes the trips table. Used only inside `core/travel`.
@DriftAccessor(tables: [Trips])
class TravelDao extends DatabaseAccessor<AppDatabase> with _$TravelDaoMixin {
  TravelDao(super.attachedDatabase);

  Stream<List<TripRow>> watchAll() => select(trips).watch();

  Future<List<TripRow>> all() => select(trips).get();

  Future<TripRow?> byId(String id) => (select(trips)..where((trip) => trip.id.equals(id))).getSingleOrNull();

  Stream<TripRow?> watchById(String id) => (select(trips)..where((trip) => trip.id.equals(id))).watchSingleOrNull();

  Future<void> insert(TripsCompanion row) => into(trips).insert(row);

  Future<int> change(String id, TripsCompanion row) => (update(trips)..where((trip) => trip.id.equals(id))).write(row);

  Future<int> setArrival(String id, int? minute, {required int updatedAt}) =>
      (update(trips)..where((trip) => trip.id.equals(id))).write(
        TripsCompanion(arriveMinute: Value(minute), updatedAt: Value(updatedAt)),
      );

  Future<int> setFile(String id, {String? fileId, String? kind, int? pages, int? format, required int updatedAt}) =>
      (update(trips)..where((trip) => trip.id.equals(id))).write(
        TripsCompanion(
          fileId: Value(fileId),
          fileKind: Value(kind),
          filePages: Value(pages),
          cryptoFormat: Value(format),
          updatedAt: Value(updatedAt),
        ),
      );

  /// The tickets (not planned trips) whose PNR or ticket reference is
  /// [reference], ignoring case.
  Future<List<TripRow>> ticketsWithReference(String reference) =>
      (select(trips)..where(
            (trip) =>
                trip.planned.equals(false) &
                trip.reference.isNotNull() &
                trip.reference.upper().equals(reference.trim().toUpperCase()),
          ))
          .get();

  Future<int> setExtras(String id, TripsCompanion extras) =>
      (update(trips)..where((trip) => trip.id.equals(id))).write(extras);

  Future<int> remove(String id) => (delete(trips)..where((trip) => trip.id.equals(id))).go();
}
