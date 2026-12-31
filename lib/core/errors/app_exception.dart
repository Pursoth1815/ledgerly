/// The exceptions the app raises on purpose (ADR 0014).
///
/// Raw exceptions (SQLite, platform channels, I/O) are converted into one of
/// these at the data and platform edges. Screens turn them into words through a
/// single mapping. New cases are added here when the phase that needs them is
/// built.
library;

sealed class AppException implements Exception {
  const AppException();

  /// A stable, data-free code for logs and support, for example `key.key_missing`.
  String get code;

  @override
  String toString() => '$runtimeType($code)';
}

/// Why the database key could not be read. The `code` values match the Pigeon
/// contract in `pigeons/platform_api.dart`.
enum KeyAccessFailure {
  keyMissing('key_missing'),
  keyCorrupt('key_corrupt'),
  keystoreUnavailable('keystore_unavailable');

  const KeyAccessFailure(this.code);

  final String code;

  /// Unknown codes are treated as an unavailable Keystore, never as success.
  static KeyAccessFailure fromCode(String code) =>
      values.firstWhere((failure) => failure.code == code, orElse: () => keystoreUnavailable);
}

final class KeyAccessException extends AppException {
  const KeyAccessException(this.failure);

  final KeyAccessFailure failure;

  @override
  String get code => 'key.${failure.code}';
}

/// Why the encrypted database could not be opened.
enum DatabaseOpenFailure {
  /// The SQLite library in the app is not SQLCipher, so nothing is opened.
  encryptionUnavailable('encryption_unavailable'),

  /// The key does not open this database file.
  keyMismatch('key_mismatch'),

  /// Any other failure while opening or migrating.
  openFailed('open_failed');

  const DatabaseOpenFailure(this.code);

  final String code;
}

final class DatabaseOpenException extends AppException {
  const DatabaseOpenException(this.failure);

  final DatabaseOpenFailure failure;

  @override
  String get code => 'database.${failure.code}';
}

/// Why the ledger refused a change (ADR 0006). Nothing is written when one
/// of these is thrown.
enum LedgerFailure {
  /// The postings do not sum to zero.
  unbalanced('unbalanced'),

  /// A transaction needs at least two postings.
  tooFewPostings('too_few_postings'),

  /// An amount must be a positive number of paise.
  invalidAmount('invalid_amount'),

  /// The postings do not have this kind's fixed shape.
  wrongShape('wrong_shape'),

  /// The payment method does not fit the funding account, or is missing or
  /// not allowed for this kind.
  methodMismatch('method_mismatch'),

  /// A refund must point to a live expense.
  refundWithoutOriginal('refund_without_original'),

  /// Refunds can never add up to more than the original.
  refundExceedsOriginal('refund_exceeds_original'),

  /// A purchase with live refunds is deleted only together with them.
  hasLiveRefunds('has_live_refunds'),

  /// Undo works only while nothing has changed since.
  changedSince('changed_since'),

  /// The transaction or account does not exist.
  notFound('not_found'),

  /// A transaction with this id already exists, such as a detected payment
  /// confirmed twice (ADR 0007).
  alreadyRecorded('already_recorded'),

  /// New money cannot be recorded against a removed account.
  accountRemoved('account_removed'),

  /// Built-in accounts, such as Cash in hand, cannot be removed.
  systemAccount('system_account'),

  /// An account or card needs a nickname, a bank and exactly four digits.
  invalidAccount('invalid_account'),

  /// These last four digits are already saved for another bank account, or
  /// another card. The Add sheet checks this as you type; the ledger checks
  /// again on save, so no other path can add a second one.
  duplicateAccount('duplicate_account'),

  /// Not a UPI ID, such as asha@okexample.
  invalidUpiId('invalid_upi_id'),

  /// This UPI ID is already saved, under this account or another.
  duplicateUpiId('duplicate_upi_id'),

  /// A category needs a name of at most [LedgerEngine.categoryNameMax]
  /// letters, a colour from 0 to 24 and an icon.
  invalidCategory('invalid_category'),

  /// Another category already has this name (ignoring case and spaces).
  duplicateCategory('duplicate_category'),

  /// Another category already has this colour or this icon; no two share
  /// either (owner, 18 Nov 2026).
  categoryLookTaken('category_look_taken'),

  /// There are already [LedgerEngine.categoryMax] categories, one for each
  /// colour and icon.
  categoryLimit('category_limit'),

  /// The default categories cannot be deleted or renamed, and a deleted
  /// category's expenses must move to one that stays.
  builtInCategory('built_in_category'),

  /// Lending needs a person's name.
  invalidPerson('invalid_person'),

  /// More would come back, or be written off, than is still owed.
  moreThanOwed('more_than_owed'),

  /// A loan cannot be deleted while something was paid back or written off.
  loanHasRepayments('loan_has_repayments'),

  /// A repayment or write-off cannot be dated before its loan.
  beforeLoan('before_loan'),

  /// A split bill needs at least one friend, each once with a share above
  /// ₹0, and leaves the owner a share above ₹0 (round 49).
  invalidSplit('invalid_split');

  const LedgerFailure(this.code);

  final String code;
}

final class LedgerException extends AppException {
  const LedgerException(this.failure);

  final LedgerFailure failure;

  @override
  String get code => 'ledger.${failure.code}';
}

/// Why a trip could not be saved (proposal section 7). Nothing is written
/// when one of these is thrown.
enum TravelFailure {
  /// From or To is empty.
  missingPlace('missing_place'),

  /// A ticket has no departure time.
  missingTime('missing_time'),

  /// A planned trip's book-by day is after the travel day.
  bookByAfterTravel('book_by_after_travel'),

  /// The trip was deleted.
  notFound('not_found');

  const TravelFailure(this.code);

  final String code;
}

final class TravelException extends AppException {
  const TravelException(this.failure);

  final TravelFailure failure;

  @override
  String get code => 'travel.${failure.code}';
}

/// Why a note or a task could not be saved (proposal section 8). Nothing is written
/// when one of these is thrown.
enum PlannerFailure {
  /// No title, words or checklist rows: nothing to keep.
  emptyNote('empty_note'),

  /// A task with no words.
  emptyTask('empty_task'),

  /// The note or task was deleted.
  notFound('not_found'),

  /// A payment is never ticked: it is paid or skipped.
  isPayment('is_payment');

  const PlannerFailure(this.code);

  final String code;
}

final class PlannerException extends AppException {
  const PlannerException(this.failure);

  final PlannerFailure failure;

  @override
  String get code => 'planner.${failure.code}';
}

/// Why a Vault document or category could not be saved (proposal section
/// 8). Nothing is written when one of these is thrown.
enum VaultFailure {
  /// A document or category with no name, or one too long.
  badName('bad_name'),

  /// Another category has this name.
  duplicateCategory('duplicate_category'),

  /// A default category keeps its name, and can't be deleted (owner, 11 Dec
  /// 2026).
  builtInCategory('built_in_category'),

  /// A category still holding documents can't be deleted.
  categoryNotEmpty('category_not_empty'),

  /// The document or category was deleted.
  notFound('not_found');

  const VaultFailure(this.code);

  final String code;
}

final class VaultException extends AppException {
  const VaultException(this.failure);

  final VaultFailure failure;

  @override
  String get code => 'vault.${failure.code}';
}

/// Why a ticket file could not be kept or opened (ADR 0010). The codes match
/// the Pigeon contract in `pigeons/platform_api.dart`.
enum FileFailure {
  /// Not a PDF or a photo.
  unsupported('unsupported'),

  /// Over the 20 MB limit.
  tooBig('too_big'),

  /// Damaged, empty, protected by a password, or could not be read.
  unreadable('unreadable'),

  /// The file is not on this phone, as after a restore from a backup.
  missing('missing'),

  /// The Keystore could not open the file key.
  keystoreUnavailable('keystore_unavailable');

  const FileFailure(this.code);

  final String code;

  /// Unknown codes are treated as an unreadable file.
  static FileFailure fromCode(String code) =>
      values.firstWhere((failure) => failure.code == code, orElse: () => unreadable);
}

final class FileException extends AppException {
  const FileException(this.failure);

  final FileFailure failure;

  @override
  String get code => 'file.${failure.code}';
}

/// Why a backup could not be made or opened (ADR 0011). The codes match the
/// Pigeon contract in `pigeons/platform_api.dart`.
enum BackupFailure {
  /// No backup key or folder yet.
  notSetUp('not_set_up'),

  /// The passphrase does not open this backup.
  wrongPassphrase('wrong_passphrase'),

  /// The Keystore could not wrap or unwrap the backup key.
  keystoreUnavailable('keystore_unavailable'),

  /// Loopd can no longer write to the chosen folder (it was deleted, or the
  /// app that holds it was removed): choose it again.
  folderLost('folder_lost'),

  /// The folder's storage is full.
  outOfSpace('out_of_space'),

  /// Writing failed for another reason.
  writeFailed('write_failed'),

  /// Reading the new backup back did not match what was written.
  verifyFailed('verify_failed'),

  /// The file is not a Loopd backup, or was made by a newer Loopd.
  notABackup('not_a_backup'),

  /// The picker or the run was cancelled.
  cancelled('cancelled'),

  /// Another backup is already running.
  busy('busy'),

  /// The weekly run in progress can't carry on (its record, its database
  /// copy or its backup key is gone), so it starts again.
  runLost('run_lost');

  const BackupFailure(this.code);

  final String code;

  /// Unknown codes are treated as a write failure, never as success.
  static BackupFailure fromCode(String code) =>
      values.firstWhere((failure) => failure.code == code, orElse: () => writeFailed);
}

final class BackupException extends AppException {
  const BackupException(this.failure);

  final BackupFailure failure;

  @override
  String get code => 'backup.${failure.code}';
}
