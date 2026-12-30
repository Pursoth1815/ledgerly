// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_name_setting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The name read in `bootstrap()` before the first frame, so the question is
/// never flashed at someone who has answered it. Overridden there.

@ProviderFor(initialProfileName)
final initialProfileNameProvider = InitialProfileNameProvider._();

/// The name read in `bootstrap()` before the first frame, so the question is
/// never flashed at someone who has answered it. Overridden there.

final class InitialProfileNameProvider extends $FunctionalProvider<String?, String?, String?> with $Provider<String?> {
  /// The name read in `bootstrap()` before the first frame, so the question is
  /// never flashed at someone who has answered it. Overridden there.
  InitialProfileNameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialProfileNameProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialProfileNameHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return initialProfileName(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<String?>(value));
  }
}

String _$initialProfileNameHash() => r'a2eb43989a29191bc26bbfe1193b51206b0e6727';

/// The owner's name; null until they have given it.

@ProviderFor(ProfileName)
final profileNameProvider = ProfileNameProvider._();

/// The owner's name; null until they have given it.
final class ProfileNameProvider extends $NotifierProvider<ProfileName, String?> {
  /// The owner's name; null until they have given it.
  ProfileNameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileNameProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileNameHash();

  @$internal
  @override
  ProfileName create() => ProfileName();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<String?>(value));
  }
}

String _$profileNameHash() => r'a722c886fd67084aeee2cb025116b7d8d96e229a';

/// The owner's name; null until they have given it.

abstract class _$ProfileName extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element = ref.element as $ClassProviderElement<AnyNotifier<String?, String?>, String?, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
