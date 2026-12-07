// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket_inbox.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Ticket SMS, shared by the SMS scan, the Review Inbox and the trip sheet.

@ProviderFor(ticketInbox)
final ticketInboxProvider = TicketInboxProvider._();

/// Ticket SMS, shared by the SMS scan, the Review Inbox and the trip sheet.

final class TicketInboxProvider extends $FunctionalProvider<TicketInbox, TicketInbox, TicketInbox>
    with $Provider<TicketInbox> {
  /// Ticket SMS, shared by the SMS scan, the Review Inbox and the trip sheet.
  TicketInboxProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ticketInboxProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ticketInboxHash();

  @$internal
  @override
  $ProviderElement<TicketInbox> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  TicketInbox create(Ref ref) {
    return ticketInbox(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TicketInbox value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<TicketInbox>(value));
  }
}

String _$ticketInboxHash() => r'5fe537e3c2fb0b2d33f374fb62bc5882bce38285';
