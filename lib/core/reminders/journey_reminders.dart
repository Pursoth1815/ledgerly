import 'dart:async';

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../platform/journey_platform.dart';
import '../platform/platform_api.g.dart';
import '../travel/travel_engine.dart';
import '../travel/travel_types.dart';

part 'journey_reminders.g.dart';

final _log = Logger('core.journey_reminders');

/// How long before departure the reminder (with its countdown) and the
/// ticket come (proposal section 7, owner, 7 Dec 2026). Kotlin's
/// `JourneyKeeper` uses the same times.
const reminderBefore = Duration(hours: 2);
const ticketBefore = Duration(minutes: 15);

/// Without exact alarms both come this much earlier, so they are never late
/// (owner, 17 Nov 2026).
const notExactEarlier = Duration(minutes: 10);

/// When a ticket's two notifications come; null for a planned trip.
({DateTime reminder, DateTime ticket})? journeyTimes(Trip trip, {required bool exact}) {
  final departsAt = trip.departsAt;
  if (trip.planned || departsAt == null) return null;
  final early = exact ? Duration.zero : notExactEarlier;
  return (reminder: departsAt.subtract(reminderBefore + early), ticket: departsAt.subtract(ticketBefore + early));
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _time(int minute) => '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// What the two notifications of every saved ticket show (mockup T8). A
/// planned trip has none.
///
/// - The top line: "TRAIN 12653", or "BUS · TNSTC 700A".
/// - The route with the time, and the day with the class under it.
/// - For the ticket only: the coach and berth (or seat), and the PNR.
List<JourneyNotice> journeyNotices(List<Trip> trips) => [
  for (final trip in trips)
    if (!trip.planned && trip.departMinute != null) _notice(trip, trip.departMinute!),
];

JourneyNotice _notice(Trip trip, int minute) {
  final train = trip.kind == TripKind.train;
  final time = _time(minute);
  final kicker = train
      ? ['TRAIN', ?trip.number].join(' ')
      : [
          'BUS',
          if ([?trip.operator, ?trip.number].join(' ') case final name when name.isNotEmpty) name,
        ].join(' · ');
  final day = '${_weekdays[trip.date.weekday - 1]} ${trip.date.day} ${_months[trip.date.month - 1]}';
  final cells = train
      ? [
          if (trip.coach case final coach?) ('Coach', coach),
          if (trip.berth case final berth?) ('Berth', berth),
          if (trip.seat case final seat?) ('Seat', seat),
        ]
      : [if (trip.seat case final seat?) ('Seat', seat)];
  final notice = JourneyNotice(
    tripId: trip.id,
    train: train,
    date: dayKey(trip.date),
    departMinute: minute,
    departText: time,
    kicker: kicker,
    route: '${trip.from} → ${trip.to} · $time',
    detail: [day, if (train) ?trip.travelClass].join(' · '),
    cells: [for (final (label, value) in cells.take(2)) JourneyCell(label: label, value: value)],
    reference: switch (trip.reference) {
      final reference? => JourneyCell(label: train ? 'PNR' : 'Ticket', value: reference),
      null => null,
    },
    version: '',
  );
  // Everything shown, so it changes whenever that does and Kotlin draws it
  // again. Not a hash: Dart seeds those afresh on each start.
  notice.version = [
    '${notice.train}',
    notice.date,
    '${notice.departMinute}',
    notice.kicker,
    notice.route,
    notice.detail,
    for (final cell in notice.cells) ...[cell.label, cell.value],
    ?notice.reference?.label,
    ?notice.reference?.value,
  ].join('\u0001');
  return notice;
}

/// Keeps Kotlin's schedule the same as the saved tickets (ADR 0008): every
/// time the trips change, it sends them all. Kotlin works out the rest, and
/// keeps it while Loopd is closed.
class JourneyReminders {
  JourneyReminders(this._platform, this._travel);

  final JourneyPlatform _platform;
  final TravelEngine _travel;
  StreamSubscription<List<Trip>>? _watching;
  String? _sent;

  bool get isAvailable => _platform.isAvailable;

  /// Starts sending; again does nothing.
  void start() {
    if (!_platform.isAvailable || _watching != null) return;
    _watching = _travel.watchTrips().listen(
      (trips) => unawaited(_send(journeyNotices(trips))),
      onError: (Object error) => _log.warning('watch_failed type=${error.runtimeType}'),
    );
  }

  Future<void> _send(List<JourneyNotice> notices) async {
    // Nothing shown changed, such as a new arrival time: nothing to send.
    final key = [for (final notice in notices) '${notice.tripId}:${notice.version}'].join(',');
    if (key == _sent) return;
    _sent = key;
    try {
      await _platform.sync(notices);
    } on Object catch (error) {
      _sent = null;
      _log.warning('sync_failed type=${error.runtimeType}');
    }
  }

  Future<void> stop() async {
    await _watching?.cancel();
    _watching = null;
    _sent = null;
  }
}

@Riverpod(keepAlive: true)
JourneyReminders journeyReminders(Ref ref) {
  final reminders = JourneyReminders(ref.watch(journeyPlatformProvider), ref.watch(travelEngineProvider));
  ref.onDispose(reminders.stop);
  return reminders;
}
