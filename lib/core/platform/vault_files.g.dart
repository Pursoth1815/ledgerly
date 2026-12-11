// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_files.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Vault's file store; replaced in tests.

@ProviderFor(vaultFiles)
final vaultFilesProvider = VaultFilesProvider._();

/// The Vault's file store; replaced in tests.

final class VaultFilesProvider extends $FunctionalProvider<VaultFiles, VaultFiles, VaultFiles>
    with $Provider<VaultFiles> {
  /// The Vault's file store; replaced in tests.
  VaultFilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultFilesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultFilesHash();

  @$internal
  @override
  $ProviderElement<VaultFiles> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  VaultFiles create(Ref ref) {
    return vaultFiles(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VaultFiles value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<VaultFiles>(value));
  }
}

String _$vaultFilesHash() => r'238478c435616933e99cfab16c120cfa5dc6004c';
