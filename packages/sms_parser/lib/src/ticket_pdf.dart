/// A ticket read from the text of its PDF (Phase 11, part 1; mockups T10 to
/// T12). Only the layouts of the owner's own tickets are read: IRCTC's
/// Electronic Reservation Slip, the SETC and TNSTC e-ticket voucher, and the
/// AbhiBus and redBus tickets (19 Dec 2026). Nothing is guessed for other
/// layouts (Not Yet Verified for them): they return null.
library;

/// Train or bus.
enum TicketPdfKind { train, bus }

/// What a ticket PDF says. Only what it has is set.
class TicketFromPdf {
  const TicketFromPdf({
    required this.kind,
    required this.reference,
    this.date,
    this.departMinute,
    this.arriveMinute,
    this.number,
    this.operator,
    this.from,
    this.to,
    this.travelClass,
    this.coach,
    this.seat,
    this.berth,
    this.seatStatus,
    this.boardingPoint,
  });

  final TicketPdfKind kind;

  /// The PNR for a train; the ticket's number for a bus.
  final String reference;

  /// The day it leaves from where you board, at local midnight.
  final DateTime? date;

  /// Minutes after midnight.
  final int? departMinute;

  /// Minutes after midnight; it can be the next day.
  final int? arriveMinute;

  /// The train number, or the bus's route or service number.
  final String? number;

  /// The bus corporation or travels, such as SETC.
  final String? operator;

  /// Station codes for a train; the places as written for a bus.
  final String? from;
  final String? to;
  final String? travelClass;

  /// A train's coach, such as S7.
  final String? coach;

  /// The seat number: "41" on a train, "5LB" on a bus.
  final String? seat;

  /// A train's berth: LB, MB, UB, SL or SU (owner, 19 Dec 2026).
  final String? berth;

  /// A train passenger's status while there is no seat, such as WL 12.
  final String? seatStatus;

  /// Where a bus picks you up.
  final String? boardingPoint;

  @override
  bool operator ==(Object other) =>
      other is TicketFromPdf &&
      other.kind == kind &&
      other.reference == reference &&
      other.date == date &&
      other.departMinute == departMinute &&
      other.arriveMinute == arriveMinute &&
      other.number == number &&
      other.operator == operator &&
      other.from == from &&
      other.to == to &&
      other.travelClass == travelClass &&
      other.coach == coach &&
      other.seat == seat &&
      other.berth == berth &&
      other.seatStatus == seatStatus &&
      other.boardingPoint == boardingPoint;

  @override
  int get hashCode => Object.hash(
    kind,
    reference,
    date,
    departMinute,
    arriveMinute,
    number,
    operator,
    from,
    to,
    travelClass,
    coach,
    seat,
    berth,
    seatStatus,
    boardingPoint,
  );

  @override
  String toString() =>
      'TicketFromPdf(${kind.name} $reference $date $departMinute-$arriveMinute $number $operator '
      '$from-$to $travelClass $coach/$seat/$berth $seatStatus $boardingPoint)';
}

/// Reads [text], all the pages of a ticket PDF, or null when it is not a
/// ticket in a layout Loopd knows.
TicketFromPdf? parseTicketPdf(String text) {
  // PDF text can carry soft hyphens and the odd "￾" where a word broke.
  final clean = text.replaceAll(RegExp('[\u00AD\uFFFE]'), '').replaceAll('\r', '');
  final lines = [
    for (final line in clean.split('\n'))
      if (line.trim().replaceAll(RegExp(r'\s+'), ' ') case final kept when kept.isNotEmpty) kept,
  ];
  return _irctc(lines) ?? _busVoucher(lines) ?? _abhibus(lines) ?? _redbus(lines, clean);
}

// --- IRCTC: the Electronic Reservation Slip --------------------------------

final _ers = RegExp(r'Electronic Reservation Slip', caseSensitive: false);
final _code = RegExp(r'\(([A-Z]{2,5})\)');
final _departure = RegExp(r'Departure\*?\s+(\d{1,2}):(\d{2})\s+(\d{1,2})-([A-Za-z]{3,4})-(\d{4})');
final _arrival = RegExp(r'Arrival\*?\s+(\d{1,2}):(\d{2})');
final _pnrLine = RegExp(r'^(\d{10})\s+(\d{5})\s*/.*\(([0-9A-Z]{1,3})\)\s*$');
// A passenger's status: CNF/S7/41/LOWER, RAC/S7/41, WL/12, GNWL/30 and so on.
final _status = RegExp(
  r'\b(CNF|RAC|[A-Z]*WL|CAN)((?:/(?!(?:SIDE|LOWER|MIDDLE|UPPER|LB|MB|UB|SL|SU|WINDOW|WS)\b)[0-9A-Z]+)*)'
  r'(?:/(SIDE LOWER|SIDE UPPER|WINDOW SIDE|LOWER|MIDDLE|UPPER|LB|MB|UB|SL|SU|WS))?\b',
);

TicketFromPdf? _irctc(List<String> lines) {
  if (!lines.any(_ers.hasMatch)) return null;
  final train = _after(lines, (l) => l.startsWith('PNR') && l.contains('Train'), _pnrLine);
  if (train == null) return null;
  // "Booked from", "Boarding At" and "To": the station codes in brackets.
  // Where you board comes before the last one. Android reads "Booked From"
  // on some slips (owner's phone, 19 Dec 2026).
  final stations = _after(lines, (l) => l.toLowerCase().startsWith('booked from'), RegExp(r'\([A-Z]{2,5}\)'));
  final codes = stations == null ? const <String>[] : [for (final m in _code.allMatches(stations.input)) m[1]!];
  final times = lines.firstWhere((l) => l.contains('Departure'), orElse: () => '');
  final departure = _departure.firstMatch(times);
  final seat = _irctcSeat(lines);
  return TicketFromPdf(
    kind: TicketPdfKind.train,
    reference: train[1]!,
    number: train[2],
    travelClass: train[3],
    from: codes.length >= 2 ? codes[codes.length - 2] : null,
    to: codes.length >= 2 ? codes.last : null,
    date: departure == null ? null : _date(departure[3]!, departure[4]!, departure[5]!),
    departMinute: departure == null ? null : _minute(departure[1]!, departure[2]!),
    arriveMinute: switch (_arrival.firstMatch(times)) {
      final m? => _minute(m[1]!, m[2]!),
      null => null,
    },
    coach: seat?.$1,
    seat: seat?.$2,
    berth: seat?.$3,
    seatStatus: seat?.$4,
  );
}

/// The first passenger's coach, seat, berth and status, from the current
/// status: the last one on the line.
(String?, String?, String?, String?)? _irctcSeat(List<String> lines) {
  final at = lines.indexWhere((l) => l.contains('Booking Status'));
  if (at < 0) return null;
  for (final line in lines.skip(at + 1).take(3)) {
    if (!RegExp(r'^1\.?\s').hasMatch(line)) continue;
    // Android can read the current status as "CNF /S7/42/MIDDLE".
    final last = _status.allMatches(line.replaceAll(RegExp(r'\s*/\s*'), '/')).lastOrNull;
    if (last == null) return null;
    final parts = [
      for (final p in last[2]!.split('/'))
        if (p.isNotEmpty) p,
    ];
    final berth = _berths[last[3]];
    if (last[1] == 'CNF' || last[1] == 'RAC') {
      final coach = parts.isNotEmpty && RegExp(r'^[A-Z]{1,2}\d{1,2}$').hasMatch(parts.first) ? parts.first : null;
      final seat = coach != null && parts.length > 1 ? parts[1] : null;
      if (coach != null) return (coach, seat, berth, last[1] == 'RAC' ? 'RAC' : null);
    }
    return (null, null, null, [last[1]!, ...parts].join(' '));
  }
  return null;
}

const _berths = {
  'LOWER': 'LB',
  'MIDDLE': 'MB',
  'UPPER': 'UB',
  'SIDE LOWER': 'SL',
  'SIDE UPPER': 'SU',
  // A seater coach's window seat.
  'WINDOW SIDE': 'WS',
  'LB': 'LB',
  'MB': 'MB',
  'UB': 'UB',
  'SL': 'SL',
  'SU': 'SU',
  'WS': 'WS',
};

// --- SETC and TNSTC: the e-ticket voucher ------------------------------------

final _voucher = RegExp(r'E-Ticket\s*/\s*Reservation Voucher', caseSensitive: false);

TicketFromPdf? _busVoucher(List<String> read) {
  if (!read.any(_voucher.hasMatch)) return null;
  // Android breaks a place after its hyphen: "CHENNAI-KILAMBAKKAM-" ends a
  // line and "KCBT" starts the next (owner's phone, 19 Dec 2026).
  final lines = <String>[];
  for (final line in read) {
    if (lines.isNotEmpty && lines.last.endsWith('-')) {
      lines.last = '${lines.last}$line';
    } else {
      lines.add(line);
    }
  }
  String? field(String label, [String? next]) {
    final pattern = RegExp(
      '${RegExp.escape(label)}\\s*:\\s*(.+?)\\s*(?:${next == null ? r'$' : '${RegExp.escape(next)}\\s*:|\$'})',
    );
    for (final line in lines) {
      if (pattern.firstMatch(line) case final m?) {
        final value = m[1]!.trim();
        return value.isEmpty || value.toLowerCase() == 'null' ? null : value;
      }
    }
    return null;
  }

  final reference = field('PNR Number');
  if (reference == null) return null;
  // When the bus picks you up, else when the service starts.
  final pickup = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})\s+(\d{1,2}):(\d{2})')
      .firstMatch(field('Passenger Pickup Time') ?? '');
  final journey = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(field('Date of Journey', 'Route No') ?? '');
  final start = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(field('Service Start Time') ?? '');
  // Every seat on it: "7LB" or "7LB, 8LB".
  final seat = [
    for (final part in (field('Seat No/s') ?? '').toUpperCase().split(RegExp(r'[,\s]+')))
      if (RegExp(r'^[A-Z]{0,2}\d{1,2}[A-Z]{0,2}$').hasMatch(part)) part,
  ].join(', ');
  return TicketFromPdf(
    kind: TicketPdfKind.bus,
    reference: reference.split(' ').first,
    operator: field('Corporation', 'PNR Number'),
    number: field('Route No'),
    from: field('Passenger Start Point', 'Passenger End Point'),
    to: field('Passenger End Point'),
    boardingPoint: field('Passenger Pickup Point', 'Passenger Pickup Time'),
    travelClass: _voucherClass(lines),
    date: pickup != null
        ? _numericDate(pickup[1]!, pickup[2]!, pickup[3]!)
        : journey == null
        ? null
        : _numericDate(journey[1]!, journey[2]!, journey[3]!),
    departMinute: pickup != null
        ? _minute(pickup[4]!, pickup[5]!)
        : start == null
        ? null
        : _minute(start[1]!, start[2]!),
    seat: seat.isEmpty ? null : seat,
  );
}

/// "Class of Service : NON AC LOWER BERTH", which can wrap onto the next line.
String? _voucherClass(List<String> lines) {
  final at = lines.indexWhere((l) => l.contains('Class of Service'));
  if (at < 0) return null;
  var value = lines[at].split(RegExp(r'Class of Service\s*:')).last.trim();
  if (at + 1 < lines.length && !lines[at + 1].contains(':')) value = '$value ${lines[at + 1]}';
  return value.isEmpty ? null : value;
}

// --- AbhiBus -------------------------------------------------------------------

final _abhi = RegExp(r'AbhiBus Booking ID\s*:\s*([0-9A-Z]+)', caseSensitive: false);
final _dayMonthYear = RegExp(r'^(\d{1,2}) ([A-Za-z]{3,4}) (\d{4})(?: (\d{1,2}):(\d{2}))?$');
final _clock = RegExp(r'^(\d{1,2}):(\d{2})$');

TicketFromPdf? _abhibus(List<String> lines) {
  final id = lines.map(_abhi.firstMatch).nonNulls.firstOrNull;
  if (id == null) return null;
  final partner = lines.indexWhere((l) => l.startsWith('Bus Partner PNR'));
  final departure = lines.indexOf('Departure');
  final arrival = lines.indexOf('Arrival');
  DateTime? date;
  int? depart;
  if (departure >= 0) {
    for (final line in lines.skip(departure + 1).take(4)) {
      if (_dayMonthYear.firstMatch(line) case final m?) date ??= _date(m[1]!, m[2]!, m[3]!);
      if (_clock.firstMatch(line) case final m?) depart ??= _minute(m[1]!, m[2]!);
    }
  }
  int? arrive;
  if (arrival >= 0) {
    for (final line in lines.skip(arrival + 1).take(3)) {
      if (_dayMonthYear.firstMatch(line) case final m? when m[4] != null) arrive ??= _minute(m[4]!, m[5]!);
    }
  }
  final boarding = lines.indexWhere((l) => l.startsWith('Boarding Point'));
  final passengers = lines.indexWhere((l) => l.startsWith('Name') && l.endsWith('Seat No'));
  return TicketFromPdf(
    kind: TicketPdfKind.bus,
    reference: id[1]!,
    operator: partner >= 0 && partner + 1 < lines.length ? lines[partner + 1] : null,
    travelClass: partner >= 0 && partner + 2 < lines.length ? lines[partner + 2] : null,
    number: lines.map(RegExp(r'^Service #\s*(\S+)$').firstMatch).nonNulls.firstOrNull?[1],
    from: departure >= 0 && departure + 1 < lines.length ? lines[departure + 1] : null,
    to: arrival >= 0 && arrival + 1 < lines.length ? lines[arrival + 1] : null,
    date: date,
    departMinute: depart,
    arriveMinute: arrive,
    boardingPoint: boarding < 0 || arrival < 0 ? null : _joined(lines.sublist(boarding + 1, arrival)),
    seat: passengers >= 0 && passengers + 1 < lines.length ? lines[passengers + 1].split(' ').last : null,
  );
}

// --- redBus ----------------------------------------------------------------------

final _redbusMark = RegExp(r'\bredBus\b', caseSensitive: false);
final _redbusNumber = RegExp(r'Ticket Number\s*:\s*([0-9A-Z]+)', caseSensitive: false);
final _redbusRoute = RegExp(r'^(.+?)-(.+?) on [A-Za-z]+day\b');
final _slashDateTime = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4}),\s*(\d{1,2}):(\d{2})\s*([AP]M)$', caseSensitive: false);

TicketFromPdf? _redbus(List<String> lines, String text) {
  if (!_redbusMark.hasMatch(text)) return null;
  final number = lines.map(_redbusNumber.firstMatch).nonNulls.firstOrNull;
  if (number == null) return null;
  final route = lines.map(_redbusRoute.firstMatch).nonNulls.firstOrNull;
  final journey = _slashAfter(lines, 'Journey Date and Time');
  final dropping = _slashAfter(lines, 'DROPPING DATE & TIME');
  // The boarding place comes after the price, on the line after the city.
  final price = lines.indexOf('Ticket Price');
  String? boarding;
  if (price >= 0 && price + 2 < lines.length) {
    boarding = lines[price + 2];
    if (price + 3 < lines.length && lines[price + 3].startsWith('Land Mark ')) {
      boarding = '$boarding, ${lines[price + 3].substring('Land Mark '.length)}';
    }
  }
  final passenger = lines.indexWhere((l) => RegExp(r'^\d{1,3}\s*Yrs,', caseSensitive: false).hasMatch(l));
  return TicketFromPdf(
    kind: TicketPdfKind.bus,
    reference: number[1]!,
    operator: lines.first,
    travelClass: lines.length > 1 ? lines[1] : null,
    from: route?[1]?.trim(),
    to: route?[2]?.trim(),
    date: journey == null ? null : _numericDate(journey[1]!, journey[2]!, journey[3]!),
    departMinute: journey == null ? null : _twelveHour(journey[4]!, journey[5]!, journey[6]!),
    arriveMinute: dropping == null ? null : _twelveHour(dropping[4]!, dropping[5]!, dropping[6]!),
    boardingPoint: boarding,
    seat: passenger >= 0 && passenger + 1 < lines.length ? lines[passenger + 1].toUpperCase() : null,
  );
}

RegExpMatch? _slashAfter(List<String> lines, String label) {
  final at = lines.indexWhere((l) => l.toUpperCase().startsWith(label.toUpperCase()));
  if (at < 0 || at + 1 >= lines.length) return null;
  return _slashDateTime.firstMatch(lines[at + 1]);
}

// --- Shared ----------------------------------------------------------------------

/// The first line after the one [label] picks that [pattern] matches.
RegExpMatch? _after(List<String> lines, bool Function(String) label, RegExp pattern) {
  final at = lines.indexWhere(label);
  if (at < 0) return null;
  for (final line in lines.skip(at + 1).take(2)) {
    if (pattern.firstMatch(line) case final m?) return m;
  }
  return null;
}

/// Lines of one address joined into one, without a trailing comma.
String? _joined(List<String> lines) {
  final text = lines.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim().replaceAll(RegExp(r'[,.\s]+$'), '');
  return text.isEmpty ? null : text;
}

const _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'sept': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

DateTime? _date(String day, String month, String year) {
  final m = _months[month.toLowerCase()];
  return m == null ? null : _valid(int.parse(year), m, int.parse(day));
}

DateTime? _numericDate(String day, String month, String year) =>
    _valid(int.parse(year), int.parse(month), int.parse(day));

DateTime? _valid(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final at = DateTime(y, m, d);
  return at.month == m ? at : null;
}

int? _minute(String hour, String minute) {
  final h = int.parse(hour);
  final m = int.parse(minute);
  return h > 23 || m > 59 ? null : h * 60 + m;
}

int? _twelveHour(String hour, String minute, String half) {
  final h = int.parse(hour);
  if (h < 1 || h > 12) return null;
  final pm = half.toUpperCase() == 'PM';
  return _minute('${h % 12 + (pm ? 12 : 0)}', minute);
}
