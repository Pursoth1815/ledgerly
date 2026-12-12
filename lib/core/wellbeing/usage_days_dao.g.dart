// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage_days_dao.dart';

// ignore_for_file: type=lint
mixin _$UsageDaysDaoMixin on DatabaseAccessor<AppDatabase> {
  $UsageDaysTable get usageDays => attachedDatabase.usageDays;
  $UsageAppDaysTable get usageAppDays => attachedDatabase.usageAppDays;
  UsageDaysDaoManager get managers => UsageDaysDaoManager(this);
}

class UsageDaysDaoManager {
  final _$UsageDaysDaoMixin _db;
  UsageDaysDaoManager(this._db);
  $$UsageDaysTableTableManager get usageDays => $$UsageDaysTableTableManager(_db.attachedDatabase, _db.usageDays);
  $$UsageAppDaysTableTableManager get usageAppDays =>
      $$UsageAppDaysTableTableManager(_db.attachedDatabase, _db.usageAppDays);
}
