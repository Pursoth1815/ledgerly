// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'screen_brightness.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The window's brightness; replaced in tests.

@ProviderFor(screenBrightness)
final screenBrightnessProvider = ScreenBrightnessProvider._();

/// The window's brightness; replaced in tests.

final class ScreenBrightnessProvider extends $FunctionalProvider<ScreenBrightness, ScreenBrightness, ScreenBrightness>
    with $Provider<ScreenBrightness> {
  /// The window's brightness; replaced in tests.
  ScreenBrightnessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenBrightnessProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenBrightnessHash();

  @$internal
  @override
  $ProviderElement<ScreenBrightness> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  ScreenBrightness create(Ref ref) {
    return screenBrightness(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScreenBrightness value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<ScreenBrightness>(value));
  }
}

String _$screenBrightnessHash() => r'544f4c3b3039f53cf0b0b995c3998bcc1379cff1';
