// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_dao.dart';

// ignore_for_file: type=lint
mixin _$CaptureDaoMixin on DatabaseAccessor<AppDatabase> {
  $CaptureDraftsTable get captureDrafts => attachedDatabase.captureDrafts;
  $TransactionSourcesTable get transactionSources => attachedDatabase.transactionSources;
  $MerchantMemoryTable get merchantMemory => attachedDatabase.merchantMemory;
  $SplitPairsTable get splitPairs => attachedDatabase.splitPairs;
  $IgnoredPatternsTable get ignoredPatterns => attachedDatabase.ignoredPatterns;
  $TicketDraftsTable get ticketDrafts => attachedDatabase.ticketDrafts;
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
  $$SplitPairsTableTableManager get splitPairs => $$SplitPairsTableTableManager(_db.attachedDatabase, _db.splitPairs);
  $$IgnoredPatternsTableTableManager get ignoredPatterns =>
      $$IgnoredPatternsTableTableManager(_db.attachedDatabase, _db.ignoredPatterns);
  $$TicketDraftsTableTableManager get ticketDrafts =>
      $$TicketDraftsTableTableManager(_db.attachedDatabase, _db.ticketDrafts);
}
