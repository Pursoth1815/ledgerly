// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket_files.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The ticket file store; replaced in tests.

@ProviderFor(ticketFiles)
final ticketFilesProvider = TicketFilesProvider._();

/// The ticket file store; replaced in tests.

final class TicketFilesProvider extends $FunctionalProvider<TicketFiles, TicketFiles, TicketFiles>
    with $Provider<TicketFiles> {
  /// The ticket file store; replaced in tests.
  TicketFilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ticketFilesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ticketFilesHash();

  @$internal
  @override
  $ProviderElement<TicketFiles> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  TicketFiles create(Ref ref) {
    return ticketFiles(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TicketFiles value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<TicketFiles>(value));
  }
}

String _$ticketFilesHash() => r'baccca03df051dcbf2234a4c4585e32a5bc77a90';
