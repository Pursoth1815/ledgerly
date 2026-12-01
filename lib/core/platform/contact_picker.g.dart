// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contact_picker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(contactPicker)
final contactPickerProvider = ContactPickerProvider._();

final class ContactPickerProvider extends $FunctionalProvider<ContactPicker, ContactPicker, ContactPicker>
    with $Provider<ContactPicker> {
  ContactPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contactPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contactPickerHash();

  @$internal
  @override
  $ProviderElement<ContactPicker> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  ContactPicker create(Ref ref) {
    return contactPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContactPicker value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<ContactPicker>(value));
  }
}

String _$contactPickerHash() => r'5a992acc0324cd1aa1271de09d2be0bd3854b512';
