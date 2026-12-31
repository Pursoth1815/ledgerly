// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upi_ids.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(upiIdBook)
final upiIdBookProvider = UpiIdBookProvider._();

final class UpiIdBookProvider extends $FunctionalProvider<UpiIdBook, UpiIdBook, UpiIdBook> with $Provider<UpiIdBook> {
  UpiIdBookProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upiIdBookProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upiIdBookHash();

  @$internal
  @override
  $ProviderElement<UpiIdBook> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  UpiIdBook create(Ref ref) {
    return upiIdBook(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpiIdBook value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<UpiIdBook>(value));
  }
}

String _$upiIdBookHash() => r'4220075133244b92e7e24c455bda0bfd40069bc2';

/// The owner's UPI IDs by bank account, as they change.

@ProviderFor(ownUpiIds)
final ownUpiIdsProvider = OwnUpiIdsProvider._();

/// The owner's UPI IDs by bank account, as they change.

final class OwnUpiIdsProvider
    extends $FunctionalProvider<AsyncValue<Map<String, UpiIds>>, Map<String, UpiIds>, Stream<Map<String, UpiIds>>>
    with $FutureModifier<Map<String, UpiIds>>, $StreamProvider<Map<String, UpiIds>> {
  /// The owner's UPI IDs by bank account, as they change.
  OwnUpiIdsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ownUpiIdsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ownUpiIdsHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, UpiIds>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Map<String, UpiIds>> create(Ref ref) {
    return ownUpiIds(ref);
  }
}

String _$ownUpiIdsHash() => r'9fa26c560bac065e4a76e7eae6227acc412985b2';
