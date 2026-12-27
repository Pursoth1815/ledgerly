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

/// The one "Repeat?" to ask on [day]; null for none, and while there is a
/// question about a payment, which comes first. Kept by day, so a new day
/// brings its own three.

@ProviderFor(repeatQuestion)
final repeatQuestionProvider = RepeatQuestionFamily._();

/// The one "Repeat?" to ask on [day]; null for none, and while there is a
/// question about a payment, which comes first. Kept by day, so a new day
/// brings its own three.

final class RepeatQuestionProvider
    extends $FunctionalProvider<AsyncValue<RepeatQuestion?>, RepeatQuestion?, Stream<RepeatQuestion?>>
    with $FutureModifier<RepeatQuestion?>, $StreamProvider<RepeatQuestion?> {
  /// The one "Repeat?" to ask on [day]; null for none, and while there is a
  /// question about a payment, which comes first. Kept by day, so a new day
  /// brings its own three.
  RepeatQuestionProvider._({required RepeatQuestionFamily super.from, required DateTime super.argument})
    : super(
        retry: null,
        name: r'repeatQuestionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$repeatQuestionHash();

  @override
  String toString() {
    return r'repeatQuestionProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<RepeatQuestion?> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<RepeatQuestion?> create(Ref ref) {
    final argument = this.argument as DateTime;
    return repeatQuestion(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RepeatQuestionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$repeatQuestionHash() => r'7ef3b7b4fd254e3da855d994c9f734eaacdbe691';

/// The one "Repeat?" to ask on [day]; null for none, and while there is a
/// question about a payment, which comes first. Kept by day, so a new day
/// brings its own three.

final class RepeatQuestionFamily extends $Family with $FunctionalFamilyOverride<Stream<RepeatQuestion?>, DateTime> {
  RepeatQuestionFamily._()
    : super(
        retry: null,
        name: r'repeatQuestionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The one "Repeat?" to ask on [day]; null for none, and while there is a
  /// question about a payment, which comes first. Kept by day, so a new day
  /// brings its own three.

  RepeatQuestionProvider call(DateTime day) => RepeatQuestionProvider._(argument: day, from: this);

  @override
  String toString() => r'repeatQuestionProvider';
}
