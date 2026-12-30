import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import 'settings_dao.dart';
import 'setup_setting.dart';

part 'profile_name_setting.g.dart';

/// The owner's real name (owner, 30 Nov 2026): Today greets them with it, and
/// it is compared with the names in bank SMS to spot self transfers. It is
/// kept only in Loopd's encrypted database, and never logged.
class ProfileNameStore {
  ProfileNameStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'profile.name';

  final SettingsDao _dao;

  Future<String?> load() => _dao.read(key);

  Future<void> save(String name) => _dao.write(key, name);
}

/// The name read in `bootstrap()` before the first frame, so the question is
/// never flashed at someone who has answered it. Overridden there.
@Riverpod(keepAlive: true)
String? initialProfileName(Ref ref) => null;

/// The owner's name; null until they have given it.
@Riverpod(keepAlive: true)
class ProfileName extends _$ProfileName {
  @override
  String? build() => ref.watch(initialProfileNameProvider);

  /// Saves the name with its spaces tidied. It is shown only once it is saved.
  Future<void> save(String name) async {
    final tidy = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    // The first name: Set up Loopd comes next (31b).
    if (state == null) await ref.read(pendingSetupProvider.notifier).start(SetupReason.firstOpen);
    await ProfileNameStore(ref.read(appDatabaseProvider)).save(tidy);
    state = tidy;
  }
}
