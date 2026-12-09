// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_bills.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cardBills)
final cardBillsProvider = CardBillsProvider._();

final class CardBillsProvider extends $FunctionalProvider<CardBills, CardBills, CardBills> with $Provider<CardBills> {
  CardBillsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cardBillsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cardBillsHash();

  @$internal
  @override
  $ProviderElement<CardBills> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  CardBills create(Ref ref) {
    return cardBills(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CardBills value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<CardBills>(value));
  }
}

String _$cardBillsHash() => r'7b6c0b8cba9bfac39e30e6fabd18384003093949';

@ProviderFor(billReminders)
final billRemindersProvider = BillRemindersProvider._();

final class BillRemindersProvider extends $FunctionalProvider<BillReminders, BillReminders, BillReminders>
    with $Provider<BillReminders> {
  BillRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'billRemindersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$billRemindersHash();

  @$internal
  @override
  $ProviderElement<BillReminders> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  BillReminders create(Ref ref) {
    return billReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BillReminders value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<BillReminders>(value));
  }
}

String _$billRemindersHash() => r'029b1db84c268efa543b564cc0de7e781b6e99dd';
