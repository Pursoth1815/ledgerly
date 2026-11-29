// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_dao.dart';

// ignore_for_file: type=lint
mixin _$CaptureDaoMixin on DatabaseAccessor<AppDatabase> {
  $CaptureDraftsTable get captureDrafts => attachedDatabase.captureDrafts;
  $TransactionSourcesTable get transactionSources => attachedDatabase.transactionSources;
  $MerchantMemoryTable get merchantMemory => attachedDatabase.merchantMemory;
  CaptureDaoManager get managers => CaptureDaoManager(this);
}

class CaptureDaoManager {
  final _$CaptureDaoMixin _db;
  CaptureDaoManager(this._db);
  $$CaptureDraftsTableTableManager get captureDrafts =>
      $$CaptureDraftsTableTableManager(_db.attachedDatabase, _db.captureDrafts);
  $$TransactionSourcesTableTableManager get transactionSources =>
      $$TransactionSourcesTableTableManager(_db.attachedDatabase, _db.transactionSources);
  $$MerchantMemoryTableTableManager get merchantMemory =>
      $$MerchantMemoryTableTableManager(_db.attachedDatabase, _db.merchantMemory);
}
