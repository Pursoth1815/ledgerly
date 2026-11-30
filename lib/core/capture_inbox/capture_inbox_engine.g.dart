// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_inbox_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The capture inbox, shared by the Review Inbox, Today and the SMS scan.

@ProviderFor(captureInboxEngine)
final captureInboxEngineProvider = CaptureInboxEngineProvider._();

/// The capture inbox, shared by the Review Inbox, Today and the SMS scan.

final class CaptureInboxEngineProvider
    extends $FunctionalProvider<CaptureInboxEngine, CaptureInboxEngine, CaptureInboxEngine>
    with $Provider<CaptureInboxEngine> {
  /// The capture inbox, shared by the Review Inbox, Today and the SMS scan.
  CaptureInboxEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captureInboxEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureInboxEngineHash();

  @$internal
  @override
  $ProviderElement<CaptureInboxEngine> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  CaptureInboxEngine create(Ref ref) {
    return captureInboxEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CaptureInboxEngine value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<CaptureInboxEngine>(value));
  }
}

String _$captureInboxEngineHash() => r'00becd3842183c3cb6566439ecf11d685bafb94f';

/// What waits in the Review Inbox, as it changes.

@ProviderFor(inboxView)
final inboxViewProvider = InboxViewProvider._();

/// What waits in the Review Inbox, as it changes.

final class InboxViewProvider extends $FunctionalProvider<AsyncValue<InboxView>, InboxView, Stream<InboxView>>
    with $FutureModifier<InboxView>, $StreamProvider<InboxView> {
  /// What waits in the Review Inbox, as it changes.
  InboxViewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inboxViewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inboxViewHash();

  @$internal
  @override
  $StreamProviderElement<InboxView> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<InboxView> create(Ref ref) {
    return inboxView(ref);
  }
}

String _$inboxViewHash() => r'c851d2feade4899973bf43027909762ed3c392b8';
