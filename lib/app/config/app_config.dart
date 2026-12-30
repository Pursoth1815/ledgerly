import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_config.g.dart';

/// Which build this is (ADR 0017).
enum Distribution {
  /// The sideloaded build you use every day. SMS detection lives here (Phase 3).
  personal,

  /// The build that could go to a store. It never contains SMS code or permissions.
  store,

  /// Loopd Tester, which the owner shares with friends from the personal
  /// build: SMS detection, but no Gmail and no internet permission.
  tester;

  /// Whether this build has the SMS permission and code.
  bool get readsSms => this != store;
}

/// Build-time configuration. The builds share all business code; they
/// differ only in what this says and in their Android manifests.
@immutable
class AppConfig {
  const AppConfig({required this.distribution});

  /// Reads the Android flavour (Flutter's `appFlavor`). A build without a
  /// flavour (tests, iOS) behaves like the store build, the one with fewer
  /// capabilities.
  factory AppConfig.fromFlavor(String? flavor) => switch (flavor) {
    'personal' => const AppConfig(distribution: Distribution.personal),
    // Android refuses a flavour name that starts with "test".
    'loopdtester' => const AppConfig(distribution: Distribution.tester),
    'store' || null => const AppConfig(distribution: Distribution.store),
    _ => throw ArgumentError.value(flavor, 'flavor', 'Unknown build flavour'),
  };

  final Distribution distribution;
}

@Riverpod(keepAlive: true)
AppConfig appConfig(Ref ref) => throw UnimplementedError('appConfigProvider is overridden in bootstrap');
