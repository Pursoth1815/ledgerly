// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tab_reset.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How many times each tab has been left. A tab's first page is drawn
/// inside a [FreshTab], keyed by this count, so leaving the tab throws its
/// state away: its scroll position, its switch and its chips.

@ProviderFor(TabVisits)
final tabVisitsProvider = TabVisitsProvider._();

/// How many times each tab has been left. A tab's first page is drawn
/// inside a [FreshTab], keyed by this count, so leaving the tab throws its
/// state away: its scroll position, its switch and its chips.
final class TabVisitsProvider extends $NotifierProvider<TabVisits, Map<AppTab, int>> {
  /// How many times each tab has been left. A tab's first page is drawn
  /// inside a [FreshTab], keyed by this count, so leaving the tab throws its
  /// state away: its scroll position, its switch and its chips.
  TabVisitsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tabVisitsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tabVisitsHash();

  @$internal
  @override
  TabVisits create() => TabVisits();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<AppTab, int> value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<Map<AppTab, int>>(value));
  }
}

String _$tabVisitsHash() => r'e47ccdb7e928ecdb3059dcd8faea0d51ab772681';

/// How many times each tab has been left. A tab's first page is drawn
/// inside a [FreshTab], keyed by this count, so leaving the tab throws its
/// state away: its scroll position, its switch and its chips.

abstract class _$TabVisits extends $Notifier<Map<AppTab, int>> {
  Map<AppTab, int> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<AppTab, int>, Map<AppTab, int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<AppTab, int>, Map<AppTab, int>>,
              Map<AppTab, int>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
