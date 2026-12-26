// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'paid_expenses.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(paidExpenses)
final paidExpensesProvider = PaidExpensesProvider._();

final class PaidExpensesProvider extends $FunctionalProvider<PaidExpenses, PaidExpenses, PaidExpenses>
    with $Provider<PaidExpenses> {
  PaidExpensesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paidExpensesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paidExpensesHash();

  @$internal
  @override
  $ProviderElement<PaidExpenses> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  PaidExpenses create(Ref ref) {
    return paidExpenses(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PaidExpenses value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<PaidExpenses>(value));
  }
}

String _$paidExpensesHash() => r'332b2dda880f6442bb589a7bd57105fae8b31867';

/// The one question the Agenda asks now; null for none.

@ProviderFor(paymentQuestion)
final paymentQuestionProvider = PaymentQuestionProvider._();

/// The one question the Agenda asks now; null for none.

final class PaymentQuestionProvider
    extends $FunctionalProvider<AsyncValue<PaymentQuestion?>, PaymentQuestion?, Stream<PaymentQuestion?>>
    with $FutureModifier<PaymentQuestion?>, $StreamProvider<PaymentQuestion?> {
  /// The one question the Agenda asks now; null for none.
  PaymentQuestionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentQuestionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentQuestionHash();

  @$internal
  @override
  $StreamProviderElement<PaymentQuestion?> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<PaymentQuestion?> create(Ref ref) {
    return paymentQuestion(ref);
  }
}

String _$paymentQuestionHash() => r'0858aaddc598e678f5fcf3a34b4bd87daf9208ac';
