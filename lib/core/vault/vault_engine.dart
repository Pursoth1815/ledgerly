import 'dart:math';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import 'vault_dao.dart';
import 'vault_types.dart';

part 'vault_engine.g.dart';

/// Saves, changes and lists the Vault's categories and documents (proposal
/// section 8, Phase 8). The only writer of the Vault tables. The files are
/// encrypted into the file store before a document is saved (ADR 0010);
/// a document keeps only its file's id.
///
/// A deleted document's file stays in the store until the next start, so
/// Undo can bring it back (the start-up sweep keeps only files in use).
class VaultEngine {
  VaultEngine(AppDatabase db, {DateTime Function()? clock, Random? random})
    : _dao = VaultDao(db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final VaultDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Adds any of the seven default categories that are missing, as Loopd
  /// starts. One the owner changed keeps its colour and icon. Data from
  /// before Other replaced Travel (owner, 11 Dec 2026), such as an older
  /// backup, has Travel's documents moved to Other, in Travel's colour, and
  /// Travel taken away.
  Future<void> ensureDefaults() => _dao.inTransaction(() async {
    final now = _now;
    final travel = await _dao.categoryById(oldVaultTravelId);
    for (final (position, (id, name, colour, icon)) in defaultVaultCategories.indexed) {
      await _dao.insertCategory(
        VaultCategoriesCompanion.insert(
          id: id,
          name: name,
          colour: colour,
          icon: icon,
          builtIn: true,
          position: position,
          createdAt: now,
        ),
        ignoreExisting: true,
      );
    }
    if (travel != null) {
      const other = 'vault-other';
      await _dao.moveDocuments(from: oldVaultTravelId, to: other);
      await _dao.removeCategory(oldVaultTravelId);
      await _dao.changeCategory(other, VaultCategoriesCompanion(colour: Value(travel.colour)));
      // The defaults in their new order, Other last; the owner's own stay after them.
      for (final (position, (id, _, _, _)) in defaultVaultCategories.indexed) {
        await _dao.changeCategory(id, VaultCategoriesCompanion(position: Value(position)));
      }
    }
  });

  /// Every category in Vault order, with its document count, as they change.
  Stream<List<VaultCategory>> watchCategories() => _dao.watchChanges().asyncMap((_) => categories());

  /// Every category in Vault order: the defaults, then the owner's own.
  Future<List<VaultCategory>> categories() async {
    final counts = <String, int>{};
    for (final row in await _dao.allDocuments()) {
      counts[row.categoryId] = (counts[row.categoryId] ?? 0) + 1;
    }
    return [for (final row in await _dao.allCategories()) _category(row, counts[row.id] ?? 0)];
  }

  /// Every document, newest first, as they change.
  Stream<List<VaultDocument>> watchDocuments() => _dao.watchChanges().asyncMap((_) => documents());

  /// Every document, newest first.
  Future<List<VaultDocument>> documents() async =>
      [for (final row in await _dao.allDocuments()) _document(row)]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<VaultDocument?> document(String id) async {
    final row = await _dao.documentById(id);
    return row == null ? null : _document(row);
  }

  /// The ids of every stored file a document uses, so the start-up sweep
  /// keeps them (ADR 0010).
  Future<Set<String>> fileIds() async => {for (final row in await _dao.allDocuments()) row.fileId};

  /// Saves [file], already encrypted, as a new document. Returns its id.
  Future<String> addDocument(VaultFile file, DocumentInput input) async {
    final name = _documentName(input.name);
    await _requireCategory(input.categoryId);
    final id = _newId();
    final now = _now;
    await _dao.insertDocument(
      VaultDocumentsCompanion.insert(
        id: id,
        name: name,
        categoryId: input.categoryId,
        fileId: file.id,
        kind: file.kind.db,
        pages: file.pages < 1 ? 1 : file.pages,
        bytes: file.bytes,
        expiresOn: Value(_day(input.expiresOn)),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  /// Changes document [id]'s name, category and expiry date. Its file stays.
  Future<void> editDocument(String id, DocumentInput input) async {
    final name = _documentName(input.name);
    await _requireCategory(input.categoryId);
    final changed = await _dao.changeDocument(
      id,
      VaultDocumentsCompanion(
        name: Value(name),
        categoryId: Value(input.categoryId),
        expiresOn: Value(_day(input.expiresOn)),
        updatedAt: Value(_now),
      ),
    );
    if (changed == 0) throw const VaultException(VaultFailure.notFound);
  }

  /// Deletes document [id] and returns it, so Undo can put it back.
  Future<VaultDocument> deleteDocument(String id) async {
    final existing = await document(id);
    if (existing == null) throw const VaultException(VaultFailure.notFound);
    await _dao.removeDocument(id);
    return existing;
  }

  /// Puts back a document that [deleteDocument] removed. Its category may
  /// have gone meanwhile; then it is not put back.
  Future<void> restoreDocument(VaultDocument document) async {
    if (await _dao.documentById(document.id) != null) return;
    await _requireCategory(document.categoryId);
    await _dao.insertDocument(
      VaultDocumentsCompanion.insert(
        id: document.id,
        name: document.name,
        categoryId: document.categoryId,
        fileId: document.file.id,
        kind: document.file.kind.db,
        pages: document.file.pages,
        bytes: document.file.bytes,
        expiresOn: Value(_day(document.expiresOn)),
        createdAt: document.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAt: document.updatedAt.toUtc().millisecondsSinceEpoch,
      ),
    );
  }

  /// Adds a category of the owner's own, after the others. Returns its id.
  Future<String> addCategory({required String name, required int colour, required String icon}) =>
      _dao.inTransaction(() async {
        final all = await _dao.allCategories();
        final clean = _categoryName(name, all, except: null);
        final id = _newId();
        await _dao.insertCategory(
          VaultCategoriesCompanion.insert(
            id: id,
            name: clean,
            colour: _colour(colour),
            icon: icon,
            builtIn: false,
            position: all.fold(0, (last, k) => max(last, k.position)) + 1,
            createdAt: _now,
          ),
        );
        return id;
      });

  /// Changes category [id]'s colour and icon, and its name unless it is a
  /// default, whose name is fixed (owner, 11 Dec 2026).
  Future<void> updateCategory(String id, {String? name, required int colour, required String icon}) =>
      _dao.inTransaction(() async {
        final all = await _dao.allCategories();
        final row = all.where((k) => k.id == id).firstOrNull;
        if (row == null) throw const VaultException(VaultFailure.notFound);
        final rename = name != null && name.trim() != row.name;
        if (rename && row.builtIn) throw const VaultException(VaultFailure.builtInCategory);
        await _dao.changeCategory(
          id,
          VaultCategoriesCompanion(
            name: rename ? Value(_categoryName(name, all, except: id)) : const Value.absent(),
            colour: Value(_colour(colour)),
            icon: Value(icon),
          ),
        );
      });

  /// Deletes a category of the owner's own that holds no documents (owner,
  /// 11 Dec 2026). A default can't be deleted.
  Future<void> deleteCategory(String id) => _dao.inTransaction(() async {
    final row = await _dao.categoryById(id);
    if (row == null) throw const VaultException(VaultFailure.notFound);
    if (row.builtIn) throw const VaultException(VaultFailure.builtInCategory);
    if (await _dao.countIn(id) > 0) throw const VaultException(VaultFailure.categoryNotEmpty);
    await _dao.removeCategory(id);
  });

  Future<void> _requireCategory(String id) async {
    if (await _dao.categoryById(id) == null) throw const VaultException(VaultFailure.notFound);
  }

  static String _clean(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _documentName(String name) {
    final clean = _clean(name);
    if (clean.isEmpty || clean.length > VaultRules.nameMax) throw const VaultException(VaultFailure.badName);
    return clean;
  }

  static String _categoryName(String name, List<VaultCategoryRow> all, {required String? except}) {
    final clean = _clean(name);
    if (clean.isEmpty || clean.length > VaultRules.categoryNameMax) {
      throw const VaultException(VaultFailure.badName);
    }
    final taken = all.any((k) => k.id != except && k.name.toLowerCase() == clean.toLowerCase());
    if (taken) throw const VaultException(VaultFailure.duplicateCategory);
    return clean;
  }

  static int _colour(int colour) => colour >= 0 && colour < VaultRules.colours ? colour : 0;

  /// A local date as yyyy-mm-dd.
  static String? _day(DateTime? date) => date == null
      ? null
      : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';

  static DateTime? _date(String? day) {
    if (day == null) return null;
    final parts = day.split('-').map(int.tryParse).toList();
    if (parts.length != 3 || parts.contains(null)) return null;
    return DateTime(parts[0]!, parts[1]!, parts[2]!);
  }

  static VaultCategory _category(VaultCategoryRow row, int documents) => VaultCategory(
    id: row.id,
    name: row.name,
    colour: row.colour,
    icon: row.icon,
    builtIn: row.builtIn,
    documents: documents,
  );

  static VaultDocument _document(VaultDocumentRow row) => VaultDocument(
    id: row.id,
    name: row.name,
    categoryId: row.categoryId,
    file: VaultFile(id: row.fileId, kind: VaultFileKind.fromDb(row.kind), pages: row.pages, bytes: row.bytes),
    expiresOn: _date(row.expiresOn),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true).toLocal(),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true).toLocal(),
  );
}

@Riverpod(keepAlive: true)
VaultEngine vaultEngine(Ref ref) => VaultEngine(ref.watch(appDatabaseProvider));
