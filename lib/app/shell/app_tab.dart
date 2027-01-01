import '../../core/routing/route_paths.dart';

/// The four tabs (proposal section 3). More opens from Today's top row
/// (owner, 1 Jan 2027). Tabs are navigation only; the business
/// modules behind them are separate features (ADR 0001).
enum AppTab {
  today('Today', RoutePaths.today),
  money('Money', RoutePaths.money),
  tickets('Tickets', RoutePaths.tickets),
  planner('Planner', RoutePaths.planner);

  const AppTab(this.label, this.path);

  final String label;
  final String path;
}
