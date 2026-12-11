// Drift's column CHECK constraints name the column inside its own getter,
// which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// The Document Vault (proposal section 8), owned by `core/vault` (Phase 8).
// The files themselves are in the encrypted file store (ADR 0010); a row
// keeps only the file's id.

/// A Vault category: the seven defaults (Identity, Finance, Insurance,
/// Travel, Vehicle, Medical and Education) and the owner's own (mockups 10b
/// and 10e).
@DataClassName('VaultCategoryRow')
class VaultCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// An index into the Vault's eight deep colours.
  IntColumn get colour => integer().check(colour.isBetweenValues(0, 7))();

  /// A glyph key, such as `id` or `shield`.
  TextColumn get icon => text()();

  /// A default keeps its name and can't be deleted (owner, 11 Dec 2026).
  BoolColumn get builtIn => boolean()();

  /// Where it shows on the Vault page: the defaults first, then the owner's
  /// own in the order they were added.
  IntColumn get position => integer()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// One document: an encrypted PDF or photo in a category, with an optional
/// expiry date (mockups V3 to V7).
@DataClassName('VaultDocumentRow')
class VaultDocuments extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// A category can't be deleted while it holds documents.
  TextColumn get categoryId => text().references(VaultCategories, #id)();

  /// The encrypted file's id in the file store (ADR 0010).
  TextColumn get fileId => text()();

  /// pdf or image.
  TextColumn get kind => text().check(kind.isIn(const ['pdf', 'image']))();

  /// A PDF's pages; 1 for a photo.
  IntColumn get pages => integer().check(pages.isBiggerOrEqualValue(1))();

  /// The original file's size.
  IntColumn get bytes => integer()();

  /// The day it expires, yyyy-mm-dd; null when it doesn't.
  TextColumn get expiresOn => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
