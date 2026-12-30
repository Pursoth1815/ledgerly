import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../database/database_opener.dart';
import '../database/encrypted_executor.dart';
import '../errors/app_exception.dart';
import '../ledger/ledger_engine.dart';
import '../platform/platform_api.g.dart';
import '../security/database_key_store.dart';
import '../settings/parking_setting.dart';
import '../settings/profile_photo_setting.dart';
import '../settings/setup_setting.dart';
import '../settings/weekly_backup_setting.dart';
import '../shows/shows_engine.dart';
import '../travel/travel_engine.dart';
import '../vault/vault_engine.dart';
import 'backup_dao.dart';
import 'backup_platform.dart';

part 'backup_engine.g.dart';

final _log = Logger('core.backup');

/// Where backup stands, for the Backup & restore page.
class BackupStatus {
  const BackupStatus({required this.isSetUp, this.folderUri, this.folderName, this.lastBackupAt, this.lastBackupBytes});

  /// A backup key and a folder exist.
  final bool isSetUp;
  final String? folderUri;

  /// Such as "Drive › Loopd backups".
  final String? folderName;

  /// The newest backup that was read back and found good.
  final DateTime? lastBackupAt;
  final int? lastBackupBytes;
}

/// The steps of Back up now, for its progress.
enum BackupStage { copying, encrypting, checking, tidying }

/// What one execution of the weekly backup did.
enum WeeklyOutcome {
  /// The newest good backup is less than a week old, or the switch is off.
  notDue,

  /// A backup was written, read back and kept.
  done,

  /// Asked to stop between parts; the next execution carries on.
  stopped,
}

/// The weekly switch, and why the last weekly run failed, if it did.
typedef WeeklyStatus = ({bool on, BackupFailure? failure});

/// The steps of a restore, as the restore sheet ticks them off (mockup 10j).
enum RestoreStep { unlocking, checkingParts, restoring, checkingData, switching }

/// Backups (ADR 0011): setup, Back up now with a read-back check, and keeping
/// the last three good backups. Restore and the passphrase sheets come in the
/// next two parts.
///
/// The database goes into a backup as a `sqlcipher_export` copy under a fresh
/// random key, so no unencrypted copy is ever written; that key travels only
/// inside the backup's encrypted manifest. The ticket files the trips refer to
/// go in too, decrypted and sealed straight into the backup by Kotlin (ADR
/// 0010), and come back with a restore.
class BackupEngine {
  BackupEngine(
    this._db,
    this._platform, {
    Future<Directory> Function()? workDir,
    Future<Directory> Function()? dataDir,
    Future<Uint8List> Function()? phoneKey,
    DateTime Function()? clock,
    Random? random,
  }) : _dao = BackupDao(_db),
       _weekly = WeeklyBackupSettingStore(_db),
       _workDir = workDir ?? getTemporaryDirectory,
       _dataDir = dataDir ?? getApplicationSupportDirectory,
       _phoneKey = phoneKey ?? (() => DatabaseKeyStore(KeyStoreApi()).databaseKey(createIfMissing: false)),
       _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final AppDatabase _db;
  final BackupDao _dao;
  final WeeklyBackupSettingStore _weekly;
  final BackupPlatform _platform;
  final Future<Directory> Function() _workDir;

  /// Where the database lives; a restore leaves its file here.
  final Future<Directory> Function() _dataDir;

  /// This phone's database key, which a restored database is re-encrypted with.
  final Future<Uint8List> Function() _phoneKey;
  final DateTime Function() _clock;
  final Random _random;

  /// One backup at a time in this engine, whichever engine object asks:
  /// Back up now, a restore, or the weekly job.
  static bool _running = false;

  /// A weekly backup is due a week, by the calendar, after the newest good
  /// one, so it comes on the same weekday (ADR 0011).
  static const weeklyEvery = 7;

  /// A weekly run not finished within this is given up (ADR 0011).
  static const weeklyGiveUp = Duration(days: 7);

  /// The good backups kept; older ones are removed once a new one is checked
  /// (owner, 17 Nov 2026).
  static const keep = 3;

  /// The shortest passphrase (owner, 17 Nov 2026).
  static const passphraseMin = 12;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  /// Where backup stands, as it changes: one query over both tables, so a
  /// change to either is seen.
  Stream<BackupStatus> watchStatus() => _dao.watchSummary().asyncMap((row) async {
    final (folderUri, folderName, finishedAt, totalBytes) = row;
    return BackupStatus(
      isSetUp: folderUri != null && await _platform.isSetUp(),
      folderUri: folderUri,
      folderName: folderName,
      lastBackupAt: finishedAt == null ? null : DateTime.fromMillisecondsSinceEpoch(finishedAt, isUtc: true).toLocal(),
      lastBackupBytes: totalBytes,
    );
  });

  /// The system folder picker; null when nothing was picked.
  Future<BackupFolder?> pickFolder() => _platform.pickFolder();

  /// Makes the backup key with [passphrase] and remembers [folder].
  Future<void> setUp({required String passphrase, required BackupFolder folder}) async {
    if (passphrase.length < passphraseMin) throw const BackupException(BackupFailure.writeFailed);
    await _platform.setUp(passphrase);
    await _dao.saveConfig(folderUri: folder.uri, folderName: folder.name, setUpAt: _now);
  }

  /// Backups go to [folder] from now on; earlier ones stay where they are.
  Future<void> changeFolder(BackupFolder folder) async {
    final config = await _dao.config() ?? (throw const BackupException(BackupFailure.notSetUp));
    await _dao.saveConfig(folderUri: folder.uri, folderName: folder.name, setUpAt: config.setUpAt);
    // A weekly failure such as a lost folder is answered.
    await _weekly.setFailure(null);
  }

  /// The weekly switch and the last weekly failure, as they change.
  Stream<WeeklyStatus> watchWeekly() => _weekly.watchChanges().asyncMap((_) async {
    final failed = await _weekly.failure();
    return (on: await _weekly.isOn(), failure: failed == null ? null : BackupFailure.fromCode(failed));
  }).distinct();

  /// Turns the weekly automatic backup on or off (10f). Off gives up any run
  /// in progress; one running now notices before its next part.
  Future<void> setWeekly({required bool on}) async {
    await _weekly.setOn(on);
    await _weekly.setFailure(null);
    await _platform.scheduleWeekly(on: on);
    if (!on && !_running) await _abandonWeekly();
  }

  /// Schedules the weekly check again if the switch is on: Android keeps it,
  /// but a restore or a new phone starts without it. Run when Loopd opens.
  Future<void> syncWeekly() async => _platform.scheduleWeekly(on: await _weekly.isOn());

  /// Every stored file the data uses: ticket files, Vault documents, shows'
  /// pictures, the profile picture and the parked spot's photo (ADR 0010). Each goes in the backup
  /// next to the database.
  Future<Set<String>> _storedFileIds() async => {
    ...await TravelEngine(_db).fileIds(),
    ...await VaultEngine(_db).fileIds(),
    ...await ShowsEngine(_db).fileIds(),
    ?(await ProfilePhotoStore(_db).load())?.id,
    ?(await ParkingStore(_db).load())?.photo?.id,
  };

  /// Copies the database and the stored files, encrypts them into the
  /// folder, reads it all back, then keeps only the last [keep] good
  /// backups. Throws a
  /// [BackupException]; a failed run leaves no files behind.
  Future<void> backUpNow({void Function(BackupStage stage)? onStage}) async {
    if (_running) throw const BackupException(BackupFailure.busy);
    _running = true;
    File? copy;
    try {
      final config = await _dao.config();
      if (config == null || !await _platform.isSetUp()) throw const BackupException(BackupFailure.notSetUp);
      if (!await _platform.canWrite(config.folderUri)) throw const BackupException(BackupFailure.folderLost);

      final started = _clock();
      final runId = _runId(started);
      await _dao.startRun(runId, config.folderUri, started.toUtc().millisecondsSinceEpoch);
      try {
        onStage?.call(BackupStage.copying);
        final key = _hexKey();
        copy = File(p.join((await _workDir()).path, 'backup-$runId.db'));
        await _exportDatabase(copy, key);

        onStage?.call(BackupStage.encrypting);
        final written = await _platform.write(
          runId: runId,
          folderUri: config.folderUri,
          databasePath: copy.path,
          databaseKeyHex: key,
          createdAt: started,
          schemaVersion: _db.schemaVersion,
          fileIds: (await _storedFileIds()).toList()..sort(),
        );
        await _dao.markWritten(runId, written.files, written.totalBytes);

        onStage?.call(BackupStage.checking);
        await _verify(config.folderUri, written.indexName, written.files);
        await _dao.finish(runId, verified: true, at: _now);
        // A good backup now answers a weekly failure.
        await _weekly.setFailure(null);
      } catch (_) {
        await _dao.finish(runId, verified: false, at: _now);
        rethrow;
      }

      onStage?.call(BackupStage.tidying);
      await _keepLastGood();
      _log.info('backup_done');
    } on BackupException catch (e) {
      _log.warning('backup_failed code=${e.failure.code}');
      rethrow;
    } on Exception catch (e) {
      _log.warning('backup_failed type=${e.runtimeType}');
      throw const BackupException(BackupFailure.writeFailed);
    } finally {
      _running = false;
      // The copy is small and encrypted; removed at once, whatever happened.
      if (copy != null) {
        for (final path in [copy.path, '${copy.path}-journal']) {
          final file = File(path);
          if (file.existsSync()) file.deleteSync();
        }
      }
    }
  }

  /// One execution of the weekly backup (ADR 0011), from the background job:
  /// once the newest good backup is a week old, a run takes one database
  /// copy and writes it part by part, checking [stopRequested] between
  /// parts. A stopped run carries on at the next execution, from the same
  /// copy; one not finished in [weeklyGiveUp] is given up and its files
  /// removed. Then it is read back and kept like Back up now. Throws a
  /// [BackupException], which is also remembered for the Backup page.
  Future<WeeklyOutcome> backUpWeekly({bool Function()? stopRequested}) async {
    if (_running) throw const BackupException(BackupFailure.busy);
    _running = true;
    try {
      final WeeklyOutcome outcome;
      try {
        outcome = await _weeklyStep(stopRequested ?? () => false);
      } on BackupException catch (e) {
        if (e.failure != BackupFailure.runLost) rethrow;
        // The run can't carry on (its copy or record is gone, or the
        // passphrase changed): start again, once.
        await _abandonWeekly();
        return await _weeklyStep(stopRequested ?? () => false);
      }
      if (outcome == WeeklyOutcome.done) await _weekly.setFailure(null);
      return outcome;
    } on BackupException catch (e) {
      _log.warning('weekly_failed code=${e.failure.code}');
      await _weekly.setFailure(e.failure.code);
      rethrow;
    } on Exception catch (e) {
      _log.warning('weekly_failed type=${e.runtimeType}');
      await _weekly.setFailure(BackupFailure.writeFailed.code);
      throw const BackupException(BackupFailure.writeFailed);
    } finally {
      _running = false;
    }
  }

  Future<WeeklyOutcome> _weeklyStep(bool Function() stopRequested) async {
    final config = await _dao.config();
    if (!await _weekly.isOn() || config == null || !await _platform.isSetUp()) {
      await _abandonWeekly();
      return WeeklyOutcome.notDue;
    }
    final latest = await _dao.latestVerified();
    var run = await _weekly.run();
    if (run != null) {
      final now = _clock().toUtc().millisecondsSinceEpoch;
      final stale =
          now - run.startedAt > weeklyGiveUp.inMilliseconds ||
          run.folderUri != config.folderUri ||
          // Back up now has made a newer one since.
          (latest != null && latest.startedAt > run.startedAt);
      if (stale) {
        await _abandonWeekly();
        run = null;
      }
    }
    if (run == null) {
      if (!_weeklyDue(latest)) return WeeklyOutcome.notDue;
      if (!await _platform.canWrite(config.folderUri)) throw const BackupException(BackupFailure.folderLost);
      run = await _startWeekly(config.folderUri);
    }

    if (!run.checking) {
      while (true) {
        if (stopRequested()) return WeeklyOutcome.stopped;
        if (!await _weekly.isOn()) {
          await _abandonWeekly();
          return WeeklyOutcome.notDue;
        }
        if (await _platform.writeNextPart(run.id) == 0) break;
      }
      final written = await _platform.finishRun(run.id, run.copyKey);
      final checking = run.asChecking();
      // Recorded with its files before anything else, so they are never
      // lost track of.
      await _db.transaction(() async {
        await _dao.recordWritten(run!.id, run.folderUri, run.startedAt, written.files, written.totalBytes);
        await _weekly.saveRun(checking);
      });
      run = checking;
    }

    // Only reading back is left; the native record and the copy can go.
    await _platform.endRun();
    _deleteCopy(run.copyPath);
    final files = (await _dao.run(run.id))?.fileNames;
    if (files == null) {
      await _weekly.clearRun();
      throw const BackupException(BackupFailure.runLost);
    }
    try {
      await _verify(run.folderUri, 'loopd-${run.id}.lpdb', files);
      await _dao.finish(run.id, verified: true, at: _now);
    } catch (_) {
      await _dao.finish(run.id, verified: false, at: _now);
      await _weekly.clearRun();
      rethrow;
    }
    await _weekly.clearRun();
    await _keepLastGood();
    return WeeklyOutcome.done;
  }

  /// Due once the newest good backup is [weeklyEvery] calendar days old.
  bool _weeklyDue(BackupRun? latest) {
    if (latest == null) return true;
    final at = DateTime.fromMillisecondsSinceEpoch(latest.finishedAt ?? latest.startedAt, isUtc: true).toLocal();
    final now = _clock().toLocal();
    final due = DateTime(at.year, at.month, at.day + weeklyEvery);
    return !DateTime(now.year, now.month, now.day).isBefore(due);
  }

  /// Takes the run's database copy, kept with the app's data so it lasts
  /// until the run ends, and plans the parts.
  Future<WeeklyRun> _startWeekly(String folderUri) async {
    final started = _clock();
    final id = _runId(started);
    final work = Directory(p.join((await _dataDir()).path, weeklyWorkFolder));
    // Copies left by a run given up are swept away.
    if (work.existsSync()) work.deleteSync(recursive: true);
    work.createSync(recursive: true);
    final run = WeeklyRun(
      id: id,
      startedAt: started.toUtc().millisecondsSinceEpoch,
      folderUri: folderUri,
      copyPath: p.join(work.path, 'weekly-$id.db'),
      copyKey: _hexKey(),
    );
    // Recorded first, so a stop from here on is cleaned up.
    await _weekly.saveRun(run);
    await _exportDatabase(File(run.copyPath), run.copyKey);
    await _platform.startRun(
      runId: id,
      folderUri: folderUri,
      databasePath: run.copyPath,
      createdAt: started,
      schemaVersion: _db.schemaVersion,
      fileIds: (await _storedFileIds()).toList()..sort(),
    );
    return run;
  }

  /// Gives up the weekly run in progress: its files, its copy and its
  /// records. A run already recorded and being read back keeps its files;
  /// keeping the last good backups removes them if it never passes.
  Future<void> _abandonWeekly() async {
    final run = await _weekly.run();
    if (run == null || run.checking) {
      await _platform.endRun();
    } else {
      await _platform.abandonRun(run.id);
    }
    if (run != null) _deleteCopy(run.copyPath);
    await _weekly.clearRun();
  }

  static void _deleteCopy(String path) {
    for (final name in [path, '$path-journal', '$path-wal', '$path-shm']) {
      final file = File(name);
      if (file.existsSync()) file.deleteSync();
    }
  }

  /// Where the weekly run keeps its database copy, inside the app's data.
  static const weeklyWorkFolder = 'backup-work';

  /// The backups in [folderUri], newest first.
  Future<List<FoundBackup>> listBackups(String folderUri) => _platform.listBackups(folderUri);

  /// Restores [indexName] from [folderUri] (ADR 0011): unlock it with
  /// [passphrase], read every part back, take the database out into a staging
  /// area, check it (integrity, migrations, the ledger's health check), and
  /// re-encrypt it with this phone's key. It is then left ready as
  /// [restoreFileName]; Loopd switches it in when it starts again
  /// ([restartToFinish]). Nothing on the phone changes until then, and a
  /// failure leaves nothing behind.
  Future<void> restore({
    required String folderUri,
    required String indexName,
    required String passphrase,
    void Function(RestoreStep step)? onStep,
  }) async {
    if (_running) throw const BackupException(BackupFailure.busy);
    _running = true;
    final dir = await _dataDir();
    final staging = Directory(p.join(dir.path, 'restore'));
    try {
      if (staging.existsSync()) staging.deleteSync(recursive: true);
      staging.createSync(recursive: true);
      final incoming = File(p.join(staging.path, 'incoming.db'));

      onStep?.call(RestoreStep.unlocking);
      final opened = await _platform.openBackup(folderUri: folderUri, indexName: indexName, passphrase: passphrase);
      if (opened.schemaVersion > _db.schemaVersion) throw const BackupException(BackupFailure.notABackup);

      onStep?.call(RestoreStep.checkingParts);
      await _platform.verifyOpenedBackup();

      onStep?.call(RestoreStep.restoring);
      final key = await _platform.extractOpenedDatabase(incoming.path);

      onStep?.call(RestoreStep.checkingData);
      await _prepareRestored(incoming, key);

      onStep?.call(RestoreStep.switching);
      // Only once the database has passed its checks: re-encrypted with
      // this phone's key. Any the restored trips and documents don't use
      // are swept away at the next start.
      await _platform.restoreOpenedFiles();
      final ready = File(p.join(dir.path, restoreFileName));
      if (ready.existsSync()) ready.deleteSync();
      incoming.renameSync(ready.path);
      _log.info('restore_ready');
    } on BackupException catch (e) {
      _log.warning('restore_failed code=${e.failure.code}');
      rethrow;
    } on Exception catch (e) {
      _log.warning('restore_failed type=${e.runtimeType}');
      throw const BackupException(BackupFailure.writeFailed);
    } finally {
      _running = false;
      if (staging.existsSync()) staging.deleteSync(recursive: true);
    }
  }

  /// Changes the passphrase (ADR 0011): after checking [current], a new
  /// backup key wrapped by [next]. The caller then backs up at once, so a
  /// backup with the new passphrase exists; older ones keep the old one.
  Future<void> changePassphrase({required String current, required String next}) async {
    if (next.length < passphraseMin) throw const BackupException(BackupFailure.writeFailed);
    await _platform.changePassphrase(current: current, next: next);
  }

  /// Asks for fingerprint, face or the phone's PIN before a reset.
  Future<bool> confirmOwner() =>
      _platform.confirmOwner(title: 'Confirm it’s you', subtitle: 'To set a new backup passphrase on this phone');

  /// A forgotten passphrase, on this phone only (owner, 17 Nov 2026): the same
  /// backup key wrapped by [next], right after [confirmOwner]. New backups use
  /// it; older ones still need the old passphrase.
  Future<void> resetPassphrase(String next) async {
    if (next.length < passphraseMin) throw const BackupException(BackupFailure.writeFailed);
    await _platform.resetPassphrase(next);
  }

  /// Starts Loopd again, so the restored database is switched in.
  Future<void> restartToFinish() => _platform.restartApp();

  /// Opens the restored copy with its own key, checks it, brings it up to
  /// this version, and re-encrypts it with this phone's key as one file.
  Future<void> _prepareRestored(File file, String backupKeyHex) async {
    final restored = AppDatabase(NativeDatabase(file, setup: (database) => applyEncryption(database, backupKeyHex)));
    try {
      final integrity = await restored.customSelect('PRAGMA integrity_check').get();
      if (integrity.length != 1 || integrity.single.data.values.single != 'ok') {
        throw const BackupException(BackupFailure.verifyFailed);
      }
      // Opening ran the migrations; the money must still add up.
      if ((await LedgerEngine(restored).healthCheck()).isNotEmpty) {
        throw const BackupException(BackupFailure.verifyFailed);
      }
      await _forgetUnreachableFolders(restored);
      // This phone's permissions and passwords are not in a backup (31c).
      await SetupStore(restored).save(SetupReason.restored);
      final phoneKey = await _phoneKey();
      final hex = phoneKey.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      await restored.customStatement("PRAGMA rekey = \"x'$hex'\"");
    } finally {
      // Closing the last connection folds the WAL back in, leaving one file.
      await restored.close();
    }
  }

  /// A backup from another phone carries that phone's folder, which this one
  /// cannot reach: drop it, so backup here starts with its own setup.
  Future<void> _forgetUnreachableFolders(AppDatabase restored) async {
    final dao = BackupDao(restored);
    final config = await dao.config();
    if (config != null && !await _platform.canWrite(config.folderUri)) {
      await restored.customStatement('DELETE FROM backup_configs');
    }
    for (final run in await dao.runs()) {
      if (!await _platform.canWrite(run.folderUri)) await dao.deleteRun(run.id);
    }
  }

  /// Reads the run back; on a mismatch, once more, then removes its files.
  Future<void> _verify(String folderUri, String indexName, List<String> files) async {
    try {
      await _platform.verify(folderUri: folderUri, indexName: indexName);
    } on BackupException catch (first) {
      if (first.failure != BackupFailure.verifyFailed) rethrow;
      try {
        await _platform.verify(folderUri: folderUri, indexName: indexName);
      } on BackupException {
        await _platform.delete(folderUri: folderUri, names: files).catchError((_) {});
        rethrow;
      }
    }
  }

  /// Removes good backups beyond the newest [keep], and the files of failed
  /// runs; only runs Loopd recorded, so nothing else in the folder is touched.
  /// A folder that cannot be reached is skipped and tried again next time.
  Future<void> _keepLastGood() async {
    final runs = await _dao.runs();
    // The weekly run being read back is not finished yet.
    final weekly = (await _weekly.run())?.id;
    var good = 0;
    for (final run in runs) {
      final stays = run.status == 'verified' && good++ < keep;
      if (stays || run.id == weekly) continue;
      try {
        if (run.fileNames.isNotEmpty) {
          if (!await _platform.canWrite(run.folderUri)) continue;
          await _platform.delete(folderUri: run.folderUri, names: run.fileNames);
        }
        await _dao.deleteRun(run.id);
      } on BackupException {
        // Left for the next run.
      }
    }
  }

  /// A copy of the open database under [hexKey], made by SQLCipher itself.
  Future<void> _exportDatabase(File target, String hexKey) async {
    if (target.existsSync()) target.deleteSync();
    await _db.customStatement('ATTACH DATABASE ? AS backup_copy KEY ?', [target.path, "x'$hexKey'"]);
    try {
      await _db.customSelect("SELECT sqlcipher_export('backup_copy')").get();
      // sqlcipher_export does not carry the schema version; restore needs it.
      await _db.customStatement('PRAGMA backup_copy.user_version = ${_db.schemaVersion}');
    } finally {
      await _db.customStatement('DETACH DATABASE backup_copy');
    }
  }

  /// "20261118-153012-4f2a": when, plus a little randomness.
  String _runId(DateTime at) {
    final l = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final tail = _random.nextInt(0x10000).toRadixString(16).padLeft(4, '0');
    return '${l.year}${two(l.month)}${two(l.day)}-${two(l.hour)}${two(l.minute)}${two(l.second)}-$tail';
  }

  String _hexKey() => List.generate(32, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

/// The backup engine. Restore and passphrase changes join it in parts 6b and 6c.
@Riverpod(keepAlive: true)
BackupEngine backupEngine(Ref ref) => BackupEngine(ref.watch(appDatabaseProvider), ref.watch(backupPlatformProvider));
