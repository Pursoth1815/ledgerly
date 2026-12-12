import 'dart:async';
import 'dart:io';

import 'package:loopd/core/backup/backup_platform.dart';
import 'package:loopd/core/errors/app_exception.dart';

/// The native half, faked: it records what it was asked and can fail on cue.
class FakeBackupPlatform implements BackupPlatform {
  bool keyMade = false;
  bool writable = true;
  int verifyFailures = 0;
  final calls = <String>[];
  final deleted = <List<String>>[];

  /// Inspects the database copy while it exists (the engine deletes it after).
  void Function(String path, String keyHex)? onWrite;
  Completer<void>? holdWrite;

  /// The last database copy written, kept so a restore can hand it back:
  /// (bytes, key). As a real backup holds it.
  (List<int>, String)? lastCopy;

  /// The passphrase the backup was "made" with; any other fails to open it.
  String passphrase = '';

  /// The schema version the "backup" reports.
  int? backupSchemaVersion;

  @override
  Future<BackupFolder?> pickFolder() async => (uri: 'content://tree/loopd', name: 'Phone › Loopd');

  @override
  Future<bool> canWrite(String folderUri) async => writable;

  @override
  Future<void> setUp(String passphrase) async {
    calls.add('setUp');
    keyMade = true;
    this.passphrase = passphrase;
  }

  @override
  Future<bool> isSetUp() async => keyMade;

  @override
  Future<WrittenRun> write({
    required String runId,
    required String folderUri,
    required String databasePath,
    required String databaseKeyHex,
    required DateTime createdAt,
    required int schemaVersion,
    List<String> fileIds = const [],
  }) async {
    calls.add('write');
    writtenFileIds = fileIds;
    onWrite?.call(databasePath, databaseKeyHex);
    lastCopy = (File(databasePath).readAsBytesSync(), databaseKeyHex);
    await holdWrite?.future;
    final files = ['loopd-$runId-p0001.lpdp', 'loopd-$runId.lpdb'];
    return (indexName: files.last, files: files, totalBytes: 4096);
  }

  /// How many parts a weekly run has.
  int runParts = 3;

  /// The weekly run's native record: (run id, parts written, of how many).
  (String, int, int)? runRecord;

  /// Fails the next part written with this, once.
  BackupFailure? failNextPart;

  /// Whether the weekly check is scheduled.
  bool weeklyScheduled = false;

  /// The weekly run's files given up.
  final abandoned = <String>[];

  /// The database copy a weekly run was planned over, and the key it ended with.
  String? runCopyPath;
  String? finishedKey;

  @override
  Future<int> startRun({
    required String runId,
    required String folderUri,
    required String databasePath,
    required DateTime createdAt,
    required int schemaVersion,
    List<String> fileIds = const [],
  }) async {
    calls.add('startRun');
    if (!File(databasePath).existsSync()) throw const BackupException(BackupFailure.runLost);
    runCopyPath = databasePath;
    writtenFileIds = fileIds;
    runRecord = (runId, 0, runParts);
    return runParts;
  }

  @override
  Future<int> writeNextPart(String runId) async {
    calls.add('part');
    final record = runRecord;
    if (record == null || record.$1 != runId) throw const BackupException(BackupFailure.runLost);
    final failure = failNextPart;
    if (failure != null) {
      failNextPart = null;
      throw BackupException(failure);
    }
    final (id, done, of) = record;
    if (done == of) return 0;
    runRecord = (id, done + 1, of);
    return of - done - 1;
  }

  @override
  Future<WrittenRun> finishRun(String runId, String databaseKeyHex) async {
    calls.add('finishRun');
    final record = runRecord;
    if (record == null || record.$1 != runId) throw const BackupException(BackupFailure.runLost);
    finishedKey = databaseKeyHex;
    lastCopy = (File(runCopyPath!).readAsBytesSync(), databaseKeyHex);
    final files = [for (var i = 1; i <= record.$3; i++) 'loopd-$runId-p000$i.lpdp', 'loopd-$runId.lpdb'];
    return (indexName: files.last, files: files, totalBytes: 4096 * record.$3);
  }

  @override
  Future<void> endRun() async {
    calls.add('endRun');
    runRecord = null;
  }

  @override
  Future<void> abandonRun(String runId) async {
    calls.add('abandonRun');
    if (runRecord?.$1 == runId) abandoned.add(runId);
    runRecord = null;
  }

  @override
  Future<void> scheduleWeekly({required bool on}) async => weeklyScheduled = on;

  @override
  Future<void> verify({required String folderUri, required String indexName}) async {
    calls.add('verify');
    if (verifyFailures > 0) {
      verifyFailures--;
      throw const BackupException(BackupFailure.verifyFailed);
    }
  }

  @override
  Future<void> delete({required String folderUri, required List<String> names}) async => deleted.add(names);

  @override
  Future<List<FoundBackup>> listBackups(String folderUri) async => [
    (indexName: 'loopd-20261115-020000-aaaa.lpdb', runId: '20261115-020000-aaaa', parts: 1, totalBytes: 44_600),
    (indexName: 'loopd-20261108-020000-bbbb.lpdb', runId: '20261108-020000-bbbb', parts: 1, totalBytes: 41_000),
  ];

  @override
  Future<OpenedBackup> openBackup({
    required String folderUri,
    required String indexName,
    required String passphrase,
  }) async {
    calls.add('open');
    if (passphrase != this.passphrase) throw const BackupException(BackupFailure.wrongPassphrase);
    return (
      runId: '20261115-020000-aaaa',
      createdAt: DateTime(2026, 11, 15, 2),
      appVersion: '0.1.0+1',
      schemaVersion: backupSchemaVersion ?? 8,
      parts: 1,
    );
  }

  @override
  Future<void> verifyOpenedBackup() async => calls.add('check');

  /// The ticket files the last run was asked to seal in.
  List<String> writtenFileIds = const [];

  @override
  Future<int> restoreOpenedFiles() async {
    calls.add('restore_files');
    return writtenFileIds.length;
  }

  @override
  Future<String> extractOpenedDatabase(String targetPath) async {
    calls.add('extract');
    final (bytes, key) = lastCopy ?? (throw const BackupException(BackupFailure.notABackup));
    File(targetPath).writeAsBytesSync(bytes);
    return key;
  }

  @override
  Future<void> restartApp() async => calls.add('restart');

  /// What the owner check answers.
  bool ownerConfirms = true;
  bool _confirmed = false;

  @override
  Future<void> changePassphrase({required String current, required String next}) async {
    calls.add('change');
    if (current != passphrase) throw const BackupException(BackupFailure.wrongPassphrase);
    passphrase = next;
  }

  @override
  Future<bool> confirmOwner({required String title, required String subtitle}) async {
    calls.add('confirm');
    return _confirmed = ownerConfirms;
  }

  @override
  Future<void> resetPassphrase(String next) async {
    calls.add('reset');
    if (!_confirmed) throw const BackupException(BackupFailure.cancelled);
    _confirmed = false;
    passphrase = next;
  }
}
