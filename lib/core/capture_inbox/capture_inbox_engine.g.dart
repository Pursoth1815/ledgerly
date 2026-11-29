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

/// The items waiting in the Review Inbox, as they change.

@ProviderFor(pendingInboxItems)
final pendingInboxItemsProvider = PendingInboxItemsProvider._();

/// The items waiting in the Review Inbox, as they change.

final class PendingInboxItemsProvider
    extends $FunctionalProvider<AsyncValue<List<InboxItem>>, List<InboxItem>, Stream<List<InboxItem>>>
    with $FutureModifier<List<InboxItem>>, $StreamProvider<List<InboxItem>> {
  /// The items waiting in the Review Inbox, as they change.
  PendingInboxItemsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingInboxItemsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingInboxItemsHash();

  @$internal
  @override
  $StreamProviderElement<List<InboxItem>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<InboxItem>> create(Ref ref) {
    return pendingInboxItems(ref);
  }
}

String _$pendingInboxItemsHash() => r'4458ea027a6ba652f84c746cd58e18896bf530bc';
