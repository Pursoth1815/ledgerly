/// Route paths, shared so that features navigate without importing each
/// other's screens (ADR 0003). The app router maps them to screens.
abstract final class RoutePaths {
  static const today = '/today';
  static const money = '/money';
  static const travel = '/travel';
  static const planner = '/planner';
  static const more = '/more';

  /// One person's lending, inside the Money tab.
  static String lendingPerson(String personId) => '$money/lending/$personId';

  /// A planned trip, inside the Travel tab.
  static String plannedTrip(String tripId) => '$travel/planned/$tripId';

  /// The Review Inbox, over the tabs (proposal section 5). `?bank=YESBNK`
  /// opens it on one bank.
  static const review = '/review';

  /// The component gallery; debug and profile builds only.
  static const gallery = '/gallery';
}
