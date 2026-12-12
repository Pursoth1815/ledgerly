// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage_platform.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(usagePlatform)
final usagePlatformProvider = UsagePlatformProvider._();

final class UsagePlatformProvider extends $FunctionalProvider<UsagePlatform, UsagePlatform, UsagePlatform>
    with $Provider<UsagePlatform> {
  UsagePlatformProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usagePlatformProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usagePlatformHash();

  @$internal
  @override
  $ProviderElement<UsagePlatform> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  UsagePlatform create(Ref ref) {
    return usagePlatform(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UsagePlatform value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<UsagePlatform>(value));
  }
}

String _$usagePlatformHash() => r'8ae53f3b45e62ac9c2e327f71fc1c485029e765a';
