import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/core/vault/vault_types.dart';

/// The Document Vault (proposal section 8, round 33). Every name, file id
/// and date is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late VaultEngine vault;
  late DateTime now;

  Matcher fails(VaultFailure failure) => throwsA(isA<VaultException>().having((e) => e.failure, 'failure', failure));

  const pdf = VaultFile(id: '0123456789abcdef0123456789abcdef', kind: VaultFileKind.pdf, pages: 2, bytes: 1400000);
  const photo = VaultFile(id: 'fedcba9876543210fedcba9876543210', kind: VaultFileKind.image, pages: 1, bytes: 2300000);

  setUp(() async {
    now = DateTime(2026, 12, 11, 9);
    db = AppDatabase(NativeDatabase.memory());
    vault = VaultEngine(db, clock: () => now);
    await vault.ensureDefaults();
  });
  tearDown(() => db.close());

  test('starts with the seven default categories, in order, none with documents', () async {
    final categories = await vault.categories();
    expect(categories.map((k) => k.name), [
      'Identity',
      'Finance',
      'Insurance',
      'Vehicle',
      'Medical',
      'Education',
      'Other',
    ]);
    expect(categories.every((k) => k.builtIn && k.documents == 0), isTrue);
    expect(categories.last.icon, 'dots');
  });

  test('data from before has Travel replaced by Other, its documents moved (owner, 11 Dec 2026)', () async {
    // As the defaults were: Travel fourth, then a category of the owner's own.
    await db.customStatement("DELETE FROM vault_categories WHERE id = 'vault-other'");
    await db.customStatement(
      'INSERT INTO vault_categories (id, name, colour, icon, built_in, position, created_at) '
      "VALUES ('vault-travel', 'Travel', 7, 'plane', 1, 3, 0)",
    );
    for (final (id, position) in [('vault-vehicle', 4), ('vault-medical', 5), ('vault-education', 6)]) {
      await db.customStatement('UPDATE vault_categories SET position = $position WHERE id = ?', [id]);
    }
    final own = await vault.addCategory(name: 'Property', colour: 5, icon: 'home');
    final visa = await vault.addDocument(photo, const DocumentInput(name: 'Visa', categoryId: 'vault-travel'));

    await vault.ensureDefaults();
    final categories = await vault.categories();
    expect(categories.map((k) => k.name), [
      'Identity',
      'Finance',
      'Insurance',
      'Vehicle',
      'Medical',
      'Education',
      'Other',
      'Property',
    ]);
    expect(categories.map((k) => k.id), isNot(contains('vault-travel')));
    final other = categories.singleWhere((k) => k.id == 'vault-other');
    expect((other.colour, other.icon, other.documents), (7, 'dots', 1));
    expect((await vault.document(visa))!.categoryId, 'vault-other');
    expect(categories.last.id, own);

    // Again changes nothing.
    await vault.ensureDefaults();
    expect((await vault.categories()).map((k) => k.name), categories.map((k) => k.name));
  });

  test('adding the defaults again keeps a changed colour and icon', () async {
    await vault.updateCategory('vault-identity', colour: 7, icon: 'doc');
    await vault.ensureDefaults();
    final identity = (await vault.categories()).first;
    expect((identity.colour, identity.icon), (7, 'doc'));
    expect(await vault.categories(), hasLength(7));
  });

  test('saves a document with its file and expiry date, and reads it back', () async {
    final id = await vault.addDocument(
      pdf,
      DocumentInput(name: '  Passport  ', categoryId: 'vault-identity', expiresOn: DateTime(2031, 3, 14, 18)),
    );
    final document = (await vault.document(id))!;
    expect(document.name, 'Passport', reason: 'the name is trimmed');
    expect(document.categoryId, 'vault-identity');
    expect(document.file.id, pdf.id);
    expect(document.file.kind, VaultFileKind.pdf);
    expect(document.file.pages, 2);
    expect(document.file.bytes, 1400000);
    expect(document.expiresOn, DateTime(2031, 3, 14), reason: 'only the day is kept');
    expect(document.createdAt, now);
    expect((await vault.categories()).first.documents, 1);
    expect(await vault.fileIds(), {pdf.id});
  });

  test('lists documents newest first', () async {
    await vault.addDocument(pdf, const DocumentInput(name: 'PAN card', categoryId: 'vault-identity'));
    now = now.add(const Duration(minutes: 1));
    await vault.addDocument(photo, const DocumentInput(name: 'Policy', categoryId: 'vault-insurance'));
    expect((await vault.documents()).map((d) => d.name), ['Policy', 'PAN card']);
  });

  test('refuses an empty or too long name, and a category that is not there', () async {
    expect(
      vault.addDocument(pdf, const DocumentInput(name: '  ', categoryId: 'vault-identity')),
      fails(VaultFailure.badName),
    );
    expect(
      vault.addDocument(pdf, DocumentInput(name: 'x' * (VaultRules.nameMax + 1), categoryId: 'vault-identity')),
      fails(VaultFailure.badName),
    );
    expect(
      vault.addDocument(pdf, const DocumentInput(name: 'Passport', categoryId: 'gone')),
      fails(VaultFailure.notFound),
    );
    expect(await vault.documents(), isEmpty);
  });

  test('changes the name, category and expiry date, and keeps the file', () async {
    final id = await vault.addDocument(
      pdf,
      DocumentInput(name: 'Policy', categoryId: 'vault-finance', expiresOn: DateTime(2027, 1, 2)),
    );
    now = now.add(const Duration(hours: 1));
    await vault.editDocument(id, const DocumentInput(name: 'Bike insurance policy', categoryId: 'vault-insurance'));
    final document = (await vault.document(id))!;
    expect(document.name, 'Bike insurance policy');
    expect(document.categoryId, 'vault-insurance');
    expect(document.expiresOn, isNull, reason: 'the expiry date was cleared');
    expect(document.file.id, pdf.id);
    expect(document.updatedAt, now);
    expect(
      vault.editDocument('gone', const DocumentInput(name: 'X', categoryId: 'vault-finance')),
      fails(VaultFailure.notFound),
    );
  });

  test('delete gives the document back, and Undo puts it back as it was', () async {
    final id = await vault.addDocument(
      photo,
      DocumentInput(name: 'Office ID card', categoryId: 'vault-identity', expiresOn: DateTime(2026, 12, 1)),
    );
    final deleted = await vault.deleteDocument(id);
    expect(await vault.documents(), isEmpty);
    expect(await vault.fileIds(), isEmpty, reason: 'the file is no longer in use, and goes at the next start');
    await vault.restoreDocument(deleted);
    final back = (await vault.document(id))!;
    expect(
      (back.name, back.categoryId, back.file.id, back.expiresOn),
      ('Office ID card', 'vault-identity', photo.id, DateTime(2026, 12, 1)),
    );
    expect(back.createdAt, deleted.createdAt);
    await vault.restoreDocument(deleted);
    expect(await vault.documents(), hasLength(1), reason: 'putting it back twice keeps one');
  });

  test('a category of your own is added after the defaults; its name must be new', () async {
    final id = await vault.addCategory(name: ' Property ', colour: 5, icon: 'home');
    final categories = await vault.categories();
    expect(categories.last.id, id);
    expect(
      (categories.last.name, categories.last.colour, categories.last.icon, categories.last.builtIn),
      ('Property', 5, 'home', false),
    );
    expect(vault.addCategory(name: 'property', colour: 0, icon: 'id'), fails(VaultFailure.duplicateCategory));
    expect(vault.addCategory(name: 'IDENTITY', colour: 0, icon: 'id'), fails(VaultFailure.duplicateCategory));
    expect(vault.addCategory(name: ' ', colour: 0, icon: 'id'), fails(VaultFailure.badName));
    expect(
      vault.addCategory(name: 'x' * (VaultRules.categoryNameMax + 1), colour: 0, icon: 'id'),
      fails(VaultFailure.badName),
    );
  });

  test('a default keeps its name; its colour and icon change (owner, 11 Dec 2026)', () async {
    expect(
      vault.updateCategory('vault-medical', name: 'Health', colour: 1, icon: 'health'),
      fails(VaultFailure.builtInCategory),
    );
    await vault.updateCategory('vault-medical', name: 'Medical', colour: 1, icon: 'doc');
    final medical = (await vault.categories()).firstWhere((k) => k.id == 'vault-medical');
    expect((medical.name, medical.colour, medical.icon), ('Medical', 1, 'doc'));
  });

  test('your own category can be renamed', () async {
    final id = await vault.addCategory(name: 'Property', colour: 5, icon: 'home');
    await vault.updateCategory(id, name: 'House papers', colour: 2, icon: 'doc');
    final own = (await vault.categories()).last;
    expect((own.name, own.colour, own.icon), ('House papers', 2, 'doc'));
    expect(vault.updateCategory(id, name: 'Other', colour: 2, icon: 'doc'), fails(VaultFailure.duplicateCategory));
  });

  test('only your own category with no documents can be deleted (owner, 11 Dec 2026)', () async {
    final id = await vault.addCategory(name: 'Property', colour: 5, icon: 'home');
    final doc = await vault.addDocument(pdf, DocumentInput(name: 'Sale deed', categoryId: id));
    expect(vault.deleteCategory(id), fails(VaultFailure.categoryNotEmpty));
    expect(vault.deleteCategory('vault-other'), fails(VaultFailure.builtInCategory));
    await vault.deleteDocument(doc);
    await vault.deleteCategory(id);
    expect(await vault.categories(), hasLength(7));
  });

  test('days left and expiring soon count whole days from today', () {
    VaultDocument expiring(DateTime? on) =>
        VaultDocument(id: 'd', name: 'D', categoryId: 'k', file: pdf, createdAt: now, updatedAt: now, expiresOn: on);
    final today = DateTime(2026, 12, 11, 23, 30);
    expect(expiring(null).daysLeft(today), isNull);
    expect(expiring(DateTime(2026, 12, 11)).daysLeft(today), 0);
    expect(expiring(DateTime(2026, 12, 30)).daysLeft(today), 19);
    expect(expiring(DateTime(2026, 12, 1)).daysLeft(today), -10);
    expect(expiring(DateTime(2027, 1, 10)).expiringSoon(today), isTrue, reason: '30 days');
    expect(expiring(DateTime(2027, 1, 11)).expiringSoon(today), isFalse, reason: '31 days');
    expect(expiring(DateTime(2026, 12, 1)).expiringSoon(today), isTrue, reason: 'expired');
    expect(expiring(null).expiringSoon(today), isFalse);
  });
}
