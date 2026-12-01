// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shared_text.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Text shared to Loopd from another app, and shared from Loopd. Android only
/// (iOS: Coming Soon).

@ProviderFor(shareApi)
final shareApiProvider = ShareApiProvider._();

/// Text shared to Loopd from another app, and shared from Loopd. Android only
/// (iOS: Coming Soon).

final class ShareApiProvider extends $FunctionalProvider<ShareApi, ShareApi, ShareApi> with $Provider<ShareApi> {
  /// Text shared to Loopd from another app, and shared from Loopd. Android only
  /// (iOS: Coming Soon).
  ShareApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shareApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shareApiHash();

  @$internal
  @override
  $ProviderElement<ShareApi> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  ShareApi create(Ref ref) {
    return shareApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShareApi value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<ShareApi>(value));
  }
}

String _$shareApiHash() => r'387085fd63aab9262eab15b8c9657871ba3d049a';
