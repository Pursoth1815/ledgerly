// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_dao.dart';

// ignore_for_file: type=lint
mixin _$VaultDaoMixin on DatabaseAccessor<AppDatabase> {
  $VaultCategoriesTable get vaultCategories => attachedDatabase.vaultCategories;
  $VaultDocumentsTable get vaultDocuments => attachedDatabase.vaultDocuments;
  VaultDaoManager get managers => VaultDaoManager(this);
}

class VaultDaoManager {
  final _$VaultDaoMixin _db;
  VaultDaoManager(this._db);
  $$VaultCategoriesTableTableManager get vaultCategories =>
      $$VaultCategoriesTableTableManager(_db.attachedDatabase, _db.vaultCategories);
  $$VaultDocumentsTableTableManager get vaultDocuments =>
      $$VaultDocumentsTableTableManager(_db.attachedDatabase, _db.vaultDocuments);
}
