// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'screen_time_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Today's date and time for Screen time; fixed in tests.

@ProviderFor(screenTimeClock)
final screenTimeClockProvider = ScreenTimeClockProvider._();

/// Today's date and time for Screen time; fixed in tests.

final class ScreenTimeClockProvider
    extends $FunctionalProvider<DateTime Function(), DateTime Function(), DateTime Function()>
    with $Provider<DateTime Function()> {
  /// Today's date and time for Screen time; fixed in tests.
  ScreenTimeClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenTimeClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenTimeClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return screenTimeClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<DateTime Function()>(value));
  }
}

String _$screenTimeClockHash() => r'668136bcb2d7724ddc0731c4a668d03d516a8ac2';

/// Screen time for the last 14 days (mockup 11): read from Android, with the
/// finished days Loopd saved (Phase 9, part 2); null while usage access is
/// off, and on iOS. Read again when Loopd comes back to the screen, at most
/// every 30 seconds, and by [ScreenTimeData.refresh].

@ProviderFor(ScreenTimeData)
final screenTimeDataProvider = ScreenTimeDataProvider._();

/// Screen time for the last 14 days (mockup 11): read from Android, with the
/// finished days Loopd saved (Phase 9, part 2); null while usage access is
/// off, and on iOS. Read again when Loopd comes back to the screen, at most
/// every 30 seconds, and by [ScreenTimeData.refresh].
final class ScreenTimeDataProvider extends $AsyncNotifierProvider<ScreenTimeData, ScreenTime?> {
  /// Screen time for the last 14 days (mockup 11): read from Android, with the
  /// finished days Loopd saved (Phase 9, part 2); null while usage access is
  /// off, and on iOS. Read again when Loopd comes back to the screen, at most
  /// every 30 seconds, and by [ScreenTimeData.refresh].
  ScreenTimeDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenTimeDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenTimeDataHash();

  @$internal
  @override
  ScreenTimeData create() => ScreenTimeData();
}

String _$screenTimeDataHash() => r'eacd1b573d9fdda9783790d7a0af9ec4dbeb6c39';

/// Screen time for the last 14 days (mockup 11): read from Android, with the
/// finished days Loopd saved (Phase 9, part 2); null while usage access is
/// off, and on iOS. Read again when Loopd comes back to the screen, at most
/// every 30 seconds, and by [ScreenTimeData.refresh].

abstract class _$ScreenTimeData extends $AsyncNotifier<ScreenTime?> {
  FutureOr<ScreenTime?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ScreenTime?>, ScreenTime?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ScreenTime?>, ScreenTime?>,
              AsyncValue<ScreenTime?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// App names and icons, kept for as long as Loopd runs. A package Android no
/// longer knows stays out, and shows as its letter.

@ProviderFor(AppLabels)
final appLabelsProvider = AppLabelsProvider._();

/// App names and icons, kept for as long as Loopd runs. A package Android no
/// longer knows stays out, and shows as its letter.
final class AppLabelsProvider extends $NotifierProvider<AppLabels, Map<String, UsageAppInfo>> {
  /// App names and icons, kept for as long as Loopd runs. A package Android no
  /// longer knows stays out, and shows as its letter.
  AppLabelsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLabelsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLabelsHash();

  @$internal
  @override
  AppLabels create() => AppLabels();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, UsageAppInfo> value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<Map<String, UsageAppInfo>>(value));
  }
}

String _$appLabelsHash() => r'29721541e5fdf07d66e22b30e49a03a2aecf7091';

/// App names and icons, kept for as long as Loopd runs. A package Android no
/// longer knows stays out, and shows as its letter.

abstract class _$AppLabels extends $Notifier<Map<String, UsageAppInfo>> {
  Map<String, UsageAppInfo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, UsageAppInfo>, Map<String, UsageAppInfo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, UsageAppInfo>, Map<String, UsageAppInfo>>,
              Map<String, UsageAppInfo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
