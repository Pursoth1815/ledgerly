import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../vault/vault_types.dart';
import 'settings_dao.dart';

part 'parking_setting.g.dart';

/// Where the owner parked (Phase 13, part 1, ADR 0025): a place, a photo, or
/// both.
@immutable
class ParkedSpot {
  const ParkedSpot({required this.at, this.place, this.photo});

  final DateTime at;
  final ({double latitude, double longitude, double metres})? place;

  /// In the encrypted file store, like the profile picture (ADR 0010).
  final VaultFile? photo;
}

/// Keeps the one spot as a setting, in the encrypted database.
class ParkingStore {
  ParkingStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'parking.spot';

  final SettingsDao _dao;

  Future<ParkedSpot?> load() async {
    final saved = await _dao.read(key);
    if (saved == null) return null;
    try {
      final json = jsonDecode(saved) as Map<String, Object?>;
      final place = json['place'] as Map<String, Object?>?;
      final photo = json['photo'] as Map<String, Object?>?;
      return ParkedSpot(
        at: DateTime.fromMillisecondsSinceEpoch(json['at']! as int),
        place: place == null
            ? null
            : (
                latitude: (place['lat']! as num).toDouble(),
                longitude: (place['lng']! as num).toDouble(),
                metres: (place['metres']! as num).toDouble(),
              ),
        photo: photo == null
            ? null
            : VaultFile(id: photo['id']! as String, kind: VaultFileKind.image, pages: 1, bytes: photo['bytes']! as int),
      );
    } on Object {
      return null;
    }
  }

  Future<void> save(ParkedSpot? spot) => spot == null
      ? _dao.remove(key)
      : _dao.write(
          key,
          jsonEncode({
            'at': spot.at.millisecondsSinceEpoch,
            if (spot.place case final place?)
              'place': {'lat': place.latitude, 'lng': place.longitude, 'metres': place.metres},
            if (spot.photo case final photo?) 'photo': {'id': photo.id, 'bytes': photo.bytes},
          }),
        );
}

/// Where the owner parked; null when nothing is. A photo let go of here is
/// deleted at the next start, so Undo can still bring it back.
@Riverpod(keepAlive: true)
class Parking extends _$Parking {
  ParkingStore get _store => ParkingStore(ref.read(appDatabaseProvider));

  @override
  Future<ParkedSpot?> build() => _store.load();

  /// Adds a place or a photo to the spot, or starts a new one now.
  Future<void> add({({double latitude, double longitude, double metres})? place, VaultFile? photo}) async {
    final spot = await future;
    await save(ParkedSpot(at: spot?.at ?? DateTime.now(), place: place ?? spot?.place, photo: photo ?? spot?.photo));
  }

  Future<void> save(ParkedSpot? spot) async {
    await _store.save(spot);
    state = AsyncData(spot);
  }
}
