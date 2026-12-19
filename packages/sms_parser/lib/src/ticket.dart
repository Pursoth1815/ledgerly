import 'sender.dart';

/// Which ticket message it is (proposal section 7).
enum TicketSmsKind {
  /// The railway's ticket message: PNR, train, day, time, stations, class,
  /// coach and berth. It comes at booking, and again when the chart is
  /// prepared.
  train,

  /// The bus operator's journey-day message: the ticket's reference, the
  /// bus number, the conductor's phone, the route and the platform. It has
  /// no times and no places (owner's TNSTC message, 30 Nov 2026).
  busTravelDay,

  /// The bus operator's booking message: the PNR, the places, the day, the
  /// time, the seat and the class. It has no bus number or conductor yet:
  /// those come in the journey-day message (owner's TNSTC booking, 9 Dec
  /// 2026).
  busBooking,
}

/// One passenger's place: a coach and seat, such as S7 and 80, or only a
/// status, such as `WL 12` or `RAC 5`, until it is confirmed. A bus has
/// only a seat, such as 5LB. The SMS never says the berth (LB, MB, UB, SL or
/// SU): the number is the seat (owner, 19 Dec 2026).
class TrainSeat {
  const TrainSeat({this.coach, this.seat, this.berth, this.status});

  final String? coach;

  /// The seat number: 80 on a train, 5LB on a bus.
  final String? seat;

  /// A train's berth, LB, MB, UB, SL or SU, when the message says it.
  final String? berth;

  /// The status as written, when there is no coach and berth yet.
  final String? status;

  @override
  bool operator ==(Object other) =>
      other is TrainSeat &&
      other.coach == coach &&
      other.seat == seat &&
      other.berth == berth &&
      other.status == status;

  @override
  int get hashCode => Object.hash(coach, seat, berth, status);

  @override
  String toString() => status ?? [?coach, ?seat, ?berth].join(',');
}

/// What a ticket SMS says. Only what the message has is set.
class ParsedTicket {
  const ParsedTicket({
    required this.kind,
    required this.reference,
    this.senderCode,
    this.date,
    this.departMinute,
    this.trainNumber,
    this.from,
    this.to,
    this.travelClass,
    this.seats = const [],
    this.boardingFrom,
    this.chartPrepared,
    this.vehicle,
    this.conductorPhone,
    this.route,
    this.platform,
  });

  final TicketSmsKind kind;

  /// The six-letter sender code, such as `IRSMSA`; null for a pasted one.
  final String? senderCode;

  /// The PNR, or the bus ticket's reference: what joins a later message to
  /// the ticket it is about.
  final String reference;

  /// The day of the journey, at local midnight.
  final DateTime? date;

  /// When it leaves, in minutes after midnight.
  final int? departMinute;

  final String? trainNumber;

  /// Station codes for a train; the places as written for a bus. In capitals.
  final String? from;
  final String? to;
  final String? travelClass;

  /// Each passenger's place, in order: P1 first.
  final List<TrainSeat> seats;

  /// "Boarding allowed from MAS only": the station it names.
  final String? boardingFrom;

  /// True after "Chart Prepared"; null when the message does not say.
  final bool? chartPrepared;

  /// The bus's number plate, such as TN00AA0000.
  final String? vehicle;

  /// The conductor's phone number, digits only.
  final String? conductorPhone;

  /// The bus route number, such as 700A.
  final String? route;

  /// The platform, when the message gives one.
  final String? platform;

  @override
  String toString() => 'ParsedTicket(${kind.name} train=$trainNumber $from-$to seats=$seats)';
}

/// Reads a ticket SMS from the railway or a bus operator, or null for
/// anything else. Only the formats seen in the owner's messages are read
/// (IRCTC's ticket and TNSTC's journey-day message, 30 Nov 2026): nothing is
/// guessed for other wordings (Not Yet Verified for them). TNSTC's booking
/// message was added on 9 Dec 2026.
ParsedTicket? parseTicketSms({required String address, required String body}) {
  if (isPromotional(address)) return null;
  final code = senderCode(address);
  if (code == null) return null;
  return _read(code, body);
}

/// Reads a ticket message the owner pasted or shared. Its sender is not known.
ParsedTicket? parsePastedTicket(String body) => _read(null, body);

ParsedTicket? _read(String? code, String body) => _train(code, body) ?? _bus(code, body);

final _pnr = RegExp(r'\bPNR\s*[-:]\s*(\d{10})\b', caseSensitive: false);
final _trainNo = RegExp(r'\bTrn\s*[:.-]\s*(\d{5})\b', caseSensitive: false);
final _trainDate = RegExp(r'\bDt\s*[:.-]\s*(\d{1,2})-(\d{1,2})-(\d{2}|\d{4})\b', caseSensitive: false);
final _depTime = RegExp(r'\bDep\.?\s*Time\s*[-:]\s*(\d{1,2}):(\d{2})', caseSensitive: false);
final _stations = RegExp(r'\bFrm\s+([A-Z]{2,5})\s+to\s+([A-Z]{2,5})\b', caseSensitive: false);
final _class = RegExp(r'\bCls\s*[:.-]\s*([0-9A-Z]{2})\b', caseSensitive: false);
// One passenger, up to the next one, the end of the line, or the next part
// of the message when it came on one line.
final _passenger = RegExp(
  r'\bP(\d{1,2})\s*-\s*([^\n]+?)\s*(?=\bP\d{1,2}\s*-|\b(?:Boarding|Chart|Url|Download|For)\b|\n|$)',
  caseSensitive: false,
);
final _coachBerth = RegExp(r'^([A-Z]{1,2}\d{1,2})\s*,\s*(\d{1,3})\b', caseSensitive: false);
final _boarding = RegExp(r'\bBoarding allowed from\s+([A-Z]{2,5})\b', caseSensitive: false);
final _chartNot = RegExp(r'\bChart\s+not\s+prepared\b', caseSensitive: false);
final _chart = RegExp(r'\bChart\s+prepared\b', caseSensitive: false);

/// The railway's ticket message: it needs the PNR and the train number.
ParsedTicket? _train(String? code, String body) {
  final pnr = _pnr.firstMatch(body);
  final train = _trainNo.firstMatch(body);
  if (pnr == null || train == null) return null;
  final stations = _stations.firstMatch(body);
  return ParsedTicket(
    kind: TicketSmsKind.train,
    senderCode: code,
    reference: pnr[1]!,
    trainNumber: train[1],
    date: switch (_trainDate.firstMatch(body)) {
      final m? => _day(m[1]!, m[2]!, m[3]!),
      null => null,
    },
    departMinute: switch (_depTime.firstMatch(body)) {
      final m? => _minute(m[1]!, m[2]!),
      null => null,
    },
    from: stations?[1]?.toUpperCase(),
    to: stations?[2]?.toUpperCase(),
    travelClass: _class.firstMatch(body)?[1]?.toUpperCase(),
    seats: [
      for (final m in _passenger.allMatches(body))
        if (_coachBerth.firstMatch(m[2]!.trim()) case final seat?)
          TrainSeat(coach: seat[1]!.toUpperCase(), seat: seat[2])
        else
          TrainSeat(status: m[2]!.trim().replaceAll(RegExp(r'\s+'), ' ')),
    ],
    boardingFrom: _boarding.firstMatch(body)?[1]?.toUpperCase(),
    chartPrepared: _chartNot.hasMatch(body) ? false : (_chart.hasMatch(body) ? true : null),
  );
}

final _tnstc = RegExp(r'\bTNSTC\b', caseSensitive: false);
// "PNR:T00000007" in the journey-day message, "PNR NO.:T00000007" in the
// booking one.
final _busPnr = RegExp(r'\bPNR\s*(?:NO\.?\s*)?:\s*([A-Z]\d{6,12})\b', caseSensitive: false);
final _doj = RegExp(r'\bDOJ\s*:\s*(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})\b', caseSensitive: false);
final _conductor = RegExp(r'\bConductor\s+Mobile\s+No\s*:\s*(\+?\d[\d ]{8,13}\d)', caseSensitive: false);
final _vehicle = RegExp(r'\bVehicle\s+No\s*:\s*([A-Z]{2}\s?\d{1,2}\s?[A-Z]{0,3}\s?\d{1,4})\b', caseSensitive: false);
final _route = RegExp(r'\bRoute\s+No\s*:\s*([0-9A-Z]{1,8})\b', caseSensitive: false);
final _platform = RegExp(r'\bPlatform\s+No\s*:\s*([0-9A-Z]{1,4})\b', caseSensitive: false);
final _journeyDate = RegExp(r'\bJourney\s+Date\s*:\s*(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})\b', caseSensitive: false);
final _busTime = RegExp(r'\bTime\s*:\s*(\d{1,2}):(\d{2})\b', caseSensitive: false);
final _busPlaces = RegExp(r'\bFrom\s*:\s*([^,:]+?)\s+To\b\s*:?\s*([^,:]+?)\s*,', caseSensitive: false);
final _busSeat = RegExp(r'\bSeat\s+No\.?\s*:\s*([0-9A-Z]{1,6})\b', caseSensitive: false);
final _busClass = RegExp(r'\bClass\s*:\s*([^,.\n]+?)\s*[,.\n]', caseSensitive: false);

/// A bus operator's message. The journey-day one needs the operator's name,
/// the PNR and the conductor's phone; the booking one needs the operator's
/// name, the PNR, the journey date and the places.
ParsedTicket? _bus(String? code, String body) {
  if (!_tnstc.hasMatch(body)) return null;
  final pnr = _busPnr.firstMatch(body);
  if (pnr == null) return null;
  final reference = pnr[1]!.toUpperCase();
  final conductor = _conductor.firstMatch(body);
  if (conductor != null) {
    return ParsedTicket(
      kind: TicketSmsKind.busTravelDay,
      senderCode: code,
      reference: reference,
      date: switch (_doj.firstMatch(body)) {
        final m? => _day(m[1]!, m[2]!, m[3]!),
        null => null,
      },
      conductorPhone: conductor[1]!.replaceAll(RegExp(r'\D'), ''),
      vehicle: _vehicle.firstMatch(body)?[1]?.replaceAll(' ', '').toUpperCase(),
      route: _route.firstMatch(body)?[1]?.toUpperCase(),
      platform: _platform.firstMatch(body)?[1]?.toUpperCase(),
    );
  }
  final date = _journeyDate.firstMatch(body);
  final places = _busPlaces.firstMatch(body);
  if (date == null || places == null) return null;
  final seat = _busSeat.firstMatch(body)?[1]?.toUpperCase();
  return ParsedTicket(
    kind: TicketSmsKind.busBooking,
    senderCode: code,
    reference: reference,
    date: _day(date[1]!, date[2]!, date[3]!),
    departMinute: switch (_busTime.firstMatch(body)) {
      final m? => _minute(m[1]!, m[2]!),
      null => null,
    },
    from: _place(places[1]!),
    to: _place(places[2]!),
    travelClass: switch (_busClass.firstMatch(body)) {
      final m? => _place(m[1]!),
      null => null,
    },
    seats: [if (seat != null) TrainSeat(seat: seat)],
  );
}

/// A place or class as the message wrote it, on one line, in capitals.
String _place(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();

DateTime? _day(String day, String month, String year) {
  // A two-digit year is this century's.
  final y = int.parse(year.length == 2 ? '20$year' : year);
  final m = int.parse(month);
  final d = int.parse(day);
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final at = DateTime(y, m, d);
  return at.month == m ? at : null;
}

int? _minute(String hour, String minute) {
  final h = int.parse(hour);
  final m = int.parse(minute);
  return h > 23 || m > 59 ? null : h * 60 + m;
}
