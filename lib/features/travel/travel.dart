/// Travel: train and bus tickets and planned trips (proposal section 7,
/// mockups 6, 6b, 6c and T1 to T7). Public file of the feature.
///
/// `app/` puts the Travel screen in its tab, Trips this week on Today, the planned trip and ticket
/// pages and Show ticket on their routes, the trip sheet behind the + sheet's
/// Trip shortcut and a shared ticket file, and "Check this ticket" behind the
/// Review Inbox's ticket cards; it asks Allow alarms (T7) once a ticket is
/// saved (architecture rule 3).
library;

export 'presentation/alarm_sheet.dart' show AllowAlarmsSheet, showAllowAlarmsSheet;
export 'presentation/planned_trip_page.dart' show PlannedTripPage;
export 'presentation/providers/travel_providers.dart' show travelShowsProvider;
export 'presentation/show_ticket_page.dart' show ShowTicketPage;
export 'presentation/ticket_page.dart' show TicketPage;
export 'presentation/travel_parts.dart'
    show TicketFileLoading, TripIcon, departText, reminderText, shortTripDay, ticketFileFailureText, tripDay;
export 'presentation/travel_screen.dart' show TravelScreen;
export 'presentation/trip_sheet.dart' show TripSheet, showTicketReview, showTripSheet;
export 'presentation/trips_week_card.dart' show TripsWeekCard;
