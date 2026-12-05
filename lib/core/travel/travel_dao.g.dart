// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'travel_dao.dart';

// ignore_for_file: type=lint
mixin _$TravelDaoMixin on DatabaseAccessor<AppDatabase> {
  $TripsTable get trips => attachedDatabase.trips;
  TravelDaoManager get managers => TravelDaoManager(this);
}

class TravelDaoManager {
  final _$TravelDaoMixin _db;
  TravelDaoManager(this._db);
  $$TripsTableTableManager get trips => $$TripsTableTableManager(_db.attachedDatabase, _db.trips);
}
