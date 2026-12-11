import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import 'settings_dao.dart';

part 'vault_lock_setting.g.dart';

/// More › Vault lock (round 33): on, the Vault asks for the fingerprint,
/// face or PIN each time it is opened; off, App lock alone guards it
/// (proposal section 8). It is on until the owner turns it off.
class VaultLockSettingStore {
  VaultLockSettingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'privacy.vault_lock';

  final SettingsDao _dao;

  /// Only "off" is stored; anything else is on.
  Future<bool> load() async => await _dao.read(key) != 'off';

  Future<void> save({required bool on}) => on ? _dao.remove(key) : _dao.write(key, 'off');

  Stream<bool> watch() {
    StreamSubscription<bool>? changes;
    late final StreamController<bool> controller;
    controller = StreamController<bool>(
      onListen: () {
        unawaited(load().then(controller.add, onError: controller.addError));
        changes = _dao.watchChanges().asyncMap((_) => load()).listen(controller.add, onError: controller.addError);
      },
      onCancel: () async {
        await changes?.cancel();
        await controller.close();
      },
    );
    return controller.stream.distinct();
  }
}

/// Whether the Vault lock setting is on, as it changes. App lock decides
/// whether it may be off (it may only while App lock is on; owner, 11 Dec
/// 2026).
@riverpod
Stream<bool> vaultLockSetting(Ref ref) => VaultLockSettingStore(ref.watch(appDatabaseProvider)).watch();
