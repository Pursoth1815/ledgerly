// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bank_mailboxes.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(bankMailboxes)
final bankMailboxesProvider = BankMailboxesProvider._();

final class BankMailboxesProvider extends $FunctionalProvider<BankMailboxes, BankMailboxes, BankMailboxes>
    with $Provider<BankMailboxes> {
  BankMailboxesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bankMailboxesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bankMailboxesHash();

  @$internal
  @override
  $ProviderElement<BankMailboxes> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  BankMailboxes create(Ref ref) {
    return bankMailboxes(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BankMailboxes value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<BankMailboxes>(value));
  }
}

String _$bankMailboxesHash() => r'6bbf181cbfb9d6bc935c0a8ace5fb86846d75a4b';

/// The mailboxes as the Bank emails sheet and More show them. Refreshed
/// after each change and each check.

@ProviderFor(MailboxViews)
final mailboxViewsProvider = MailboxViewsProvider._();

/// The mailboxes as the Bank emails sheet and More show them. Refreshed
/// after each change and each check.
final class MailboxViewsProvider extends $AsyncNotifierProvider<MailboxViews, List<MailboxView>> {
  /// The mailboxes as the Bank emails sheet and More show them. Refreshed
  /// after each change and each check.
  MailboxViewsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mailboxViewsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mailboxViewsHash();

  @$internal
  @override
  MailboxViews create() => MailboxViews();
}

String _$mailboxViewsHash() => r'a10141c3385c3b537be31689ae6951aec2bd2dee';

/// The mailboxes as the Bank emails sheet and More show them. Refreshed
/// after each change and each check.

abstract class _$MailboxViews extends $AsyncNotifier<List<MailboxView>> {
  FutureOr<List<MailboxView>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<MailboxView>>, List<MailboxView>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<MailboxView>>, List<MailboxView>>,
              AsyncValue<List<MailboxView>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
