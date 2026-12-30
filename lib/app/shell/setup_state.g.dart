// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'setup_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which of them this phone has ready, for those this build has: the store
/// build reads no SMS and no Gmail. Empty on iOS (Coming Soon).
///
/// Read again when Loopd comes back to the screen, and whenever a sheet opens
/// or closes: each of these is changed in a sheet or in Android's settings.

@ProviderFor(setupState)
final setupStateProvider = SetupStateProvider._();

/// Which of them this phone has ready, for those this build has: the store
/// build reads no SMS and no Gmail. Empty on iOS (Coming Soon).
///
/// Read again when Loopd comes back to the screen, and whenever a sheet opens
/// or closes: each of these is changed in a sheet or in Android's settings.

final class SetupStateProvider
    extends $FunctionalProvider<AsyncValue<Map<SetupItem, bool>>, Map<SetupItem, bool>, FutureOr<Map<SetupItem, bool>>>
    with $FutureModifier<Map<SetupItem, bool>>, $FutureProvider<Map<SetupItem, bool>> {
  /// Which of them this phone has ready, for those this build has: the store
  /// build reads no SMS and no Gmail. Empty on iOS (Coming Soon).
  ///
  /// Read again when Loopd comes back to the screen, and whenever a sheet opens
  /// or closes: each of these is changed in a sheet or in Android's settings.
  SetupStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'setupStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$setupStateHash();

  @$internal
  @override
  $FutureProviderElement<Map<SetupItem, bool>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Map<SetupItem, bool>> create(Ref ref) {
    return setupState(ref);
  }
}

String _$setupStateHash() => r'ed0a6d18f3c766bf96d186f300055a1a76ede128';
