// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bank_emails.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this build reads bank alert emails (Phase 6): Android's personal
/// build only. The store build and iOS never do. `bootstrap()` overrides it
/// from the build flavour. Reading Gmail's notifications was tried and
/// removed (owner, 8 Dec 2026): HiOS stops Gmail, so they often never come.

@ProviderFor(bankEmailsAvailable)
final bankEmailsAvailableProvider = BankEmailsAvailableProvider._();

/// Whether this build reads bank alert emails (Phase 6): Android's personal
/// build only. The store build and iOS never do. `bootstrap()` overrides it
/// from the build flavour. Reading Gmail's notifications was tried and
/// removed (owner, 8 Dec 2026): HiOS stops Gmail, so they often never come.

final class BankEmailsAvailableProvider extends $FunctionalProvider<bool, bool, bool> with $Provider<bool> {
  /// Whether this build reads bank alert emails (Phase 6): Android's personal
  /// build only. The store build and iOS never do. `bootstrap()` overrides it
  /// from the build flavour. Reading Gmail's notifications was tried and
  /// removed (owner, 8 Dec 2026): HiOS stops Gmail, so they often never come.
  BankEmailsAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bankEmailsAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bankEmailsAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return bankEmailsAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<bool>(value));
  }
}

String _$bankEmailsAvailableHash() => r'09d5a2a6d4e6f8993f0def541b22f6f4c26470b6';
