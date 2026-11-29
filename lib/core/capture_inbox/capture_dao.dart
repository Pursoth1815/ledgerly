import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/capture.dart';

part 'capture_dao.g.dart';

/// Reads and writes the capture inbox's tables. Used only inside
/// `core/capture_inbox` (architecture rule 4).
@DriftAccessor(tables: [CaptureDrafts, TransactionSources, MerchantMemory])
class CaptureDao extends DatabaseAccessor<AppDatabase> with _$CaptureDaoMixin {
  CaptureDao(super.attachedDatabase);

  /// Adds [draft] unless a message with the same identity is already kept.
  /// True when it was added.
  Future<bool> insertDraft(CaptureDraftsCompanion draft) async =>
      await into(captureDrafts).insert(draft, mode: InsertMode.insertOrIgnore) > 0;

  Future<CaptureDraft?> getDraft(String id) =>
      (select(captureDrafts)..where((row) => row.id.equals(id))).getSingleOrNull();

  Future<bool> hasIdentity(String identity) async =>
      await (select(captureDrafts)..where((row) => row.identity.equals(identity))).getSingleOrNull() != null;

  /// Whether a payment with this bank reference and amount is already kept:
  /// the same payment told twice (proposal section 5, step 7).
  Future<bool> hasReference(String senderCode, String reference, int amountPaise) async =>
      await (select(captureDrafts)
            ..where(
              (row) =>
                  row.senderCode.equals(senderCode) &
                  row.reference.equals(reference) &
                  row.amountPaise.equals(amountPaise) &
                  row.status.equals('deleted').not(),
            )
            ..limit(1))
          .getSingleOrNull() !=
      null;

  SimpleSelectStatement<$CaptureDraftsTable, CaptureDraft> _pending() => select(captureDrafts)
    ..where((row) => row.status.equals('pending'))
    ..orderBy([(row) => OrderingTerm.desc(row.occurredAt), (row) => OrderingTerm.desc(row.receivedAt)]);

  /// The items waiting in the Review Inbox, newest first, as they change.
  Stream<List<CaptureDraft>> watchPending() => _pending().watch();

  /// The same, read once.
  Future<List<CaptureDraft>> pending() => _pending().get();

  /// Everything one import found, whatever has happened to it since.
  Future<List<CaptureDraft>> draftsInBatch(String batch) =>
      (select(captureDrafts)..where((row) => row.batch.equals(batch))).get();

  Future<void> updateDraft(String id, CaptureDraftsCompanion changes) =>
      (update(captureDrafts)..where((row) => row.id.equals(id))).write(changes);

  /// Whether any detected item is already linked to [transactionId].
  Future<bool> hasSource(String transactionId) async =>
      await (select(transactionSources)
            ..where((row) => row.transactionId.equals(transactionId))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<void> addSource(String draftId, String transactionId, String role, int now) => into(transactionSources).insert(
    TransactionSourcesCompanion.insert(draftId: draftId, transactionId: transactionId, role: role, createdAt: now),
  );

  Future<void> removeSource(String draftId) =>
      (delete(transactionSources)..where((row) => row.draftId.equals(draftId))).go();

  Future<String?> rememberedCategory(String merchantKey) async => (await (select(
    merchantMemory,
  )..where((row) => row.merchantKey.equals(merchantKey))).getSingleOrNull())?.categoryId;

  Future<void> remember(String merchantKey, String categoryId, int now) => into(merchantMemory).insertOnConflictUpdate(
    MerchantMemoryCompanion.insert(merchantKey: merchantKey, categoryId: categoryId, updatedAt: now),
  );
}
