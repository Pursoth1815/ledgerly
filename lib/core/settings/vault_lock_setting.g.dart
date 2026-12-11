// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_lock_setting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the Vault lock setting is on, as it changes. App lock decides
/// whether it may be off (it may only while App lock is on; owner, 11 Dec
/// 2026).

@ProviderFor(vaultLockSetting)
final vaultLockSettingProvider = VaultLockSettingProvider._();

/// Whether the Vault lock setting is on, as it changes. App lock decides
/// whether it may be off (it may only while App lock is on; owner, 11 Dec
/// 2026).

final class VaultLockSettingProvider extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether the Vault lock setting is on, as it changes. App lock decides
  /// whether it may be off (it may only while App lock is on; owner, 11 Dec
  /// 2026).
  VaultLockSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultLockSettingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultLockSettingHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return vaultLockSetting(ref);
  }
}

String _$vaultLockSettingHash() => r'1ac86aca8e2b2272ab54c00de2c0c573c5b56e6c';
