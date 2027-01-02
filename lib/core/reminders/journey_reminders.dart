import 'dart:async';

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../platform/journey_platform.dart';
import '../platform/platform_api.g.dart';
import '../shows/show_types.dart';
import '../shows/shows_engine.dart';
import '../travel/travel_engine.dart';
import '../travel/travel_types.dart';

part 'journey_reminders.g.dart';

final _log = Logger('core.journey_reminders');

/// How long before departure the ticket comes (proposal section 7). It is
/// the only journey notification: the reminder with a countdown 2 hours
/// before was removed (owner, 12 Dec 2026). Kotlin's `JourneyRecord` uses the
/// same time, and 30 minutes for a show (owner, 28 Dec 2026).
const ticketBefore = Duration(minutes: 15);

/// Without exact alarms it comes this much earlier, so it is never late
/// (owner, 17 Nov 2026).
const notExactEarlier = Duration(minutes: 10);

/// When a ticket's notification comes; null for a planned trip.
DateTime? ticketTime(Trip trip, {required bool exact}) {
  final departsAt = trip.departsAt;
  if (trip.planned || departsAt == null) return null;
  return departsAt.subtract(ticketBefore + (exact ? Duration.zero : notExactEarlier));
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _time(int minute) => '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// "8:00 am", as the trip sheet's Remind me at says it.
String _clock(int minute) {
  final hour = minute ~/ 60;
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  return '$twelve:${(minute % 60).toString().padLeft(2, '0')} ${hour < 12 ? 'am' : 'pm'}';
}

String _day(DateTime date) => '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}';

/// What the notification of every saved ticket shows (mockup T8). A planned
/// trip has none.
///
/// - The top line: "TRAIN 12653", or "BUS · TNSTC 700A".
/// - The route with the time, and the day with the class under it.
/// - For the ticket only: the coach and seat (or berth), and the PNR.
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
  final day = _day(trip.date);
  final cells = train
      ? [
          if (trip.coach case final coach?) ('Coach', coach),
          if (trip.seat case final seat?) ('Seat', seat),
          if (trip.berth case final berth?) ('Berth', berth),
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
    // Call conductor, once the travel-day SMS has come (T8).
    conductor: train ? null : trip.extras.conductorPhone,
    version: '',
  );
  return _versioned(notice);
}

/// The notification of every saved show (mockup 29p): "BOOKMYSHOW", the movie
/// with the time, the cinema, then the screen, seats and class.
List<JourneyNotice> showNotices(List<ShowTicket> shows) => [
  for (final show in shows)
    _versioned(
      JourneyNotice(
        tripId: show.id,
        train: false,
        show: show.app.name,
        date: dayKey(show.day),
        departMinute: show.startMinute,
        departText: _time(show.startMinute),
        kicker: show.app == ShowApp.bookMyShow ? 'BOOKMYSHOW' : 'DISTRICT',
        route: '${show.title} · ${_time(show.startMinute)}',
        detail: show.place,
        cells: [
          if (show.screenNumber case final screen?) JourneyCell(label: 'Screen', value: screen),
          // Three seats don't fit the cell; the ticket has them all.
          if (show.seats case [final first, ...final more])
            JourneyCell(
              label: more.isEmpty ? 'Seat' : 'Seats',
              value: more.length > 1 ? '$first +${more.length}' : show.seats.join(', '),
            ),
          if (show.seatClass case final seatClass?) JourneyCell(label: 'Class', value: seatClass),
        ],
        version: '',
      ),
    ),
];

/// Everything shown, so it changes whenever that does and Kotlin draws it
/// again. Not a hash: Dart seeds those afresh on each start.
JourneyNotice _versioned(JourneyNotice notice) {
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
    ?notice.conductor,
    ?notice.show,
  ].join('\u0001');
  return notice;
}

/// The Book by reminder of every planned trip (mockup T9): on its Book by
/// day, at its Remind me at time.
///
/// - "Book today" under "PLANNED TRAIN · NO TICKET YET", or for Tatkal at the
///   time it opens, "Book now" under "TATKAL NON-AC · OPENS NOW"; shortly
///   before, "Opens 11:00 am".
/// - The route, then the travel day, the booking (a train) and when booking
///   opens.
List<BookByNotice> bookByNotices(List<Trip> trips) => [
  for (final trip in trips)
    if (trip.planned && trip.bookBy != null && trip.remindMinute != null)
      _bookBy(trip, trip.bookBy!, trip.remindMinute!),
];

BookByNotice _bookBy(Trip trip, DateTime bookBy, int minute) {
  final train = trip.kind == TripKind.train;
  final tatkal = train && trip.quota == TripQuota.tatkal;
  final opens = bookingOpensMinute(trip.kind, quota: trip.quota, tatkalClass: trip.tatkalClass);
  // Tatkal opens for one hour's rush: at that time it is "now".
  final opensNow = tatkal && minute == opens;
  final soon = tatkal && minute < opens && opens - minute <= 30;
  final what = train ? 'train' : 'bus';
  final about = [
    switch ((trip.from, trip.to)) {
      ('', '') => '',
      ('', final to) => 'To $to',
      (final from, '') => 'From $from',
      (final from, final to) => '$from to $to',
    },
    if (tatkal) trip.tatkalClass == TatkalClass.nonAc ? 'Non-AC' : 'AC',
  ].where((part) => part.isNotEmpty).join(', ');
  final notice = BookByNotice(
    tripId: trip.id,
    train: train,
    date: dayKey(bookBy),
    minute: minute,
    title:
        'Book your $what${trip.to.isEmpty ? '' : ' to ${trip.to}'} ${opensNow
            ? 'now'
            : soon
            ? 'at ${_clock(opens)}'
            : 'today'}',
    kicker: tatkal
        ? 'TATKAL ${trip.tatkalClass == TatkalClass.nonAc ? 'NON-AC' : 'AC'} · ${opensNow ? 'OPENS NOW' : 'NO TICKET YET'}'
        : 'PLANNED ${what.toUpperCase()} · NO TICKET YET',
    // The time, not "in 10 minutes": it stays true while it is on the screen.
    headline: opensNow
        ? 'Book now'
        : soon
        ? 'Opens ${_clock(opens)}'
        : 'Book today',
    route: trip.route,
    cells: [
      JourneyCell(label: 'Travel', value: _day(trip.date)),
      if (train) JourneyCell(label: 'Booking', value: tatkal ? 'Tatkal' : 'General'),
      JourneyCell(label: 'Opens', value: _clock(opens)),
    ],
    opens: opens,
    ask: 'Book your ${trip.ticketName} ticket',
    about: about.isEmpty ? null : about,
    version: '',
  );
  notice.version = [
    '${notice.train}',
    notice.date,
    '${notice.minute}',
    notice.title,
    notice.kicker,
    notice.headline,
    notice.route,
    for (final cell in notice.cells) ...[cell.label, cell.value],
    notice.ask,
    ?notice.about,
  ].join('\u0001');
  return notice;
}

/// Keeps Kotlin's schedule the same as the saved tickets, shows and planned
/// trips (ADR 0008): every time one changes, it sends them all. Kotlin works
/// out the rest, and keeps it while Loopd is closed.
class JourneyReminders {
  JourneyReminders(this._platform, this._travel, this._shows);

  final JourneyPlatform _platform;
  final TravelEngine _travel;
  final ShowsEngine _shows;
  StreamSubscription<List<Trip>>? _watching;
  StreamSubscription<List<ShowTicket>>? _watchingShows;
  List<JourneyNotice>? _trips;
  List<JourneyNotice>? _showing;
  String? _sent;
  String? _sentBookBy;

  bool get isAvailable => _platform.isAvailable;

  /// Starts sending; again does nothing.
  void start() {
    if (!_platform.isAvailable || _watching != null) return;
    _watching = _travel.watchTrips().listen((trips) {
      _trips = journeyNotices(trips);
      _sendAll();
      unawaited(_sendBookBy(bookByNotices(trips)));
    }, onError: (Object error) => _log.warning('watch_failed type=${error.runtimeType}'));
    _watchingShows = _shows.watchSaved().listen((shows) {
      _showing = showNotices(shows);
      _sendAll();
    }, onError: (Object error) => _log.warning('watch_shows_failed type=${error.runtimeType}'));
  }

  /// Both in one list, once both are known: Kotlin takes one left out as
  /// deleted.
  void _sendAll() {
    if ((_trips, _showing) case (final trips?, final shows?)) unawaited(_send([...trips, ...shows]));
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

  Future<void> _sendBookBy(List<BookByNotice> notices) async {
    final key = [for (final notice in notices) '${notice.tripId}:${notice.version}'].join(',');
    if (key == _sentBookBy) return;
    _sentBookBy = key;
    try {
      await _platform.syncBookBy(notices);
    } on Object catch (error) {
      _sentBookBy = null;
      _log.warning('book_by_sync_failed type=${error.runtimeType}');
    }
  }

  Future<void> stop() async {
    await _watching?.cancel();
    await _watchingShows?.cancel();
    _watching = null;
    _watchingShows = null;
    _trips = null;
    _showing = null;
    _sent = null;
    _sentBookBy = null;
  }
}

@Riverpod(keepAlive: true)
JourneyReminders journeyReminders(Ref ref) {
  final reminders = JourneyReminders(
    ref.watch(journeyPlatformProvider),
    ref.watch(travelEngineProvider),
    ref.watch(showsEngineProvider),
  );
  ref.onDispose(reminders.stop);
  return reminders;
}
