// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What the capture line is matched against (proposal section 10): the
/// owner's bank accounts and cards, categories, people in Lending and shops
/// named before. Read once when the sheet opens; the sheet is short-lived.

@ProviderFor(commandWords)
final commandWordsProvider = CommandWordsProvider._();

/// What the capture line is matched against (proposal section 10): the
/// owner's bank accounts and cards, categories, people in Lending and shops
/// named before. Read once when the sheet opens; the sheet is short-lived.

final class CommandWordsProvider
    extends $FunctionalProvider<AsyncValue<CommandWords>, CommandWords, FutureOr<CommandWords>>
    with $FutureModifier<CommandWords>, $FutureProvider<CommandWords> {
  /// What the capture line is matched against (proposal section 10): the
  /// owner's bank accounts and cards, categories, people in Lending and shops
  /// named before. Read once when the sheet opens; the sheet is short-lived.
  CommandWordsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'commandWordsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$commandWordsHash();

  @$internal
  @override
  $FutureProviderElement<CommandWords> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<CommandWords> create(Ref ref) {
    return commandWords(ref);
  }
}

String _$commandWordsHash() => r'56e6896aff4db00c34451fe9be0410ea0d1f7d5f';

/// The time the capture line reads against; fixed in tests.

@ProviderFor(captureClock)
final captureClockProvider = CaptureClockProvider._();

/// The time the capture line reads against; fixed in tests.

final class CaptureClockProvider
    extends $FunctionalProvider<DateTime Function(), DateTime Function(), DateTime Function()>
    with $Provider<DateTime Function()> {
  /// The time the capture line reads against; fixed in tests.
  CaptureClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captureClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return captureClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<DateTime Function()>(value));
  }
}

String _$captureClockHash() => r'6bcb44a317c9f5cb5b875eb1ae2a159f4f06523c';

/// Picks for Decide for me, each choice as likely as the others; fixed in
/// tests.

@ProviderFor(decideRandom)
final decideRandomProvider = DecideRandomProvider._();

/// Picks for Decide for me, each choice as likely as the others; fixed in
/// tests.

final class DecideRandomProvider extends $FunctionalProvider<Random, Random, Random> with $Provider<Random> {
  /// Picks for Decide for me, each choice as likely as the others; fixed in
  /// tests.
  DecideRandomProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'decideRandomProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$decideRandomHash();

  @$internal
  @override
  $ProviderElement<Random> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  Random create(Ref ref) {
    return decideRandom(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Random value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<Random>(value));
  }
}

String _$decideRandomHash() => r'4bfe8816379a99e00d4cbe61fb6bcf0b00af8e2f';

/// The answer to a question typed on the capture line (Phase 10, part 2),
/// worked out from the owner's data when asked; nothing is saved.

@ProviderFor(captureAnswer)
final captureAnswerProvider = CaptureAnswerFamily._();

/// The answer to a question typed on the capture line (Phase 10, part 2),
/// worked out from the owner's data when asked; nothing is saved.

final class CaptureAnswerProvider
    extends $FunctionalProvider<AsyncValue<CaptureAnswer>, CaptureAnswer, FutureOr<CaptureAnswer>>
    with $FutureModifier<CaptureAnswer>, $FutureProvider<CaptureAnswer> {
  /// The answer to a question typed on the capture line (Phase 10, part 2),
  /// worked out from the owner's data when asked; nothing is saved.
  CaptureAnswerProvider._({required CaptureAnswerFamily super.from, required Question super.argument})
    : super(
        retry: null,
        name: r'captureAnswerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureAnswerHash();

  @override
  String toString() {
    return r'captureAnswerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CaptureAnswer> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<CaptureAnswer> create(Ref ref) {
    final argument = this.argument as Question;
    return captureAnswer(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CaptureAnswerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$captureAnswerHash() => r'88786e17c711c8390ecc06e8568c79e41adae7fc';

/// The answer to a question typed on the capture line (Phase 10, part 2),
/// worked out from the owner's data when asked; nothing is saved.

final class CaptureAnswerFamily extends $Family with $FunctionalFamilyOverride<FutureOr<CaptureAnswer>, Question> {
  CaptureAnswerFamily._()
    : super(
        retry: null,
        name: r'captureAnswerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The answer to a question typed on the capture line (Phase 10, part 2),
  /// worked out from the owner's data when asked; nothing is saved.

  CaptureAnswerProvider call(Question question) => CaptureAnswerProvider._(argument: question, from: this);

  @override
  String toString() => r'captureAnswerProvider';
}
