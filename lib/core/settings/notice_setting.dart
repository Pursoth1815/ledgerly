import '../database/app_database.dart';
import 'settings_dao.dart';

/// Up to when detected payments have been announced or seen in Loopd, so
/// each one is announced at most once, even when a job is cut short.
class NoticeSettingStore {
  NoticeSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'notices.seen_until';

  final SettingsDao _dao;

  /// Milliseconds since 1970 (UTC); null before the first one.
  Future<int?> seenUntil() async => int.tryParse(await _dao.read(key) ?? '');

  Future<void> saveSeenUntil(int at) => _dao.write(key, '$at');
}
