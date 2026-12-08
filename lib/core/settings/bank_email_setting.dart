import '../database/app_database.dart';
import 'settings_dao.dart';

/// Whether bank emails are read (Phase 6, ADR 0018). The personal build
/// only. Off until the owner finishes the setup.
class BankEmailSettingStore {
  BankEmailSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const enabledKey = 'email.capture';

  final SettingsDao _dao;

  Future<bool> isEnabled() async => await _dao.read(enabledKey) == 'on';

  Future<void> setEnabled({required bool enabled}) => enabled ? _dao.write(enabledKey, 'on') : _dao.remove(enabledKey);
}
