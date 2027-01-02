import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/reminders/document_reminders.dart';
import 'package:loopd/core/vault/vault_engine.dart';
import 'package:loopd/core/vault/vault_types.dart';

import '../../support/fake_journey_platform.dart';

/// The Vault's expiry reminders sent to Kotlin (mockup V10). Made-up
/// documents and dates.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final today = DateTime(2026, 12, 11, 15);

  VaultDocument document(String id, DateTime? expires, {String name = 'Bike insurance policy'}) => VaultDocument(
    id: id,
    name: name,
    categoryId: 'vault-insurance',
    file: const VaultFile(id: 'f', kind: VaultFileKind.pdf, pages: 1, bytes: 1200),
    createdAt: today,
    updatedAt: today,
    expiresOn: expires,
  );

  test('one for each expiry date from today on, a month before at 9:00 am', () {
    final notices = documentNotices([
      document('a', DateTime(2027, 1, 2)),
      document('b', DateTime(2026, 12, 11)),
      document('c', DateTime(2026, 12, 10)),
      document('d', null),
    ], today);
    expect(notices.map((n) => n.documentId), ['a', 'b']);
    final a = notices.first;
    expect(a.date, '2026-12-02');
    expect(a.expires, '2027-01-02');
    expect(a.minute, 9 * 60);
    expect(a.name, 'Bike insurance policy');
    expect(a.expiresText, '2 Jan');
    // A reminder day already past is sent as it is: Kotlin moves it to the
    // next morning, once.
    expect(notices.last.date, '2026-11-11');
  });

  test('a month before, or the last day of a shorter month', () {
    expect(VaultRules.remindDay(DateTime(2027, 3, 31)), DateTime(2027, 2, 28));
    expect(VaultRules.remindDay(DateTime(2028, 3, 30)), DateTime(2028, 2, 29));
    expect(VaultRules.remindDay(DateTime(2027, 1, 31)), DateTime(2026, 12, 31));
  });

  test('the documents are sent when they change, and a deleted one is left out', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final vault = VaultEngine(database);
    await vault.ensureDefaults();
    final platform = FakeJourneyPlatform();
    final reminders = DocumentReminders(platform, vault, clock: () => today)..start();
    addTearDown(reminders.stop);

    final id = await vault.addDocument(
      const VaultFile(id: 'f1', kind: VaultFileKind.image, pages: 1, bytes: 1200),
      DocumentInput(name: 'Passport', categoryId: 'vault-identity', expiresOn: DateTime(2031, 3, 14)),
    );
    await pumpEventQueue();
    expect(platform.documentsSynced.last.single.documentId, id);
    expect(platform.documentsSynced.last.single.date, '2031-02-14');

    final sent = platform.documentsSynced.length;
    await vault.editDocument(
      id,
      DocumentInput(name: 'Passport', categoryId: 'vault-finance', expiresOn: DateTime(2031, 3, 14)),
    );
    await pumpEventQueue();
    // Only its category changed: nothing new to send.
    expect(platform.documentsSynced.length, sent);

    await vault.deleteDocument(id);
    await pumpEventQueue();
    expect(platform.documentsSynced.last, isEmpty);
  });
}
