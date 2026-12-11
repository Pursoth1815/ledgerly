// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(vaultEngine)
final vaultEngineProvider = VaultEngineProvider._();

final class VaultEngineProvider extends $FunctionalProvider<VaultEngine, VaultEngine, VaultEngine>
    with $Provider<VaultEngine> {
  VaultEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultEngineHash();

  @$internal
  @override
  $ProviderElement<VaultEngine> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  VaultEngine create(Ref ref) {
    return vaultEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VaultEngine value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<VaultEngine>(value));
  }
}

String _$vaultEngineHash() => r'1a8365477d5906c0c70fe8366188c1b044424034';
