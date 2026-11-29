// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sms_scanner.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(smsScanner)
final smsScannerProvider = SmsScannerProvider._();

final class SmsScannerProvider extends $FunctionalProvider<SmsScanner, SmsScanner, SmsScanner>
    with $Provider<SmsScanner> {
  SmsScannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'smsScannerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$smsScannerHash();

  @$internal
  @override
  $ProviderElement<SmsScanner> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  SmsScanner create(Ref ref) {
    return smsScanner(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SmsScanner value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<SmsScanner>(value));
  }
}

String _$smsScannerHash() => r'831eb43c818408199f01fe1e332ab67bcbeeea7b';
