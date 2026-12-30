// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_time.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How long Loopd takes to show Today with its data (Phase 14, part 5). It
/// is told once, and Android logs it; there is nothing to do where that
/// fails (a test, or iOS).

@ProviderFor(todayReady)
final todayReadyProvider = TodayReadyProvider._();

/// How long Loopd takes to show Today with its data (Phase 14, part 5). It
/// is told once, and Android logs it; there is nothing to do where that
/// fails (a test, or iOS).

final class TodayReadyProvider extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// How long Loopd takes to show Today with its data (Phase 14, part 5). It
  /// is told once, and Android logs it; there is nothing to do where that
  /// fails (a test, or iOS).
  TodayReadyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayReadyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayReadyHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return todayReady(ref);
  }
}

String _$todayReadyHash() => r'4a52ad721d808bd9a38b43a2b31f2a99191fe3f4';
