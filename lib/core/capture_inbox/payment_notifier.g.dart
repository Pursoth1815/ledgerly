// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(paymentNotices)
final paymentNoticesProvider = PaymentNoticesProvider._();

final class PaymentNoticesProvider extends $FunctionalProvider<PaymentNotifier, PaymentNotifier, PaymentNotifier>
    with $Provider<PaymentNotifier> {
  PaymentNoticesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentNoticesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentNoticesHash();

  @$internal
  @override
  $ProviderElement<PaymentNotifier> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  PaymentNotifier create(Ref ref) {
    return paymentNotices(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PaymentNotifier value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<PaymentNotifier>(value));
  }
}

String _$paymentNoticesHash() => r'65556649af2337d70772de00b009fe955ea7032d';
