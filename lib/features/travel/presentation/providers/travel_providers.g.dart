// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'travel_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which trips the Travel tab shows: all (null), trains or buses. The +
/// button adds a ticket of that kind (owner, 12 Dec 2026). Back to all when
/// the tab is left.

@ProviderFor(TravelShows)
final travelShowsProvider = TravelShowsProvider._();

/// Which trips the Travel tab shows: all (null), trains or buses. The +
/// button adds a ticket of that kind (owner, 12 Dec 2026). Back to all when
/// the tab is left.
final class TravelShowsProvider extends $NotifierProvider<TravelShows, TripKind?> {
  /// Which trips the Travel tab shows: all (null), trains or buses. The +
  /// button adds a ticket of that kind (owner, 12 Dec 2026). Back to all when
  /// the tab is left.
  TravelShowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'travelShowsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$travelShowsHash();

  @$internal
  @override
  TravelShows create() => TravelShows();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TripKind? value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<TripKind?>(value));
  }
}

String _$travelShowsHash() => r'47edaf84ea23ede787078ace86c55f34bfe2476f';

/// Which trips the Travel tab shows: all (null), trains or buses. The +
/// button adds a ticket of that kind (owner, 12 Dec 2026). Back to all when
/// the tab is left.

abstract class _$TravelShows extends $Notifier<TripKind?> {
  TripKind? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TripKind?, TripKind?>;
    final element =
        ref.element as $ClassProviderElement<AnyNotifier<TripKind?, TripKind?>, TripKind?, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Every trip, as it changes.

@ProviderFor(trips)
final tripsProvider = TripsProvider._();

/// Every trip, as it changes.

final class TripsProvider extends $FunctionalProvider<AsyncValue<List<Trip>>, List<Trip>, Stream<List<Trip>>>
    with $FutureModifier<List<Trip>>, $StreamProvider<List<Trip>> {
  /// Every trip, as it changes.
  TripsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tripsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tripsHash();

  @$internal
  @override
  $StreamProviderElement<List<Trip>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<Trip>> create(Ref ref) {
    return trips(ref);
  }
}

String _$tripsHash() => r'ce44c192906eff1e09a1da42cbacdbd840f6c3a0';

/// One trip, as it changes; null once it is deleted.

@ProviderFor(trip)
final tripProvider = TripFamily._();

/// One trip, as it changes; null once it is deleted.

final class TripProvider extends $FunctionalProvider<AsyncValue<Trip?>, Trip?, Stream<Trip?>>
    with $FutureModifier<Trip?>, $StreamProvider<Trip?> {
  /// One trip, as it changes; null once it is deleted.
  TripProvider._({required TripFamily super.from, required String super.argument})
    : super(
        retry: null,
        name: r'tripProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tripHash();

  @override
  String toString() {
    return r'tripProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Trip?> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<Trip?> create(Ref ref) {
    final argument = this.argument as String;
    return trip(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TripProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tripHash() => r'564f51f0a46d12d6e714de767d21cc64b276b564';

/// One trip, as it changes; null once it is deleted.

final class TripFamily extends $Family with $FunctionalFamilyOverride<Stream<Trip?>, String> {
  TripFamily._()
    : super(
        retry: null,
        name: r'tripProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One trip, as it changes; null once it is deleted.

  TripProvider call(String id) => TripProvider._(argument: id, from: this);

  @override
  String toString() => r'tripProvider';
}

/// Whether Android lets Loopd ring at an exact minute, for the ticket's
/// Reminders list. Null where there are no journey notifications (iOS:
/// Coming Soon).

@ProviderFor(exactAlarms)
final exactAlarmsProvider = ExactAlarmsProvider._();

/// Whether Android lets Loopd ring at an exact minute, for the ticket's
/// Reminders list. Null where there are no journey notifications (iOS:
/// Coming Soon).

final class ExactAlarmsProvider extends $FunctionalProvider<AsyncValue<bool?>, bool?, FutureOr<bool?>>
    with $FutureModifier<bool?>, $FutureProvider<bool?> {
  /// Whether Android lets Loopd ring at an exact minute, for the ticket's
  /// Reminders list. Null where there are no journey notifications (iOS:
  /// Coming Soon).
  ExactAlarmsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exactAlarmsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exactAlarmsHash();

  @$internal
  @override
  $FutureProviderElement<bool?> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<bool?> create(Ref ref) {
    return exactAlarms(ref);
  }
}

String _$exactAlarmsHash() => r'fdd9e52603fb0fd847fba9e119df04ce5a265adc';
