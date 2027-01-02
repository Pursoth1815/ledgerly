/// Train and bus trips (proposal section 7, mockups 6 and T1 to T3).
library;

enum TripKind {
  train('train'),
  bus('bus');

  const TripKind(this.db);

  final String db;

  static TripKind fromDb(String value) => values.firstWhere((kind) => kind.db == value);
}

/// How a planned train is booked. Tatkal opens the day before travel.
enum TripQuota {
  general('general'),
  tatkal('tatkal');

  const TripQuota(this.db);

  final String db;

  static TripQuota? fromDb(String? value) => values.where((quota) => quota.db == value).firstOrNull;
}

/// Tatkal opens at 10:00 for AC classes and 11:00 for the others.
enum TatkalClass {
  ac('ac'),
  nonAc('non_ac');

  const TatkalClass(this.db);

  final String db;

  static TatkalClass? fromDb(String? value) => values.where((tatkal) => tatkal.db == value).firstOrNull;
}

/// A ticket PDF or a photo of the ticket.
enum TicketFileKind {
  pdf('pdf'),
  image('image');

  const TicketFileKind(this.db);

  final String db;

  static TicketFileKind fromDb(String value) => values.firstWhere((kind) => kind.db == value);
}

/// A ticket's PDF or photo, kept encrypted on this phone (ADR 0010). Only
/// its id is in the database; the file itself is not in backups yet.
class TicketFile {
  const TicketFile({required this.id, required this.kind, this.pages = 1, this.format = currentFormat});

  /// The crypto format files are written in now.
  static const currentFormat = 1;

  final String id;
  final TicketFileKind kind;

  /// A PDF's pages; a photo has one.
  final int pages;

  /// The crypto format it was written in.
  final int format;

  @override
  bool operator ==(Object other) =>
      other is TicketFile && other.id == id && other.kind == kind && other.pages == pages && other.format == format;

  @override
  int get hashCode => Object.hash(id, kind, pages, format);
}

/// What a trip says, before it is saved or as it is changed. A ticket has
/// a departure time; a planned trip has a book-by day and a reminder time
/// instead.
class TripInput {
  const TripInput({
    required this.kind,
    required this.planned,
    required this.from,
    required this.to,
    required this.date,
    this.departMinute,
    this.arriveMinute,
    this.number,
    this.operator,
    this.travelClass,
    this.coach,
    this.seat,
    this.berth,
    this.reference,
    this.boardingPoint,
    this.bookBy,
    this.quota,
    this.tatkalClass,
    this.remindMinute,
    this.file,
  });

  final TripKind kind;
  final bool planned;
  final String from;
  final String to;

  /// The day it leaves; only the date counts.
  final DateTime date;

  /// Minutes after midnight.
  final int? departMinute;

  /// When a ticket arrives, in minutes after midnight; it can be the next
  /// day. Optional.
  final int? arriveMinute;

  /// The train number, or the bus route.
  final String? number;
  final String? operator;
  final String? travelClass;
  final String? coach;

  /// The seat number, train or bus.
  final String? seat;

  /// A train's berth.
  final String? berth;

  /// The PNR, or the bus ticket reference.
  final String? reference;

  /// Where a bus picks you up, from its PDF or typed (owner, 19 Dec 2026).
  /// A train's boarding station comes only from its SMS, in [Trip.extras].
  final String? boardingPoint;
  final DateTime? bookBy;
  final TripQuota? quota;
  final TatkalClass? tatkalClass;

  /// Minutes after midnight.
  final int? remindMinute;

  /// A ticket's PDF or photo; a planned trip has none.
  final TicketFile? file;

  /// "train", "bus" or "Tatkal": what to book.
  String get ticketName => switch (kind) {
    _ when quota == TripQuota.tatkal => 'Tatkal',
    TripKind.train => 'train',
    TripKind.bus => 'bus',
  };

  /// "Chennai → Madurai". A planned trip may not know its places yet: then
  /// "To Madurai", "From Chennai" or "Tatkal ticket" (owner, 1 Jan 2027).
  String get route => switch ((from, to)) {
    ('', '') => '${ticketName[0].toUpperCase()}${ticketName.substring(1)} ticket',
    ('', _) => 'To $to',
    (_, '') => 'From $from',
    _ => '$from → $to',
  };
}

/// What a ticket SMS adds to a ticket (Travel part 4): the railway's chart
/// status and boarding station, or the bus's number plate, conductor's phone
/// and platform. They are not typed in: only an SMS sets them.
class TicketExtras {
  const TicketExtras({this.chartPrepared, this.boardingFrom, this.vehicle, this.conductorPhone, this.platform});

  /// True once the chart is prepared; null when no SMS has said.
  final bool? chartPrepared;

  /// The station boarding is allowed from, when it is not the start.
  final String? boardingFrom;

  /// A bus's number plate, such as TN00AA0000.
  final String? vehicle;

  /// The conductor's phone number, digits only.
  final String? conductorPhone;
  final String? platform;

  bool get isEmpty =>
      chartPrepared == null && boardingFrom == null && vehicle == null && conductorPhone == null && platform == null;

  /// These, with what [newer] says in place of each.
  TicketExtras updatedBy(TicketExtras newer) => TicketExtras(
    chartPrepared: newer.chartPrepared ?? chartPrepared,
    boardingFrom: newer.boardingFrom ?? boardingFrom,
    vehicle: newer.vehicle ?? vehicle,
    conductorPhone: newer.conductorPhone ?? conductorPhone,
    platform: newer.platform ?? platform,
  );

  @override
  bool operator ==(Object other) =>
      other is TicketExtras &&
      other.chartPrepared == chartPrepared &&
      other.boardingFrom == boardingFrom &&
      other.vehicle == vehicle &&
      other.conductorPhone == conductorPhone &&
      other.platform == platform;

  @override
  int get hashCode => Object.hash(chartPrepared, boardingFrom, vehicle, conductorPhone, platform);
}

/// A saved trip.
class Trip extends TripInput {
  const Trip({
    required this.id,
    required super.kind,
    required super.planned,
    required super.from,
    required super.to,
    required super.date,
    super.departMinute,
    super.arriveMinute,
    super.number,
    super.operator,
    super.travelClass,
    super.coach,
    super.seat,
    super.berth,
    super.reference,
    super.boardingPoint,
    super.bookBy,
    super.quota,
    super.tatkalClass,
    super.remindMinute,
    super.file,
    this.extras = const TicketExtras(),
  });

  final String id;

  /// What ticket SMS added; a planned trip has none.
  final TicketExtras extras;

  /// When a ticket leaves; null for a planned trip.
  DateTime? get departsAt => switch (departMinute) {
    final minute? => DateTime(date.year, date.month, date.day, minute ~/ 60, minute % 60),
    null => null,
  };

  /// Still to come at [now]: a ticket until it leaves, a planned trip until
  /// its day is over.
  bool isUpcoming(DateTime now) => switch (departsAt) {
    final at? => !at.isBefore(now),
    null => !date.isBefore(DateTime(now.year, now.month, now.day)),
  };

  /// When it leaves, or the start of its day for a planned trip: the order
  /// of the Tickets list.
  DateTime get sortTime => departsAt ?? date;
}

/// The Tickets list's two parts: what is still to come, soonest first, and
/// what is over, newest first.
({List<Trip> upcoming, List<Trip> earlier}) splitTrips(List<Trip> trips, DateTime now) {
  final upcoming = [
    for (final trip in trips)
      if (trip.isUpcoming(now)) trip,
  ]..sort((a, b) => a.sortTime.compareTo(b.sortTime));
  final earlier = [
    for (final trip in trips)
      if (!trip.isUpcoming(now)) trip,
  ]..sort((a, b) => b.sortTime.compareTo(a.sortTime));
  return (upcoming: upcoming, earlier: earlier);
}

/// Today's "Trips this week" (proposal section 3): every ticket still to
/// come in the next seven days, today included, soonest first. A planned
/// trip has no ticket yet, so it is not one of them.
List<Trip> tripsThisWeek(List<Trip> trips, DateTime now) {
  final end = DateTime(now.year, now.month, now.day + 7);
  return [
    for (final trip in trips)
      if (!trip.planned && trip.isUpcoming(now) && trip.date.isBefore(end)) trip,
  ]..sort((a, b) => a.sortTime.compareTo(b.sortTime));
}

/// When booking opens, in minutes after midnight (owner, 3 Dec 2026): the
/// book-by reminder's default time. A train opens at 8:00 and a bus at
/// 10:00; Tatkal opens at 10:00 for AC and 11:00 for Non-AC.
int bookingOpensMinute(TripKind kind, {TripQuota? quota, TatkalClass? tatkalClass}) =>
    switch ((kind, quota, tatkalClass)) {
      (TripKind.bus, _, _) => 10 * 60,
      (TripKind.train, TripQuota.tatkal, TatkalClass.nonAc) => 11 * 60,
      (TripKind.train, TripQuota.tatkal, _) => 10 * 60,
      (TripKind.train, _, _) => 8 * 60,
    };

/// When a planned trip reminds unless changed: as booking opens, and for Tatkal
/// 10 minutes before, to be ready for it (owner, 1 Jan 2027).
int bookingRemindMinute(TripKind kind, {TripQuota? quota, TatkalClass? tatkalClass}) =>
    bookingOpensMinute(kind, quota: quota, tatkalClass: tatkalClass) - (quota == TripQuota.tatkal ? 10 : 0);

/// The only day Tatkal can be booked: the day before travel.
DateTime tatkalBookBy(DateTime travelDate) => DateTime(travelDate.year, travelDate.month, travelDate.day - 1);

/// The book-by day offered for a new planned trip: a week before travel,
/// but never before [today].
DateTime defaultBookBy(DateTime travelDate, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  final weekBefore = DateTime(travelDate.year, travelDate.month, travelDate.day - 7);
  if (weekBefore.isAfter(day)) return weekBefore;
  final travel = DateTime(travelDate.year, travelDate.month, travelDate.day);
  return travel.isBefore(day) ? travel : day;
}

/// A day as stored: yyyy-mm-dd.
String dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

/// The day [key] names, at local midnight.
DateTime dayFromKey(String key) {
  final [year, month, day] = key.split('-').map(int.parse).toList();
  return DateTime(year, month, day);
}
