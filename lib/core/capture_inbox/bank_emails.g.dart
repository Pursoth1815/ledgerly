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

@ProviderFor(bankEmailReader)
final bankEmailReaderProvider = BankEmailReaderProvider._();

final class BankEmailReaderProvider extends $FunctionalProvider<BankEmailReader, BankEmailReader, BankEmailReader>
    with $Provider<BankEmailReader> {
  BankEmailReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bankEmailReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bankEmailReaderHash();

  @$internal
  @override
  $ProviderElement<BankEmailReader> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  BankEmailReader create(Ref ref) {
    return bankEmailReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BankEmailReader value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<BankEmailReader>(value));
  }
}

String _$bankEmailReaderHash() => r'983e38dc308f69dca8bf2f39a69d01f2e5386f37';

/// How the last read went, for More's Bank emails row and E5. Null before
/// the first read.

@ProviderFor(BankEmailStatus)
final bankEmailStatusProvider = BankEmailStatusProvider._();

/// How the last read went, for More's Bank emails row and E5. Null before
/// the first read.
final class BankEmailStatusProvider extends $NotifierProvider<BankEmailStatus, MailReadStatus?> {
  /// How the last read went, for More's Bank emails row and E5. Null before
  /// the first read.
  BankEmailStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bankEmailStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bankEmailStatusHash();

  @$internal
  @override
  BankEmailStatus create() => BankEmailStatus();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MailReadStatus? value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<MailReadStatus?>(value));
  }
}

String _$bankEmailStatusHash() => r'dcba3593ec3294a88ce86209339f30a15b05d38b';

/// How the last read went, for More's Bank emails row and E5. Null before
/// the first read.

abstract class _$BankEmailStatus extends $Notifier<MailReadStatus?> {
  MailReadStatus? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MailReadStatus?, MailReadStatus?>;
    final element =
        ref.element
            as $ClassProviderElement<AnyNotifier<MailReadStatus?, MailReadStatus?>, MailReadStatus?, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Whether bank emails are on, for the switch in More. The first time, the
/// setup sheet turns them on (E1 to E3).

@ProviderFor(BankEmailsOn)
final bankEmailsOnProvider = BankEmailsOnProvider._();

/// Whether bank emails are on, for the switch in More. The first time, the
/// setup sheet turns them on (E1 to E3).
final class BankEmailsOnProvider extends $AsyncNotifierProvider<BankEmailsOn, bool> {
  /// Whether bank emails are on, for the switch in More. The first time, the
  /// setup sheet turns them on (E1 to E3).
  BankEmailsOnProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bankEmailsOnProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bankEmailsOnHash();

  @$internal
  @override
  BankEmailsOn create() => BankEmailsOn();
}

String _$bankEmailsOnHash() => r'baca5139c70f847403c0b7a92cdd8c8ae31f169c';

/// Whether bank emails are on, for the switch in More. The first time, the
/// setup sheet turns them on (E1 to E3).

abstract class _$BankEmailsOn extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element as $ClassProviderElement<AnyNotifier<AsyncValue<bool>, bool>, AsyncValue<bool>, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
