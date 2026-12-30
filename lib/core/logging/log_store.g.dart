// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opened in `bootstrap()` and injected by overriding this provider.

@ProviderFor(logStore)
final logStoreProvider = LogStoreProvider._();

/// Opened in `bootstrap()` and injected by overriding this provider.

final class LogStoreProvider extends $FunctionalProvider<LogStore, LogStore, LogStore> with $Provider<LogStore> {
  /// Opened in `bootstrap()` and injected by overriding this provider.
  LogStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logStoreHash();

  @$internal
  @override
  $ProviderElement<LogStore> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  LogStore create(Ref ref) {
    return logStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LogStore value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<LogStore>(value));
  }
}

String _$logStoreHash() => r'9cd36b6c1f3e1e3ffd611215d9fe1b9917aa0271';
