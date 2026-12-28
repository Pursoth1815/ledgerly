import '../../core/routing/route_paths.dart';

/// The five tabs (proposal section 3). Tabs are navigation only; the business
/// modules behind them are separate features (ADR 0001).
enum AppTab {
  today('Today', RoutePaths.today),
  money('Money', RoutePaths.money),
  tickets('Tickets', RoutePaths.tickets),
  planner('Planner', RoutePaths.planner),
  more('More', RoutePaths.more);

  const AppTab(this.label, this.path);

  final String label;
  final String path;
}
