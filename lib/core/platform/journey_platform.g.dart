// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'journey_platform.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The journey notifications' platform; replaced in tests.

@ProviderFor(journeyPlatform)
final journeyPlatformProvider = JourneyPlatformProvider._();

/// The journey notifications' platform; replaced in tests.

final class JourneyPlatformProvider extends $FunctionalProvider<JourneyPlatform, JourneyPlatform, JourneyPlatform>
    with $Provider<JourneyPlatform> {
  /// The journey notifications' platform; replaced in tests.
  JourneyPlatformProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'journeyPlatformProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$journeyPlatformHash();

  @$internal
  @override
  $ProviderElement<JourneyPlatform> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  JourneyPlatform create(Ref ref) {
    return journeyPlatform(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(JourneyPlatform value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<JourneyPlatform>(value));
  }
}

String _$journeyPlatformHash() => r'b72a6f8671a36bd3858b33c29dbe086f300095af';
