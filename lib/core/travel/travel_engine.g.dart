// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'travel_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(travelEngine)
final travelEngineProvider = TravelEngineProvider._();

final class TravelEngineProvider extends $FunctionalProvider<TravelEngine, TravelEngine, TravelEngine>
    with $Provider<TravelEngine> {
  TravelEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'travelEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$travelEngineHash();

  @$internal
  @override
  $ProviderElement<TravelEngine> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  TravelEngine create(Ref ref) {
    return travelEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TravelEngine value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<TravelEngine>(value));
  }
}

String _$travelEngineHash() => r'8424784cd598e52cdb9c420a525aefbbbf28839e';
