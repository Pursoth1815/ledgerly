// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tickets_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which tickets the Tickets tab shows: all (null), trains, buses or shows.
/// The + button adds a ticket of that kind of trip (owner, 12 Dec 2026); a
/// show comes only from its email. Back to all when
/// the tab is left.

@ProviderFor(TicketsShows)
final ticketsShowsProvider = TicketsShowsProvider._();

/// Which tickets the Tickets tab shows: all (null), trains, buses or shows.
/// The + button adds a ticket of that kind of trip (owner, 12 Dec 2026); a
/// show comes only from its email. Back to all when
/// the tab is left.
final class TicketsShowsProvider extends $NotifierProvider<TicketsShows, TicketsFilter?> {
  /// Which tickets the Tickets tab shows: all (null), trains, buses or shows.
  /// The + button adds a ticket of that kind of trip (owner, 12 Dec 2026); a
  /// show comes only from its email. Back to all when
  /// the tab is left.
  TicketsShowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ticketsShowsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ticketsShowsHash();

  @$internal
  @override
  TicketsShows create() => TicketsShows();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TicketsFilter? value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<TicketsFilter?>(value));
  }
}

String _$ticketsShowsHash() => r'647bc4526d8aa2298ff2de3d85296095d9b3c4f1';

/// Which tickets the Tickets tab shows: all (null), trains, buses or shows.
/// The + button adds a ticket of that kind of trip (owner, 12 Dec 2026); a
/// show comes only from its email. Back to all when
/// the tab is left.

abstract class _$TicketsShows extends $Notifier<TicketsFilter?> {
  TicketsFilter? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TicketsFilter?, TicketsFilter?>;
    final element =
        ref.element
            as $ClassProviderElement<AnyNotifier<TicketsFilter?, TicketsFilter?>, TicketsFilter?, Object?, Object?>;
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
