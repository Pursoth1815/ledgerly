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

/// Money in that may be someone paying back, as either side changes. Empty
/// until both are read.

@ProviderFor(repaymentMatches)
final repaymentMatchesProvider = RepaymentMatchesProvider._();

/// Money in that may be someone paying back, as either side changes. Empty
/// until both are read.

final class RepaymentMatchesProvider
    extends $FunctionalProvider<List<RepaymentMatch>, List<RepaymentMatch>, List<RepaymentMatch>>
    with $Provider<List<RepaymentMatch>> {
  /// Money in that may be someone paying back, as either side changes. Empty
  /// until both are read.
  RepaymentMatchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'repaymentMatchesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$repaymentMatchesHash();

  @$internal
  @override
  $ProviderElement<List<RepaymentMatch>> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  List<RepaymentMatch> create(Ref ref) {
    return repaymentMatches(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<RepaymentMatch> value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<List<RepaymentMatch>>(value));
  }
}

String _$repaymentMatchesHash() => r'2eb29da74eb6f6e42f5fae7ebaacd9bee9b811b2';

/// Money in that asks "Is this lending?", as it changes: what no Money back
/// card already asks about (owner, 6 Dec 2026).

@ProviderFor(lendingQuestions)
final lendingQuestionsProvider = LendingQuestionsProvider._();

/// Money in that asks "Is this lending?", as it changes: what no Money back
/// card already asks about (owner, 6 Dec 2026).

final class LendingQuestionsProvider extends $FunctionalProvider<List<InboxItem>, List<InboxItem>, List<InboxItem>>
    with $Provider<List<InboxItem>> {
  /// Money in that asks "Is this lending?", as it changes: what no Money back
  /// card already asks about (owner, 6 Dec 2026).
  LendingQuestionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lendingQuestionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lendingQuestionsHash();

  @$internal
  @override
  $ProviderElement<List<InboxItem>> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  List<InboxItem> create(Ref ref) {
    return lendingQuestions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<InboxItem> value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<List<InboxItem>>(value));
  }
}

String _$lendingQuestionsHash() => r'edaf94e721104f6ed9c6246e3096b220e4b7d7ea';
