import '../database/app_database.dart';
import 'settings_dao.dart';

/// Where the SMS scan stopped: the newest message read so far, by the time
/// it arrived and the inbox's row id (ADR 0007).
class SmsCheckpoint {
  const SmsCheckpoint(this.receivedAt, this.rowId);

  static const start = SmsCheckpoint(0, 0);

  /// Milliseconds since 1970 (UTC).
  final int receivedAt;
  final int rowId;

  @override
  bool operator ==(Object other) => other is SmsCheckpoint && other.receivedAt == receivedAt && other.rowId == rowId;

  @override
  int get hashCode => Object.hash(receivedAt, rowId);
}

/// SMS capture's settings (proposal section 5): on or off, and where the
/// last scan stopped. The personal build only.
class SmsCaptureSettingStore {
  SmsCaptureSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const enabledKey = 'sms.capture';
  static const checkpointKey = 'sms.checkpoint';

  final SettingsDao _dao;

  Future<bool> isEnabled() async => await _dao.read(enabledKey) == 'on';

  Future<void> setEnabled({required bool enabled}) => enabled ? _dao.write(enabledKey, 'on') : _dao.remove(enabledKey);

  /// Null until the first import has chosen where to start.
  Future<SmsCheckpoint?> checkpoint() async {
    final parts = (await _dao.read(checkpointKey))?.split(':');
    if (parts == null || parts.length != 2) return null;
    final at = int.tryParse(parts[0]);
    final row = int.tryParse(parts[1]);
    return at == null || row == null ? null : SmsCheckpoint(at, row);
  }

  Future<void> saveCheckpoint(SmsCheckpoint checkpoint) =>
      _dao.write(checkpointKey, '${checkpoint.receivedAt}:${checkpoint.rowId}');
}
