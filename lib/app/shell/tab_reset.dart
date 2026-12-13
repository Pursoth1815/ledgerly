import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_tab.dart';

part 'tab_reset.g.dart';

// A tab starts fresh each time you come back to it (owner, 12 Dec 2026): at
// its first page, scrolled to the top, on its first switch (Expenses, Notes,
// Today). The reset happens as you leave, while the tab is hidden, so you
// never see it move back. Tapping the tab you are on still goes back to its
// first page with the usual slide.

/// The tab [path] is in, or null for a page over the tabs (Screen time, the
/// Review Inbox, Show ticket).
AppTab? tabOf(String? path) {
  if (path == null) return null;
  for (final tab in AppTab.values) {
    if (path == tab.path || path.startsWith('${tab.path}/')) return tab;
  }
  return null;
}

/// How many times each tab has been left. A tab's first page is drawn
/// inside a [FreshTab], keyed by this count, so leaving the tab throws its
/// state away: its scroll position, its switch and its chips.
@Riverpod(keepAlive: true)
class TabVisits extends _$TabVisits {
  @override
  Map<AppTab, int> build() => const {};

  void left(AppTab tab) => state = {...state, tab: (state[tab] ?? 0) + 1};
}

/// A tab's first page, drawn again from the start each time the tab is left.
class FreshTab extends ConsumerWidget {
  const FreshTab({required this.tab, required this.child, super.key});

  final AppTab tab;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      KeyedSubtree(key: ValueKey('${tab.name}-${ref.watch(tabVisitsProvider)[tab] ?? 0}'), child: child);
}

/// Pages inside a tab, such as a person's lending or a ticket, close at once,
/// without their slide, when the tab is switched (owner, 12 Dec 2026):
/// coming back shows the tab's first page, not the page sliding away.
abstract final class QuietPops {
  static bool _quiet = false;

  /// For the next frame only: the router is switching tabs.
  static void forNextFrame() {
    _quiet = true;
    // Kept for two frames: the router may rebuild the tab in the frame after
    // the one that notices the change.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _quiet = false);
      SchedulerBinding.instance.scheduleFrame();
    });
  }
}

/// A page inside a tab: the usual Material slide, except when the tab is
/// switched away and back ([QuietPops]), when it closes at once.
class TabPage<T> extends Page<T> {
  const TabPage({required this.child, super.key, super.name, super.arguments, super.restorationId});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _TabPageRoute<T>(this);
}

class _TabPageRoute<T> extends PageRoute<T> with MaterialRouteTransitionMixin<T> {
  _TabPageRoute(TabPage<T> page) : super(settings: page);

  TabPage<T> get _page => settings as TabPage<T>;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => true;

  @override
  bool get fullscreenDialog => false;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';

  @override
  bool didPop(T? result) {
    if (QuietPops._quiet) controller?.reverseDuration = Duration.zero;
    return super.didPop(result);
  }
}
