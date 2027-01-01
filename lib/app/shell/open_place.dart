import 'package:command_parser/command_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/platform/shared_text.dart';
import '../../core/routing/route_paths.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../features/expenses/expenses.dart';
import '../../features/notes/notes.dart';
import '../../features/tickets/tickets.dart';

/// "open screen time", typed or spoken (owner, 1 Jan 2027): one of Loopd's
/// pages, else the app of that name on the phone. An app comes first when the
/// page is only a guess.
Future<void> openPlace(BuildContext context, OpenCommand open) async {
  if (!open.sure && await openApp(context, open)) return;
  if (!context.mounted) return;
  if (open.page case final page?) return _openPage(context, page);
  if (await openApp(context, open) || !context.mounted) return;
  showLoopdToast(context, 'No app called ${open.name} here', kind: LoopdToastKind.problem);
}

/// Opens the app on the phone that [open] names; false when there is none.
Future<bool> openApp(BuildContext context, OpenCommand open) async {
  // iOS: Coming Soon.
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  final share = ProviderScope.containerOf(context, listen: false).read(shareApiProvider);
  final apps = await share.apps();
  final name = closestName(open.name, apps.keys);
  return name != null && await share.startApp(apps[name]!);
}

void _openPage(BuildContext context, LoopdPage page) {
  final container = ProviderScope.containerOf(context, listen: false);
  final router = GoRouter.of(context);
  switch (page) {
    case LoopdPage.today:
      router.go(RoutePaths.today);
    case LoopdPage.money || LoopdPage.dues:
      container.read(moneyShowsLendingProvider.notifier).set(lending: page == LoopdPage.dues);
      router.go(RoutePaths.money);
    case LoopdPage.trends:
      router.go(RoutePaths.spendingTrends);
    case LoopdPage.tickets || LoopdPage.shows:
      container.read(ticketsShowsProvider.notifier).set(page == LoopdPage.shows ? TicketsFilter.shows : null);
      router.go(RoutePaths.tickets);
    case LoopdPage.notes || LoopdPage.agenda:
      container.read(plannerShowsTasksProvider.notifier).set(tasks: page == LoopdPage.agenda);
      router.go(RoutePaths.planner);
    case LoopdPage.review:
      router.push(RoutePaths.review).ignore();
    case LoopdPage.vault:
      router.go(RoutePaths.vault);
    case LoopdPage.screenTime:
      router.push(RoutePaths.screenTime).ignore();
    case LoopdPage.more:
      router.go(RoutePaths.more);
  }
}
