// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_reminders.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(documentReminders)
final documentRemindersProvider = DocumentRemindersProvider._();

final class DocumentRemindersProvider
    extends $FunctionalProvider<DocumentReminders, DocumentReminders, DocumentReminders>
    with $Provider<DocumentReminders> {
  DocumentRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'documentRemindersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$documentRemindersHash();

  @$internal
  @override
  $ProviderElement<DocumentReminders> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  DocumentReminders create(Ref ref) {
    return documentReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DocumentReminders value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<DocumentReminders>(value));
  }
}

String _$documentRemindersHash() => r'4963934fb164e9fde029eeafa5eabf13f3017a65';
