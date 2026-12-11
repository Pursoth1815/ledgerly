import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/vault.dart';

part 'vault_dao.g.dart';

/// Reads and writes the Vault's categories and documents. Used only inside
/// `core/vault`.
@DriftAccessor(tables: [VaultCategories, VaultDocuments])
class VaultDao extends DatabaseAccessor<AppDatabase> with _$VaultDaoMixin {
  VaultDao(super.attachedDatabase);

  /// Emits once now and again after every change to a category or document.
  Stream<void> watchChanges() =>
      customSelect("SELECT 'vault'", readsFrom: {vaultCategories, vaultDocuments}).watch().map((_) {});

  Future<List<VaultCategoryRow>> allCategories() =>
      (select(vaultCategories)..orderBy([(k) => OrderingTerm.asc(k.position)])).get();

  Future<VaultCategoryRow?> categoryById(String id) =>
      (select(vaultCategories)..where((k) => k.id.equals(id))).getSingleOrNull();

  Future<void> insertCategory(VaultCategoriesCompanion row, {bool ignoreExisting = false}) =>
      into(vaultCategories).insert(row, mode: ignoreExisting ? InsertMode.insertOrIgnore : InsertMode.insert);

  Future<int> changeCategory(String id, VaultCategoriesCompanion row) =>
      (update(vaultCategories)..where((k) => k.id.equals(id))).write(row);

  Future<int> removeCategory(String id) => (delete(vaultCategories)..where((k) => k.id.equals(id))).go();

  Future<List<VaultDocumentRow>> allDocuments() => select(vaultDocuments).get();

  Future<VaultDocumentRow?> documentById(String id) =>
      (select(vaultDocuments)..where((d) => d.id.equals(id))).getSingleOrNull();

  Future<int> countIn(String categoryId) async {
    final count = vaultDocuments.id.count();
    final query = selectOnly(vaultDocuments)
      ..addColumns([count])
      ..where(vaultDocuments.categoryId.equals(categoryId));
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<void> insertDocument(VaultDocumentsCompanion row) => into(vaultDocuments).insert(row);

  Future<int> changeDocument(String id, VaultDocumentsCompanion row) =>
      (update(vaultDocuments)..where((d) => d.id.equals(id))).write(row);

  /// Moves every document in [from] to [to].
  Future<int> moveDocuments({required String from, required String to}) => (update(
    vaultDocuments,
  )..where((d) => d.categoryId.equals(from))).write(VaultDocumentsCompanion(categoryId: Value(to)));

  Future<int> removeDocument(String id) => (delete(vaultDocuments)..where((d) => d.id.equals(id))).go();

  /// Runs [action] as one write.
  Future<T> inTransaction<T>(Future<T> Function() action) => transaction(action);
}
