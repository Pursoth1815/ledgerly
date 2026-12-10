// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accounts_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The bank accounts ([AccountKind.bank]) or cards ([AccountKind.creditCard])
/// that are not removed, oldest first.

@ProviderFor(accountsOfKind)
final accountsOfKindProvider = AccountsOfKindFamily._();

/// The bank accounts ([AccountKind.bank]) or cards ([AccountKind.creditCard])
/// that are not removed, oldest first.

final class AccountsOfKindProvider
    extends $FunctionalProvider<AsyncValue<List<LedgerAccount>>, List<LedgerAccount>, Stream<List<LedgerAccount>>>
    with $FutureModifier<List<LedgerAccount>>, $StreamProvider<List<LedgerAccount>> {
  /// The bank accounts ([AccountKind.bank]) or cards ([AccountKind.creditCard])
  /// that are not removed, oldest first.
  AccountsOfKindProvider._({required AccountsOfKindFamily super.from, required AccountKind super.argument})
    : super(
        retry: null,
        name: r'accountsOfKindProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountsOfKindHash();

  @override
  String toString() {
    return r'accountsOfKindProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LedgerAccount>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<LedgerAccount>> create(Ref ref) {
    final argument = this.argument as AccountKind;
    return accountsOfKind(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AccountsOfKindProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountsOfKindHash() => r'8639773cdf8033b6d7d6fe5391a2a56d0956fa4c';

/// The bank accounts ([AccountKind.bank]) or cards ([AccountKind.creditCard])
/// that are not removed, oldest first.

final class AccountsOfKindFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LedgerAccount>>, AccountKind> {
  AccountsOfKindFamily._()
    : super(
        retry: null,
        name: r'accountsOfKindProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The bank accounts ([AccountKind.bank]) or cards ([AccountKind.creditCard])
  /// that are not removed, oldest first.

  AccountsOfKindProvider call(AccountKind kind) => AccountsOfKindProvider._(argument: kind, from: this);

  @override
  String toString() => r'accountsOfKindProvider';
}

/// The spending from [from] up to [to], for the wallet's totals: this
/// calendar month, and each card's bill running now.

@ProviderFor(walletSpending)
final walletSpendingProvider = WalletSpendingFamily._();

/// The spending from [from] up to [to], for the wallet's totals: this
/// calendar month, and each card's bill running now.

final class WalletSpendingProvider
    extends $FunctionalProvider<AsyncValue<SpendingReport>, SpendingReport, Stream<SpendingReport>>
    with $FutureModifier<SpendingReport>, $StreamProvider<SpendingReport> {
  /// The spending from [from] up to [to], for the wallet's totals: this
  /// calendar month, and each card's bill running now.
  WalletSpendingProvider._({required WalletSpendingFamily super.from, required (DateTime, DateTime) super.argument})
    : super(
        retry: null,
        name: r'walletSpendingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$walletSpendingHash();

  @override
  String toString() {
    return r'walletSpendingProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<SpendingReport> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<SpendingReport> create(Ref ref) {
    final argument = this.argument as (DateTime, DateTime);
    return walletSpending(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is WalletSpendingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$walletSpendingHash() => r'554c0da34d467af9157220a421e5fe9114e8f3e7';

/// The spending from [from] up to [to], for the wallet's totals: this
/// calendar month, and each card's bill running now.

final class WalletSpendingFamily extends $Family
    with $FunctionalFamilyOverride<Stream<SpendingReport>, (DateTime, DateTime)> {
  WalletSpendingFamily._()
    : super(
        retry: null,
        name: r'walletSpendingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The spending from [from] up to [to], for the wallet's totals: this
  /// calendar month, and each card's bill running now.

  WalletSpendingProvider call(DateTime from, DateTime to) => WalletSpendingProvider._(argument: (from, to), from: this);

  @override
  String toString() => r'walletSpendingProvider';
}
