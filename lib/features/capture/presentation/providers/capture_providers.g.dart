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
