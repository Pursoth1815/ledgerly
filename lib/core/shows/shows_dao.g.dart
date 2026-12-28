// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shows_dao.dart';

// ignore_for_file: type=lint
mixin _$ShowsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShowsTable get shows => attachedDatabase.shows;
  ShowsDaoManager get managers => ShowsDaoManager(this);
}

class ShowsDaoManager {
  final _$ShowsDaoMixin _db;
  ShowsDaoManager(this._db);
  $$ShowsTableTableManager get shows => $$ShowsTableTableManager(_db.attachedDatabase, _db.shows);
}
