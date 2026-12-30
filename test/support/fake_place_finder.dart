import 'dart:async';

import 'package:loopd/core/platform/place_finder.dart';
import 'package:loopd/core/platform/platform_api.g.dart';

/// A made-up place, instead of Android's location and maps app.
class FakePlaceFinder implements PlaceFinder {
  PlaceStatus status = PlaceStatus.found;

  /// Keeps [find] waiting until it is completed.
  Completer<void>? hold;

  bool hasMaps = true;
  int finds = 0;
  int openedSettings = 0;
  final opened = <(double, double)>[];

  @override
  bool isAvailable = true;

  @override
  Future<PlaceResult> find() async {
    finds++;
    await hold?.future;
    return status == PlaceStatus.found
        ? PlaceResult(status: status, latitude: 10.5, longitude: 20.5, metres: 7.4)
        : PlaceResult(status: status, latitude: 0, longitude: 0, metres: 0);
  }

  @override
  Future<void> openLocationSettings() async => openedSettings++;

  @override
  Future<bool> openInMaps(double latitude, double longitude) async {
    opened.add((latitude, longitude));
    return hasMaps;
  }
}
