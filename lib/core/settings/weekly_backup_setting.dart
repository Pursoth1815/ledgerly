import 'dart:convert';

import '../database/app_database.dart';
import 'settings_dao.dart';

/// The weekly run in progress (ADR 0011): written part by part over one or
/// more executions, from one database copy.
class WeeklyRun {
  const WeeklyRun({
    required this.id,
    required this.startedAt,
    required this.folderUri,
    required this.copyPath,
    required this.copyKey,
    this.checking = false,
  });

  /// Also in the file names: `loopd-<id>.lpdb`.
  final String id;

  /// When the database copy was taken, UTC milliseconds.
  final int startedAt;
  final String folderUri;

  /// The database copy and its key. The key is kept only here, in the
  /// encrypted database, until it goes into the backup's encrypted index.
  final String copyPath;
  final String copyKey;

  /// Every file is written and recorded; only reading it back is left.
  final bool checking;

  WeeklyRun asChecking() => WeeklyRun(
    id: id,
    startedAt: startedAt,
    folderUri: folderUri,
    copyPath: copyPath,
    copyKey: copyKey,
    checking: true,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'startedAt': startedAt,
    'folderUri': folderUri,
    'copyPath': copyPath,
    'copyKey': copyKey,
    'checking': checking,
  };

  static WeeklyRun? fromJson(String text) {
    try {
      final map = jsonDecode(text) as Map<String, dynamic>;
      return WeeklyRun(
        id: map['id'] as String,
        startedAt: map['startedAt'] as int,
        folderUri: map['folderUri'] as String,
        copyPath: map['copyPath'] as String,
        copyKey: map['copyKey'] as String,
        checking: map['checking'] as bool? ?? false,
      );
    } on Object {
      // A damaged record counts as none; the run starts again.
      return null;
    }
  }
}

/// The weekly automatic backup's switch (10f, off until turned on) and the
/// run in progress. Used by `core/backup`.
class WeeklyBackupSettingStore {
  WeeklyBackupSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const onKey = 'backup.weekly';
  static const runKey = 'backup.weekly_run';
  static const failureKey = 'backup.weekly_failure';

  final SettingsDao _dao;

  Future<bool> isOn() async => await _dao.read(onKey) == 'on';

  Future<void> setOn(bool on) => _dao.write(onKey, on ? 'on' : 'off');

  /// An event now and after each change to any setting.
  Stream<void> watchChanges() async* {
    yield null;
    yield* _dao.watchChanges();
  }

  /// Why the last weekly run failed (a backup failure code), until one
  /// succeeds or the switch is turned again.
  Future<String?> failure() => _dao.read(failureKey);

  Future<void> setFailure(String? code) => code == null ? _dao.remove(failureKey) : _dao.write(failureKey, code);

  Future<WeeklyRun?> run() async {
    final text = await _dao.read(runKey);
    return text == null ? null : WeeklyRun.fromJson(text);
  }

  Future<void> saveRun(WeeklyRun run) => _dao.write(runKey, jsonEncode(run.toJson()));

  Future<void> clearRun() => _dao.remove(runKey);
}
