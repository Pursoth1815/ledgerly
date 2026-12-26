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

String _$mailboxViewsHash() => r'da6d45a2518c3996cf6430feef4ede5069d52712';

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

/// Whether bank emails are being read from Gmail now. Today shows a
/// shimmer where the payments to confirm go meanwhile, so a card found in
/// an email does not appear from nowhere (owner, 12 Dec 2026).

@ProviderFor(MailChecking)
final mailCheckingProvider = MailCheckingProvider._();

/// Whether bank emails are being read from Gmail now. Today shows a
/// shimmer where the payments to confirm go meanwhile, so a card found in
/// an email does not appear from nowhere (owner, 12 Dec 2026).
final class MailCheckingProvider extends $NotifierProvider<MailChecking, bool> {
  /// Whether bank emails are being read from Gmail now. Today shows a
  /// shimmer where the payments to confirm go meanwhile, so a card found in
  /// an email does not appear from nowhere (owner, 12 Dec 2026).
  MailCheckingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mailCheckingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mailCheckingHash();

  @$internal
  @override
  MailChecking create() => MailChecking();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<bool>(value));
  }
}

String _$mailCheckingHash() => r'e5bfb94ee6dc36108b034b7a4f78301ddecde13d';

/// Whether bank emails are being read from Gmail now. Today shows a
/// shimmer where the payments to confirm go meanwhile, so a card found in
/// an email does not appear from nowhere (owner, 12 Dec 2026).

abstract class _$MailChecking extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Whether Gmail may still tell of a payment that seems late: a connected
/// mailbox is being read, or was not read yet on [today]. A mailbox that
/// could not be read says nothing more. Until then the Agenda does not say
/// "Not seen yet" (owner, 26 Dec 2026).

@ProviderFor(mailMayTell)
final mailMayTellProvider = MailMayTellFamily._();

/// Whether Gmail may still tell of a payment that seems late: a connected
/// mailbox is being read, or was not read yet on [today]. A mailbox that
/// could not be read says nothing more. Until then the Agenda does not say
/// "Not seen yet" (owner, 26 Dec 2026).

final class MailMayTellProvider extends $FunctionalProvider<bool, bool, bool> with $Provider<bool> {
  /// Whether Gmail may still tell of a payment that seems late: a connected
  /// mailbox is being read, or was not read yet on [today]. A mailbox that
  /// could not be read says nothing more. Until then the Agenda does not say
  /// "Not seen yet" (owner, 26 Dec 2026).
  MailMayTellProvider._({required MailMayTellFamily super.from, required DateTime super.argument})
    : super(
        retry: null,
        name: r'mailMayTellProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mailMayTellHash();

  @override
  String toString() {
    return r'mailMayTellProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as DateTime;
    return mailMayTell(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<bool>(value));
  }

  @override
  bool operator ==(Object other) {
    return other is MailMayTellProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$mailMayTellHash() => r'4291d1b58f125dfde924199048b4783c76fbdb5f';

/// Whether Gmail may still tell of a payment that seems late: a connected
/// mailbox is being read, or was not read yet on [today]. A mailbox that
/// could not be read says nothing more. Until then the Agenda does not say
/// "Not seen yet" (owner, 26 Dec 2026).

final class MailMayTellFamily extends $Family with $FunctionalFamilyOverride<bool, DateTime> {
  MailMayTellFamily._()
    : super(
        retry: null,
        name: r'mailMayTellProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether Gmail may still tell of a payment that seems late: a connected
  /// mailbox is being read, or was not read yet on [today]. A mailbox that
  /// could not be read says nothing more. Until then the Agenda does not say
  /// "Not seen yet" (owner, 26 Dec 2026).

  MailMayTellProvider call(DateTime today) => MailMayTellProvider._(argument: today, from: this);

  @override
  String toString() => r'mailMayTellProvider';
}
