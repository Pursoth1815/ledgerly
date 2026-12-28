import 'package:sms_parser/sms_parser.dart' show ShowApp;

import '../travel/travel_types.dart';

export 'package:sms_parser/sms_parser.dart' show ShowApp;

/// Where a show ticket is: waiting in the Review Inbox, saved, or deleted.
enum ShowStatus { pending, saved, deleted }

/// A BookMyShow or District ticket (Phase 12, part 3, rounds 58 and 59). Only what its email
/// said is set.
class ShowTicket {
  const ShowTicket({
    required this.id,
    required this.app,
    required this.bookingId,
    required this.title,
    required this.venue,
    required this.day,
    required this.startMinute,
    this.qrText,
    this.certificate,
    this.language,
    this.format,
    this.screen,
    this.city,
    this.seatClass,
    this.seats = const [],
    this.tickets,
    this.totalPaise,
    this.pictureId,
    this.ticketUrl,
  });

  final String id;
  final ShowApp app;
  final String bookingId;
  final String title;
  final String? certificate;
  final String? language;
  final String? format;
  final String venue;
  final String? screen;
  final String? city;

  /// The show's day, at local midnight, and its start in minutes after
  /// midnight.
  final DateTime day;
  final int startMinute;
  final String? seatClass;
  final List<String> seats;
  final int? tickets;
  final String? qrText;
  final int? totalPaise;

  /// The movie's picture, once downloaded.
  final String? pictureId;

  /// Its own page on BookMyShow, for Open app.
  final String? ticketUrl;

  TicketFile? get picture => switch (pictureId) {
    final id? => TicketFile(id: id, kind: TicketFileKind.image),
    null => null,
  };

  /// The cinema and its city, once: many cinemas' names end with it.
  String get place => switch (city) {
    final city? when !venue.toLowerCase().endsWith(city.toLowerCase()) => '$venue, $city',
    _ => venue,
  };

  /// "SCREEN 3" under the label Screen is just "3".
  String? get screenNumber => screen?.replaceFirst(RegExp(r'^\s*screen\s+', caseSensitive: false), '');

  DateTime get startsAt => DateTime(day.year, day.month, day.day, startMinute ~/ 60, startMinute % 60);

  /// The email gives no end time, so a show is over the next day (owner, 28
  /// Dec 2026).
  bool isUpcoming(DateTime now) => !day.isBefore(DateTime(now.year, now.month, now.day));

  bool isOn(DateTime now) => day == DateTime(now.year, now.month, now.day);
}

/// Today's tickets: every show on [now]'s day, soonest first.
List<ShowTicket> showsToday(List<ShowTicket> shows, DateTime now) => [
  for (final show in shows)
    if (show.isOn(now)) show,
]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
