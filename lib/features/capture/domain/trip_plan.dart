import 'package:command_parser/command_parser.dart';

import '../../../core/travel/travel_types.dart';

/// A spoken or typed trip to book as the planned trip it saves: when to book
/// and the reminder are the trip form's own (owner, 1 Jan 2027). Without a day,
/// today stands in until one is said or picked.
TripInput tripPlan(TripCommand trip, {required DateTime now}) {
  final kind = trip.bus ? TripKind.bus : TripKind.train;
  final quota = switch (trip) {
    TripCommand(bus: true) => null,
    TripCommand(tatkal: true) => TripQuota.tatkal,
    _ => TripQuota.general,
  };
  final tatkalClass = quota == TripQuota.tatkal ? (trip.ac ? TatkalClass.ac : TatkalClass.nonAc) : null;
  final today = DateTime(now.year, now.month, now.day);
  final date = trip.day ?? today;
  final opens = bookingOpensMinute(kind, quota: quota, tatkalClass: tatkalClass);
  var bookBy = quota == TripQuota.tatkal ? tatkalBookBy(date) : defaultBookBy(date, now);
  // Today's reminder would be too late: tomorrow's, when that is not after the
  // trip. Tatkal has only its one day.
  final late = now.hour * 60 + now.minute >= opens;
  if (quota != TripQuota.tatkal && bookBy == today && late && date.isAfter(today)) {
    bookBy = DateTime(today.year, today.month, today.day + 1);
  }
  String place(String? name) => kind == TripKind.train ? (name ?? '').toUpperCase() : name ?? '';
  return TripInput(
    kind: kind,
    planned: true,
    from: place(trip.from),
    to: place(trip.to),
    date: date,
    bookBy: bookBy,
    quota: quota,
    tatkalClass: tatkalClass,
    remindMinute: bookingRemindMinute(kind, quota: quota, tatkalClass: tatkalClass),
  );
}

/// "Tatkal · Non-AC", "Train · General" or "Bus".
String tripPlanName(TripInput plan) => switch (plan) {
  TripInput(quota: TripQuota.tatkal, :final tatkalClass) =>
    'Tatkal · ${tatkalClass == TatkalClass.ac ? 'AC' : 'Non-AC'}',
  TripInput(kind: TripKind.bus) => 'Bus',
  _ => 'Train · General',
};
