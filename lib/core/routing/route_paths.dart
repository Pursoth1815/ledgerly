/// Route paths, shared so that features navigate without importing each
/// other's screens (ADR 0003). The app router maps them to screens.
abstract final class RoutePaths {
  static const today = '/today';
  static const money = '/money';
  static const tickets = '/tickets';
  static const planner = '/planner';

  /// Opened from Today's top row, over the tabs (owner, 1 Jan 2027).
  static const more = '$today/more';

  /// Spending trends, over the tabs from Money (mockup 5e, Phase 11, part 2).
  static const spendingTrends = '$money/trends';

  /// One shop's payments, over the tabs from Money's Top shops (round 50,
  /// SH2). [key] is the shop's Paid to name, as `SpendingEntry.shopKey`.
  static String shop(String key) => '$money/shop/${Uri.encodeComponent(key)}';

  /// One person's lending, inside the Money tab.
  static String lendingPerson(String personId) => '$money/lending/$personId';

  /// A planned trip, inside the Tickets tab. With [addTicket], the sheet to
  /// add its ticket opens over it (the Book by reminder's I booked it, T9).
  static String plannedTrip(String tripId, {bool addTicket = false}) =>
      '$tickets/planned/$tripId${addTicket ? '?$addTicketQuery=1' : ''}';
  static const addTicketQuery = 'add';

  /// A ticket's details, inside the Tickets tab (mockups 6b and 6c).
  static String ticket(String tripId) => '$tickets/ticket/$tripId';

  /// The same two pages over the tabs, for the Today and Agenda rows: they
  /// slide over the page and go back to it, without a jump to Tickets first
  /// (owner, 31 Dec 2026).
  static String ticketOver(String tripId) => '/trip/ticket/$tripId';
  static String plannedTripOver(String tripId) => '/trip/planned/$tripId';

  /// Show ticket, full screen over the tabs (mockup T6): the ticket's PDF or
  /// photo.
  static String showTicket(String tripId) => '/ticket/$tripId';

  /// The Document Vault, inside More (mockup 10b), and one of its
  /// categories (V3) and documents (V7). Screenshots are blocked on all of
  /// them.
  static const vault = '$more/vault';
  static String vaultCategory(String categoryId) => '$vault/category/$categoryId';

  /// A document opened from [categoryId]'s page goes back to it; one opened
  /// from the Vault goes back to the Vault.
  static String vaultDocument(String documentId, {String? categoryId}) =>
      '${categoryId == null ? vault : vaultCategory(categoryId)}/document/$documentId';

  /// Whether [path] is in the Vault.
  static bool inVault(String? path) => path != null && (path == vault || path.startsWith('$vault/'));

  /// Screen time, over the tabs (mockup 11), from More's tile.
  /// Android only.
  static const screenTime = '/screen-time';

  /// The Review Inbox, over the tabs (proposal section 5). `?bank=YESBNK`
  /// opens it on one bank.
  static const review = '/review';

  /// The Review Inbox with [card] in front, which then goes as if it was slid
  /// away (canvas 42e). Loopd's own id of the card, nothing of its payment.
  static String reviewSpoken(String card, {required bool accept}) =>
      '$review?card=$card&say=${accept ? 'accept' : 'delete'}';

  /// The component gallery; debug and profile builds only.
  static const gallery = '/gallery';
}
