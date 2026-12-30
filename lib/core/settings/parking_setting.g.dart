// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parking_setting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the owner parked; null when nothing is. A photo let go of here is
/// deleted at the next start, so Undo can still bring it back.

@ProviderFor(Parking)
final parkingProvider = ParkingProvider._();

/// Where the owner parked; null when nothing is. A photo let go of here is
/// deleted at the next start, so Undo can still bring it back.
final class ParkingProvider extends $AsyncNotifierProvider<Parking, ParkedSpot?> {
  /// Where the owner parked; null when nothing is. A photo let go of here is
  /// deleted at the next start, so Undo can still bring it back.
  ParkingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'parkingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$parkingHash();

  @$internal
  @override
  Parking create() => Parking();
}

String _$parkingHash() => r'f60770ec9b8a0998a9f0da5ee33425d1980df4e7';

/// Where the owner parked; null when nothing is. A photo let go of here is
/// deleted at the next start, so Undo can still bring it back.

abstract class _$Parking extends $AsyncNotifier<ParkedSpot?> {
  FutureOr<ParkedSpot?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ParkedSpot?>, ParkedSpot?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ParkedSpot?>, ParkedSpot?>,
              AsyncValue<ParkedSpot?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
