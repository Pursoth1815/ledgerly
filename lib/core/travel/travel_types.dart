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
    this.number,
    this.operator,
    this.travelClass,
    this.coach,
    this.seat,
    this.reference,
    this.bookBy,
    this.quota,
    this.tatkalClass,
    this.remindMinute,
  });

  final TripKind kind;
  final bool planned;
  final String from;
  final String to;

  /// The day it leaves; only the date counts.
  final DateTime date;

  /// Minutes after midnight.
  final int? departMinute;

  /// The train number, or the bus route.
  final String? number;
  final String? operator;
  final String? travelClass;
  final String? coach;

  /// The berth or the seat.
  final String? seat;

  /// The PNR, or the bus ticket reference.
  final String? reference;
  final DateTime? bookBy;
  final TripQuota? quota;
  final TatkalClass? tatkalClass;

  /// Minutes after midnight.
  final int? remindMinute;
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
    super.number,
    super.operator,
    super.travelClass,
    super.coach,
    super.seat,
    super.reference,
    super.bookBy,
    super.quota,
    super.tatkalClass,
    super.remindMinute,
  });

  final String id;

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
  /// of the Travel list.
  DateTime get sortTime => departsAt ?? date;
}

/// The Travel list's two parts: what is still to come, soonest first, and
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
