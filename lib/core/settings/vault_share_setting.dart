import '../database/app_database.dart';
import 'settings_dao.dart';

/// Whether Share has asked its question on this data: "The copy is not
/// encrypted …" is asked only once (ADR 0010). After that, Share goes
/// straight to Android's share sheet.
class VaultShareSettingStore {
  VaultShareSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'vault.share_asked';

  final SettingsDao _dao;

  Future<bool> asked() async => await _dao.read(key) == 'yes';

  Future<void> markAsked() => _dao.write(key, 'yes');
}
