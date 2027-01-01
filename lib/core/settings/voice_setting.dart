import '../database/app_database.dart';
import 'settings_dao.dart';

/// The language the mic listens in, as the owner left its switch.
enum VoiceLanguage {
  tamil('ta-IN', 'தமிழ்'),
  english('en-IN', 'English');

  const VoiceLanguage(this.code, this.label);

  /// What the speech app is asked for.
  final String code;

  /// As the switch shows it.
  final String label;
}

class VoiceSettingStore {
  VoiceSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'voice.language';

  final SettingsDao _dao;

  Future<VoiceLanguage> load() async =>
      await _dao.read(key) == VoiceLanguage.english.name ? VoiceLanguage.english : VoiceLanguage.tamil;

  Future<void> save(VoiceLanguage language) => _dao.write(key, language.name);
}
