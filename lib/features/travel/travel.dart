/// Travel: train and bus tickets and planned trips (proposal section 7,
/// mockups 6 and T1 to T3). Public file of the feature.
///
/// `app/` puts the Travel screen in its tab, the planned trip page on its
/// route, and the trip sheet behind the + sheet's Trip shortcut
/// (architecture rule 3).
library;

export 'presentation/planned_trip_page.dart' show PlannedTripPage;
export 'presentation/travel_screen.dart' show TravelScreen;
export 'presentation/trip_sheet.dart' show TripSheet, showTripSheet;
