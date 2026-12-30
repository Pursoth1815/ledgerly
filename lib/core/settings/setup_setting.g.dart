// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'setup_setting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Read in `bootstrap()`, so Set up Loopd opens before anything else asks.
/// Overridden there.

@ProviderFor(initialSetup)
final initialSetupProvider = InitialSetupProvider._();

/// Read in `bootstrap()`, so Set up Loopd opens before anything else asks.
/// Overridden there.

final class InitialSetupProvider extends $FunctionalProvider<SetupReason?, SetupReason?, SetupReason?>
    with $Provider<SetupReason?> {
  /// Read in `bootstrap()`, so Set up Loopd opens before anything else asks.
  /// Overridden there.
  InitialSetupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialSetupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialSetupHash();

  @$internal
  @override
  $ProviderElement<SetupReason?> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  SetupReason? create(Ref ref) {
    return initialSetup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SetupReason? value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<SetupReason?>(value));
  }
}

String _$initialSetupHash() => r'b07299112a6474229a55c1a8e81d351729fa01f8';

@ProviderFor(PendingSetup)
final pendingSetupProvider = PendingSetupProvider._();

final class PendingSetupProvider extends $NotifierProvider<PendingSetup, SetupReason?> {
  PendingSetupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingSetupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingSetupHash();

  @$internal
  @override
  PendingSetup create() => PendingSetup();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SetupReason? value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<SetupReason?>(value));
  }
}

String _$pendingSetupHash() => r'c9482e0f53423a4c893c28a7bdc21c019e434e01';

abstract class _$PendingSetup extends $Notifier<SetupReason?> {
  SetupReason? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SetupReason?, SetupReason?>;
    final element =
        ref.element as $ClassProviderElement<AnyNotifier<SetupReason?, SetupReason?>, SetupReason?, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
