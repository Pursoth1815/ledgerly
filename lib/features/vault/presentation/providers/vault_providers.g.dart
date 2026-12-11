// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Today's date and time for the Vault's pages; fixed in tests.

@ProviderFor(vaultClock)
final vaultClockProvider = VaultClockProvider._();

/// Today's date and time for the Vault's pages; fixed in tests.

final class VaultClockProvider
    extends $FunctionalProvider<DateTime Function(), DateTime Function(), DateTime Function()>
    with $Provider<DateTime Function()> {
  /// Today's date and time for the Vault's pages; fixed in tests.
  VaultClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return vaultClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<DateTime Function()>(value));
  }
}

String _$vaultClockHash() => r'445aeb9c2a9b8689219dbcfd5e73828d24ac2af9';

/// Every Vault category, with its document count, in Vault order.

@ProviderFor(vaultCategories)
final vaultCategoriesProvider = VaultCategoriesProvider._();

/// Every Vault category, with its document count, in Vault order.

final class VaultCategoriesProvider
    extends $FunctionalProvider<AsyncValue<List<VaultCategory>>, List<VaultCategory>, Stream<List<VaultCategory>>>
    with $FutureModifier<List<VaultCategory>>, $StreamProvider<List<VaultCategory>> {
  /// Every Vault category, with its document count, in Vault order.
  VaultCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultCategoriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultCategoriesHash();

  @$internal
  @override
  $StreamProviderElement<List<VaultCategory>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<VaultCategory>> create(Ref ref) {
    return vaultCategories(ref);
  }
}

String _$vaultCategoriesHash() => r'62ee1d3e7ec2daaad3a1f0287cd8cbf072f573df';

/// Every document, newest first.

@ProviderFor(vaultDocuments)
final vaultDocumentsProvider = VaultDocumentsProvider._();

/// Every document, newest first.

final class VaultDocumentsProvider
    extends $FunctionalProvider<AsyncValue<List<VaultDocument>>, List<VaultDocument>, Stream<List<VaultDocument>>>
    with $FutureModifier<List<VaultDocument>>, $StreamProvider<List<VaultDocument>> {
  /// Every document, newest first.
  VaultDocumentsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultDocumentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultDocumentsHash();

  @$internal
  @override
  $StreamProviderElement<List<VaultDocument>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<VaultDocument>> create(Ref ref) {
    return vaultDocuments(ref);
  }
}

String _$vaultDocumentsHash() => r'79813cdd41590d8fecb575ec9a6540df155d5d0a';

/// One document; null once it is deleted.

@ProviderFor(vaultDocument)
final vaultDocumentProvider = VaultDocumentFamily._();

/// One document; null once it is deleted.

final class VaultDocumentProvider
    extends $FunctionalProvider<AsyncValue<VaultDocument?>, VaultDocument?, FutureOr<VaultDocument?>>
    with $FutureModifier<VaultDocument?>, $FutureProvider<VaultDocument?> {
  /// One document; null once it is deleted.
  VaultDocumentProvider._({required VaultDocumentFamily super.from, required String super.argument})
    : super(
        retry: null,
        name: r'vaultDocumentProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultDocumentHash();

  @override
  String toString() {
    return r'vaultDocumentProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VaultDocument?> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<VaultDocument?> create(Ref ref) {
    final argument = this.argument as String;
    return vaultDocument(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VaultDocumentProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vaultDocumentHash() => r'342c7dc7e1587b21a1809b64b6f4ef8b3aac4b2e';

/// One document; null once it is deleted.

final class VaultDocumentFamily extends $Family with $FunctionalFamilyOverride<FutureOr<VaultDocument?>, String> {
  VaultDocumentFamily._()
    : super(
        retry: null,
        name: r'vaultDocumentProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One document; null once it is deleted.

  VaultDocumentProvider call(String id) => VaultDocumentProvider._(argument: id, from: this);

  @override
  String toString() => r'vaultDocumentProvider';
}

@ProviderFor(vaultSummary)
final vaultSummaryProvider = VaultSummaryProvider._();

final class VaultSummaryProvider
    extends $FunctionalProvider<AsyncValue<VaultSummary>, VaultSummary, FutureOr<VaultSummary>>
    with $FutureModifier<VaultSummary>, $FutureProvider<VaultSummary> {
  VaultSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultSummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultSummaryHash();

  @$internal
  @override
  $FutureProviderElement<VaultSummary> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<VaultSummary> create(Ref ref) {
    return vaultSummary(ref);
  }
}

String _$vaultSummaryHash() => r'd2843ad4d99113f8cd97c3950dea6bfc6dd2f3a4';

/// Whether opening the Vault asks for the fingerprint, face or PIN: when
/// Vault lock is on, and always while App lock is off, so the Vault is never
/// left without a lock (owner, 11 Dec 2026).

@ProviderFor(vaultNeedsCheck)
final vaultNeedsCheckProvider = VaultNeedsCheckProvider._();

/// Whether opening the Vault asks for the fingerprint, face or PIN: when
/// Vault lock is on, and always while App lock is off, so the Vault is never
/// left without a lock (owner, 11 Dec 2026).

final class VaultNeedsCheckProvider extends $FunctionalProvider<bool, bool, bool> with $Provider<bool> {
  /// Whether opening the Vault asks for the fingerprint, face or PIN: when
  /// Vault lock is on, and always while App lock is off, so the Vault is never
  /// left without a lock (owner, 11 Dec 2026).
  VaultNeedsCheckProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultNeedsCheckProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultNeedsCheckHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return vaultNeedsCheck(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<bool>(value));
  }
}

String _$vaultNeedsCheckHash() => r'2f0c8c56d04118f59b95e83d84da96fe2c44e349';

/// Whether the Vault is open for now (round 33, V1). It asks once each time
/// the Vault is opened, stays open while you move between the Vault, a
/// category and a document, and locks again when you leave the Vault or
/// Loopd leaves the screen. While Loopd is inside the Vault, screenshots are
/// blocked and it is hidden in recent apps (proposal section 8).

@ProviderFor(VaultUnlock)
final vaultUnlockProvider = VaultUnlockProvider._();

/// Whether the Vault is open for now (round 33, V1). It asks once each time
/// the Vault is opened, stays open while you move between the Vault, a
/// category and a document, and locks again when you leave the Vault or
/// Loopd leaves the screen. While Loopd is inside the Vault, screenshots are
/// blocked and it is hidden in recent apps (proposal section 8).
final class VaultUnlockProvider extends $NotifierProvider<VaultUnlock, bool> {
  /// Whether the Vault is open for now (round 33, V1). It asks once each time
  /// the Vault is opened, stays open while you move between the Vault, a
  /// category and a document, and locks again when you leave the Vault or
  /// Loopd leaves the screen. While Loopd is inside the Vault, screenshots are
  /// blocked and it is hidden in recent apps (proposal section 8).
  VaultUnlockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultUnlockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultUnlockHash();

  @$internal
  @override
  VaultUnlock create() => VaultUnlock();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<bool>(value));
  }
}

String _$vaultUnlockHash() => r'8da98fa0acad56c4fb5a8de8d4c9a455d28914cd';

/// Whether the Vault is open for now (round 33, V1). It asks once each time
/// the Vault is opened, stays open while you move between the Vault, a
/// category and a document, and locks again when you leave the Vault or
/// Loopd leaves the screen. While Loopd is inside the Vault, screenshots are
/// blocked and it is hidden in recent apps (proposal section 8).

abstract class _$VaultUnlock extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Whether the Vault's content can show now.

@ProviderFor(vaultOpen)
final vaultOpenProvider = VaultOpenProvider._();

/// Whether the Vault's content can show now.

final class VaultOpenProvider extends $FunctionalProvider<bool, bool, bool> with $Provider<bool> {
  /// Whether the Vault's content can show now.
  VaultOpenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vaultOpenProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vaultOpenHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return vaultOpen(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<bool>(value));
  }
}

String _$vaultOpenHash() => r'6a12c3ee4a205060b8a467c6d5c403d2c4b4bb6c';
