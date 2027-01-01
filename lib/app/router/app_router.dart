import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/routing/route_paths.dart';
import '../../design_system/gallery/component_gallery.dart';
import '../../features/accounts/accounts.dart';
import '../../features/backup/backup.dart';
import '../../features/expenses/expenses.dart';
import '../../features/lending/lending.dart';
import '../../features/notes/notes.dart';
import '../../features/parking/parking.dart';
import '../../features/review/review.dart';
import '../../features/tasks/tasks.dart';
import '../../features/tickets/tickets.dart';
import '../../features/today/today.dart';
import '../../features/vault/vault.dart';
import '../../features/wellbeing/wellbeing.dart';
import '../shell/app_shell.dart';
import '../shell/app_tab.dart';
import '../shell/capture_button_visibility.dart';
import '../shell/more_page.dart';
import '../shell/open_accounts.dart';
import '../shell/open_planner.dart';
import '../shell/open_review.dart';
import '../shell/pay_task.dart';
import '../shell/tab_reset.dart';

part 'app_router.g.dart';

/// The app's routes (ADR 0003). Features add their routes here as they are
/// built; they navigate to each other only by path.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  // Every navigator reports its sheets and dialogs, so the capture button
  // can step aside (capture_button_visibility.dart).
  final overlays = ref.read(openOverlaysProvider.notifier);
  final root = GlobalKey<NavigatorState>(debugLabel: 'root');
  final router = GoRouter(
    navigatorKey: root,
    initialLocation: RoutePaths.today,
    observers: [overlays.observer()],
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          for (final tab in AppTab.values)
            StatefulShellBranch(
              observers: [overlays.observer()],
              routes: [
                GoRoute(
                  path: tab.path,
                  // Drawn afresh each time the tab is left (owner, 12 Dec 2026).
                  builder: (context, state) => FreshTab(
                    tab: tab,
                    child: switch (tab) {
                      AppTab.today => TodayScreen(
                        onBackUp: (context) => showBackupSheet(context, startNow: true),
                        onViewBillExpenses: (context, {required accountId, required from, required last}) =>
                            showBillExpensesSheet(
                              context,
                              accountId: accountId,
                              from: from,
                              last: last,
                              onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind),
                            ),
                        onReviewBillAdjustment: openReviewItem,
                        parked: const ParkedCard(),
                        review: const ReviewStack(),
                        lending: LentCard(
                          onOpen: (context) {
                            ref.read(moneyShowsLendingProvider.notifier).set(lending: true);
                            context.go(RoutePaths.money);
                          },
                        ),
                        shows: const TodayShows(),
                        trips: const TripsWeekCard(),
                        screenTime: ScreenTimeTodayCard(onOpen: (context) => context.push(RoutePaths.screenTime)),
                        tasks: TodayTasksCard(
                          onPay: payTask,
                          onOpenAll: (context) {
                            ref.read(plannerShowsTasksProvider.notifier).set(tasks: true);
                            context.go(RoutePaths.planner);
                          },
                        ),
                      ),
                      // The Accounts and Add account sheets write, so they
                      // are passed in here (architecture rule 3).
                      AppTab.money => MoneyScreen(
                        onOpenAccounts: openAccountsSheet,
                        lending: const LendingView(),
                        onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind),
                      ),
                      AppTab.tickets => const TicketsScreen(),
                      AppTab.planner => PlannerScreen(
                        tasks: const TasksView(onPay: payTask),
                        onMakeTask: makeTaskFromNote,
                      ),
                    },
                  ),
                  routes: [
                    // More, from Today's top row. Over the tabs, like Screen
                    // time: no tab bar on it (owner, 1 Jan 2027).
                    if (tab == AppTab.today)
                      GoRoute(
                        path: 'more',
                        parentNavigatorKey: root,
                        builder: (context, state) => const MorePage(),
                        routes: [
                          // Phase 8: the Document Vault, with its categories and
                          // documents inside it. Over the tabs, like Screen time,
                          // so no tab can be switched to from inside it (owner,
                          // 12 Dec 2026).
                          GoRoute(
                            path: 'vault',
                            parentNavigatorKey: root,
                            builder: (context, state) => const VaultScreen(),
                            routes: [
                              GoRoute(
                                path: 'category/:category',
                                parentNavigatorKey: root,
                                builder: (context, state) =>
                                    VaultCategoryScreen(categoryId: state.pathParameters['category']!),
                                routes: [
                                  GoRoute(
                                    path: 'document/:document',
                                    parentNavigatorKey: root,
                                    builder: (context, state) =>
                                        DocumentScreen(documentId: state.pathParameters['document']!),
                                  ),
                                ],
                              ),
                              GoRoute(
                                path: 'document/:document',
                                parentNavigatorKey: root,
                                builder: (context, state) =>
                                    DocumentScreen(documentId: state.pathParameters['document']!),
                              ),
                            ],
                          ),
                        ],
                      ),
                    // Over the tabs, like Screen time: no tab bar on it (owner,
                    // 19 Dec 2026).
                    if (tab == AppTab.money)
                      GoRoute(
                        path: 'trends',
                        parentNavigatorKey: root,
                        builder: (context, state) => const SpendingTrendsPage(),
                      ),
                    if (tab == AppTab.money)
                      GoRoute(
                        path: 'shop/:key',
                        parentNavigatorKey: root,
                        builder: (context, state) => ShopPage(
                          shopKey: state.pathParameters['key']!,
                          onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind),
                        ),
                      ),
                    if (tab == AppTab.money)
                      GoRoute(
                        path: 'lending/:person',
                        pageBuilder: (context, state) => TabPage(
                          key: state.pageKey,
                          name: state.path,
                          child: PersonPage(
                            personId: state.pathParameters['person']!,
                            onOpenSplit: (context, id) => showExpenseSheet(
                              context,
                              expenseId: id,
                              onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind),
                            ),
                          ),
                        ),
                      ),
                    if (tab == AppTab.tickets)
                      GoRoute(
                        path: 'planned/:trip',
                        pageBuilder: (context, state) => TabPage(
                          key: state.pageKey,
                          name: state.path,
                          child: PlannedTripPage(
                            tripId: state.pathParameters['trip']!,
                            addTicket: state.uri.queryParameters.containsKey(RoutePaths.addTicketQuery),
                          ),
                        ),
                      ),
                    if (tab == AppTab.tickets)
                      GoRoute(
                        path: 'ticket/:trip',
                        pageBuilder: (context, state) => TabPage(
                          key: state.pageKey,
                          name: state.path,
                          child: TicketPage(tripId: state.pathParameters['trip']!),
                        ),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
      // Phase 3: the Review Inbox, over the tabs.
      GoRoute(
        path: RoutePaths.review,
        builder: (context, state) => ReviewInboxScreen(
          onReview: openReviewItem,
          onLend: openLending,
          onReviewTicket: openTicketReview,
          bankCode: state.uri.queryParameters['bank'],
          spoken: switch (state.uri.queryParameters) {
            {'card': final card, 'say': final say} => (card: card, accept: say == 'accept'),
            _ => null,
          },
        ),
      ),
      // Phase 9: Screen time, over the tabs (mockup 11).
      GoRoute(path: RoutePaths.screenTime, builder: (context, state) => const ScreenTimeScreen()),
      // A ticket or planned trip opened from Today or the Agenda.
      GoRoute(
        path: RoutePaths.ticketOver(':trip'),
        builder: (context, state) => TicketPage(tripId: state.pathParameters['trip']!),
      ),
      GoRoute(
        path: RoutePaths.plannedTripOver(':trip'),
        builder: (context, state) => PlannedTripPage(tripId: state.pathParameters['trip']!),
      ),
      // Phase 5: Show ticket, full screen over the tabs (mockup T6).
      GoRoute(
        path: '/ticket/:trip',
        builder: (context, state) => ShowTicketPage(tripId: state.pathParameters['trip']!),
      ),
      // Phase 1: every shared component on one page. Not in release builds.
      if (!kReleaseMode) GoRoute(path: RoutePaths.gallery, builder: (context, state) => const ComponentGallery()),
    ],
  );
  // Leaving Money puts it back on Expenses, so Lending shows only when it was
  // just chosen there or from Today's card (owner, 6 Dec 2026). Its person
  // pages are inside Money, so they keep it.
  ref.listen(shellLocationProvider, (was, now) {
    bool inMoney(String? path) => path != null && (path == RoutePaths.money || path.startsWith('${RoutePaths.money}/'));
    if (inMoney(was) && !inMoney(now)) ref.read(moneyShowsLendingProvider.notifier).set(lending: false);
  });
  // Going into the Vault hides the screen from screenshots and recent apps;
  // leaving it locks it again (round 33, V1).
  ref.listen(shellLocationProvider, (was, now) {
    final inside = RoutePaths.inVault(now);
    if (inside != RoutePaths.inVault(was)) ref.read(vaultUnlockProvider.notifier).setInside(inside: inside);
  });
  // Leaving a tab starts it afresh for next time, while it is hidden: its
  // pages close without their slide, and its first page is drawn again
  // (owner, 12 Dec 2026). Planner goes back to Notes, as Money goes back to
  // Expenses above.
  final location = ref.read(shellLocationProvider.notifier);
  final visits = ref.read(tabVisitsProvider.notifier);
  var lastTab = tabOf(RoutePaths.today);
  void track() {
    final path = router.routerDelegate.currentConfiguration.uri.path;
    final tab = tabOf(path);
    if (tab != null && tab != lastTab) {
      QuietPops.forNextFrame();
      if (lastTab case final left?) {
        visits.left(left);
        if (left == AppTab.planner) ref.read(plannerShowsTasksProvider.notifier).set(tasks: false);
        if (left == AppTab.tickets) ref.read(ticketsShowsProvider.notifier).set(null);
      }
    }
    if (tab != null) lastTab = tab;
    location.update(path);
  }

  router.routerDelegate.addListener(track);
  ref.onDispose(() {
    router.routerDelegate.removeListener(track);
    router.dispose();
  });
  return router;
}
