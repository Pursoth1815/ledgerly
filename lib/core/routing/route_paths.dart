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

  /// A planned trip, inside the Travel tab. With [addTicket], the sheet to
  /// add its ticket opens over it (the Book by reminder's I booked it, T9).
  static String plannedTrip(String tripId, {bool addTicket = false}) =>
      '$travel/planned/$tripId${addTicket ? '?$addTicketQuery=1' : ''}';
  static const addTicketQuery = 'add';

  /// A ticket's details, inside the Travel tab (mockups 6b and 6c).
  static String ticket(String tripId) => '$travel/ticket/$tripId';

  /// Show ticket, full screen over the tabs (mockup T6): the ticket's PDF or
  /// photo.
  static String showTicket(String tripId) => '/ticket/$tripId';

  /// The Review Inbox, over the tabs (proposal section 5). `?bank=YESBNK`
  /// opens it on one bank.
  static const review = '/review';

  /// The component gallery; debug and profile builds only.
  static const gallery = '/gallery';
}
