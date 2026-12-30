import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import 'settings_dao.dart';

part 'setup_setting.g.dart';

/// Why Set up Loopd opens by itself (Phase 14, part 3, mockups 31b and 31c).
enum SetupReason { firstOpen, restored }

/// Set up Loopd still to be shown: written when the first name is given or a
/// backup is restored, and removed once the sheet is closed. A phone that was
/// already set up never gets it.
class SetupStore {
  SetupStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'setup.pending';

  final SettingsDao _dao;

  Future<SetupReason?> load() async => SetupReason.values.asNameMap()[await _dao.read(key)];

  Future<void> save(SetupReason reason) => _dao.write(key, reason.name);

  Future<void> clear() => _dao.remove(key);
}

/// Read in `bootstrap()`, so Set up Loopd opens before anything else asks.
/// Overridden there.
@Riverpod(keepAlive: true)
SetupReason? initialSetup(Ref ref) => null;

@Riverpod(keepAlive: true)
class PendingSetup extends _$PendingSetup {
  @override
  SetupReason? build() => ref.watch(initialSetupProvider);

  Future<void> start(SetupReason reason) async {
    await SetupStore(ref.read(appDatabaseProvider)).save(reason);
    state = reason;
  }

  Future<void> finish() async {
    state = null;
    await SetupStore(ref.read(appDatabaseProvider)).clear();
  }
}
