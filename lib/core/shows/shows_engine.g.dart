// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shows_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(showsEngine)
final showsEngineProvider = ShowsEngineProvider._();

final class ShowsEngineProvider extends $FunctionalProvider<ShowsEngine, ShowsEngine, ShowsEngine>
    with $Provider<ShowsEngine> {
  ShowsEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'showsEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$showsEngineHash();

  @$internal
  @override
  $ProviderElement<ShowsEngine> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  ShowsEngine create(Ref ref) {
    return showsEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShowsEngine value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<ShowsEngine>(value));
  }
}

String _$showsEngineHash() => r'51e980dccb09067fac8c2d4b0ed4afc7fbe2c074';

/// Every saved show, as it changes.

@ProviderFor(savedShows)
final savedShowsProvider = SavedShowsProvider._();

/// Every saved show, as it changes.

final class SavedShowsProvider
    extends $FunctionalProvider<AsyncValue<List<ShowTicket>>, List<ShowTicket>, Stream<List<ShowTicket>>>
    with $FutureModifier<List<ShowTicket>>, $StreamProvider<List<ShowTicket>> {
  /// Every saved show, as it changes.
  SavedShowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedShowsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedShowsHash();

  @$internal
  @override
  $StreamProviderElement<List<ShowTicket>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<ShowTicket>> create(Ref ref) {
    return savedShows(ref);
  }
}

String _$savedShowsHash() => r'c1f0dfbe6399b19ae0cab33cc411c125ffaa6222';
