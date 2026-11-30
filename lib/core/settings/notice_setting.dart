import '../database/app_database.dart';
import 'settings_dao.dart';

/// Up to when detected payments have been announced or seen in Loopd, so
/// each one is announced at most once, even when a job is cut short.
class NoticeSettingStore {
  NoticeSettingStore(this._db) : _dao = SettingsDao(_db);

  static const key = 'notices.seen_until';

  final AppDatabase _db;
  final SettingsDao _dao;

  /// Milliseconds since 1970 (UTC); null before the first one.
  Future<int?> seenUntil() async => int.tryParse(await _dao.read(key) ?? '');

  Future<void> saveSeenUntil(int at) => _dao.write(key, '$at');

  /// Moves it on to [at], never back: the app and a background job can both
  /// save it, and going back would announce what was already seen. Only a
  /// time after [now], left by a clock that was set back, is replaced.
  Future<void> advanceSeenUntil(int at, {required int now}) => _db.transaction(() async {
    final saved = await seenUntil();
    if (saved == null || saved > now || saved < at) await saveSeenUntil(at);
  });
}
