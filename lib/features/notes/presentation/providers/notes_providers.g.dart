// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notes_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every note, pinned first and then by last edit, as they change.

@ProviderFor(notes)
final notesProvider = NotesProvider._();

/// Every note, pinned first and then by last edit, as they change.

final class NotesProvider extends $FunctionalProvider<AsyncValue<List<Note>>, List<Note>, Stream<List<Note>>>
    with $FutureModifier<List<Note>>, $StreamProvider<List<Note>> {
  /// Every note, pinned first and then by last edit, as they change.
  NotesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notesHash();

  @$internal
  @override
  $StreamProviderElement<List<Note>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<Note>> create(Ref ref) {
    return notes(ref);
  }
}

String _$notesHash() => r'6493d6d69bbb43ec439b9ea72cac120fdc0c9275';
