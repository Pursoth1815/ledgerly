import '../../packages/sms_parser/test/show_fixtures.dart' as made_up;

/// The parser's made-up BookMyShow email, for a show on [day] at 19:30.
String showEmailOn(
  DateTime day, {
  String bookingId = 'LOOPDEX',
  String title = 'Moonlit Harbour (UA13+)',
  String? barcode,
  String ticketLink = 'https://example.com/track2',
}) => made_up.showEmail(
  bookingId: bookingId,
  title: title,
  barcode: barcode,
  ticketLink: ticketLink,
  start: '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}T19:30:00+05:30',
);

/// A made-up District email for a show on [day] at 18:05, with no picture.
String districtEmailOn(DateTime day, {String movie = 'Paper Boats (UA13+) | Tamil | 2D'}) =>
    made_up.districtEmail(movie: movie, when: 'Saturday, ${day.day} ${_months[day.month - 1]} ${day.year} | 6:05 PM');

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];
