/// Tickets: train, bus and show tickets and planned trips (proposal section 7,
/// mockups 6, 6b, 6c, T1 to T7 and 29). Public file of the feature.
///
/// `app/` puts the Tickets screen in its tab, Trips this week and today's show on Today, the planned trip and ticket
/// pages and Show ticket on their routes, the trip sheet behind the + sheet's
/// Trip shortcut and a shared ticket file, and "Check this ticket" behind the
/// Review Inbox's ticket cards; it asks Allow alarms (T7) once a ticket is
/// saved (architecture rule 3).
library;

export 'presentation/alarm_sheet.dart' show AllowAlarmsSheet, showAllowAlarmsSheet;
export 'presentation/planned_trip_page.dart' show PlannedTripPage;
export 'presentation/providers/tickets_providers.dart' show TicketsFilter, ticketsShowsProvider;
export 'presentation/show_cards.dart' show TodayShows, showShowSheet;
export 'presentation/show_ticket.dart' show ShowPass, ShowTicketView, showGradient;
export 'presentation/show_ticket_page.dart' show ShowTicketPage;
export 'presentation/ticket_page.dart' show TicketPage;
export 'presentation/tickets_parts.dart'
    show TicketFileLoading, TripIcon, departText, reminderText, shortTripDay, ticketFileFailureText, tripDay;
export 'presentation/tickets_screen.dart' show TicketsScreen;
export 'presentation/trip_sheet.dart' show TripSheet, showTicketReview, showTripSheet;
export 'presentation/trips_week_card.dart' show TripsWeekCard;
