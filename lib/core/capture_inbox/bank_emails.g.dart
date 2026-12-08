// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bank_emails.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this build can read bank emails from the mail app's
/// notifications: Android's personal build only (Phase 6, ADR 0018). The
/// store build and iOS never can. `bootstrap()` overrides it from the build
/// flavour.

@ProviderFor(bankEmailsAvailable)
final bankEmailsAvailableProvider = BankEmailsAvailableProvider._();

/// Whether this build can read bank emails from the mail app's
/// notifications: Android's personal build only (Phase 6, ADR 0018). The
/// store build and iOS never can. `bootstrap()` overrides it from the build
/// flavour.

final class BankEmailsAvailableProvider extends $FunctionalProvider<bool, bool, bool> with $Provider<bool> {
  /// Whether this build can read bank emails from the mail app's
  /// notifications: Android's personal build only (Phase 6, ADR 0018). The
  /// store build and iOS never can. `bootstrap()` overrides it from the build
  /// flavour.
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
