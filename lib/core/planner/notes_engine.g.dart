// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notes_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(notesEngine)
final notesEngineProvider = NotesEngineProvider._();

final class NotesEngineProvider extends $FunctionalProvider<NotesEngine, NotesEngine, NotesEngine>
    with $Provider<NotesEngine> {
  NotesEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notesEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notesEngineHash();

  @$internal
  @override
  $ProviderElement<NotesEngine> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  NotesEngine create(Ref ref) {
    return notesEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotesEngine value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<NotesEngine>(value));
  }
}

String _$notesEngineHash() => r'd1273f676129c2372bf1899b2531e51252b77dc6';
