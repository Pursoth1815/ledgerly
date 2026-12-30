import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../security/device_auth.dart';
import 'platform_api.g.dart';

part 'place_finder.g.dart';

final _log = Logger('core.place');

/// This phone's place (Phase 13, ADR 0025), read only when the owner taps
/// Parked here. Only how it went is logged, never the place. Android only
/// (iOS: Coming Soon).
class PlaceFinder {
  PlaceFinder([PlaceApi? api]) : _api = api ?? PlaceApi();

  final PlaceApi _api;

  bool get isAvailable => defaultTargetPlatform == TargetPlatform.android;

  /// Asks for the location the first time. App lock does not count Android's
  /// question as being away.
  Future<PlaceResult> find() => OutsideActivity.during(() async {
    try {
      final place = await _api.find();
      _log.info('place_find status=${place.status.name}');
      return place;
    } on PlatformException catch (error, stack) {
      _log.warning('place_find_failed', error, stack);
      return PlaceResult(status: PlaceStatus.notFound, latitude: 0, longitude: 0, metres: 0);
    }
  });

  /// The phone's Location page, to turn it on.
  Future<void> openLocationSettings() => _api.openLocationSettings();

  /// False when the phone has no maps app.
  Future<bool> openInMaps(double latitude, double longitude) async {
    try {
      return await _api.openInMaps(latitude, longitude);
    } on PlatformException catch (error) {
      // Only its code: the message could hold the place.
      _log.warning('maps_failed code=${error.code}');
      return false;
    }
  }
}

@Riverpod(keepAlive: true)
PlaceFinder placeFinder(Ref ref) => PlaceFinder();
