import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../vault/vault_types.dart';
import 'settings_dao.dart';

part 'profile_photo_setting.g.dart';

/// The owner's profile picture (owner, 12 Dec 2026): optional, added later
/// from More › Profile, never asked on the first open. The photo itself is
/// in the encrypted file store with the Vault's and the tickets' files (ADR
/// 0010); this keeps only which file it is. Backups include it (ADR 0011).
class ProfilePhotoStore {
  ProfilePhotoStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'profile.photo';

  final SettingsDao _dao;

  Future<VaultFile?> load() async {
    final saved = await _dao.read(key);
    if (saved == null) return null;
    try {
      final json = jsonDecode(saved) as Map<String, Object?>;
      return VaultFile(
        id: json['id']! as String,
        kind: VaultFileKind.fromDb(json['kind']! as String),
        pages: json['pages']! as int,
        bytes: json['bytes']! as int,
      );
    } on Object {
      return null;
    }
  }

  Future<void> save(VaultFile? photo) => photo == null
      ? _dao.remove(key)
      : _dao.write(
          key,
          jsonEncode({'id': photo.id, 'kind': photo.kind.db, 'pages': photo.pages, 'bytes': photo.bytes}),
        );
}

/// The profile picture's file; null when there is none.
@Riverpod(keepAlive: true)
class ProfilePhoto extends _$ProfilePhoto {
  ProfilePhotoStore get _store => ProfilePhotoStore(ref.read(appDatabaseProvider));

  @override
  Future<VaultFile?> build() => _store.load();

  Future<void> save(VaultFile? photo) async {
    await _store.save(photo);
    state = AsyncData(photo);
  }
}
