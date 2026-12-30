// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_finder.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(placeFinder)
final placeFinderProvider = PlaceFinderProvider._();

final class PlaceFinderProvider extends $FunctionalProvider<PlaceFinder, PlaceFinder, PlaceFinder>
    with $Provider<PlaceFinder> {
  PlaceFinderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placeFinderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placeFinderHash();

  @$internal
  @override
  $ProviderElement<PlaceFinder> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  PlaceFinder create(Ref ref) {
    return placeFinder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaceFinder value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<PlaceFinder>(value));
  }
}

String _$placeFinderHash() => r'ebe8fe5643608ea1f431f4e41ccc235c3b5c38c5';
