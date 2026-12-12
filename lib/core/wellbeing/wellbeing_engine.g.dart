// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wellbeing_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(wellbeingEngine)
final wellbeingEngineProvider = WellbeingEngineProvider._();

final class WellbeingEngineProvider extends $FunctionalProvider<WellbeingEngine, WellbeingEngine, WellbeingEngine>
    with $Provider<WellbeingEngine> {
  WellbeingEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wellbeingEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wellbeingEngineHash();

  @$internal
  @override
  $ProviderElement<WellbeingEngine> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  WellbeingEngine create(Ref ref) {
    return wellbeingEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WellbeingEngine value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<WellbeingEngine>(value));
  }
}

String _$wellbeingEngineHash() => r'00eccd14b25a9869b50736e767b052e991047135';
