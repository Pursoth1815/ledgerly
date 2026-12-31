/// The seat plans of TNSTC's and SETC's buses, typed in from their booking
/// site (owner's screenshots, 1 Jan 2027), and which one a ticket is for.
library;

/// One deck of a bus from above. Each row is front to back: its left side,
/// where the door is, then its right side behind the driver. Seats go from
/// the left window to the right one. "UB" and "LB" are berths; a lower berth
/// is as long as two rows of seats. "-" is a gap.
enum BusPlan {
  ultraDeluxe('$_pairs/41 40|39 38 37'),
  ac('$_pairs/40 39|38 37'),
  volvo('$_pairs/40 39|38 37/41 42|43 44/46 45|/47 48 49|50 51'),
  deluxe32(
    '1 2|3 4 5/|6 7 8/9 10|11 12 13/14 15|16 17 18/19 20|21 22 23/24 25|26 27 28/29 30|31 32 33/34 35|36 37 38/'
    '39 40|41 42 43/|44 45 46/47 48 49|50 51 52',
  ),
  sleeperSeater('1|2 3/6|5 4/7|8 9/12|11 10/13|14 15/18|17 16/19|20 21/24|23 22/25|26 27/31 30|29 28', decks: true),
  lowerBerthSeater('1LB|1 2/|4 3/2LB|5 6/|8 7/3LB|9 10/|12 11/4LB|13 14/|16 15/5LB|17 18/- 21|20 19', decks: true),
  upperDeck('1UB|2UB 3UB/4UB|5UB 6UB/7UB|8UB 9UB/10UB|11UB 12UB/13UB|14UB 15UB', decks: true);

  const BusPlan(this._text, {this.decks = false});

  static const _pairs =
      '1 2|3 4/8 7|6 5/9 10|11 12/16 15|14 13/17 18|19 20/24 23|22 21/25 26|27 28/32 31|30 29/33 34|35 36';

  final String _text;

  /// It has berths above.
  final bool decks;

  List<(List<String>, List<String>)> get rows => [
    for (final row in _text.split('/'))
      if (row.split('|') case [final left, final right]) (_seats(left), _seats(right)),
  ];

  static List<String> _seats(String side) => side.isEmpty ? const [] : side.split(' ');
}

/// The seats on a ticket: "7LB, 8LB" is two.
List<String> busSeats(String? seat) => [
  for (final part in (seat ?? '').toUpperCase().split(RegExp(r'[,\s]+')))
    if (part.isNotEmpty) part,
];

/// The plan [seats] are on in a bus of this class of service, or null when
/// it is not known: a class with no plan, or a seat the plan doesn't have.
BusPlan? busPlan(String? travelClass, List<String> seats) {
  if (travelClass == null || seats.isEmpty) return null;
  final name = travelClass.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]+'), ' ').trim();
  final upper = seats.every((seat) => seat.endsWith('UB'));
  final plan = switch (name) {
    _ when name.contains('VOLVO') => BusPlan.volvo,
    _ when name.contains('LOWER BERTH SEATER') => upper ? BusPlan.upperDeck : BusPlan.lowerBerthSeater,
    _ when name.contains('SLEEPER SEATER') => upper ? BusPlan.upperDeck : BusPlan.sleeperSeater,
    _ when name.contains('ULTRA DELUXE') => BusPlan.ultraDeluxe,
    _ when RegExp(r'DELUXE.*3 ?X ?2').hasMatch(name) => BusPlan.deluxe32,
    'AC' || 'A C' => BusPlan.ac,
    _ => null,
  };
  if (plan == null) return null;
  final known = {
    for (final (left, right) in plan.rows) ...[...left, ...right],
  };
  return seats.every(known.contains) ? plan : null;
}

/// Where [seat] is, in words: "Right side, aisle" and "4th row from the
/// front".
(String, String) busSeatPlace(BusPlan plan, String seat) {
  final rows = plan.rows;
  final row = rows.indexWhere((row) => row.$1.contains(seat) || row.$2.contains(seat));
  final (left, right) = rows[row];
  final onLeft = left.contains(seat);
  final side = onLeft ? left : right;
  final berth = seat.endsWith('B');
  // Rows without a seat on this side, as beside a door, are not counted.
  final at = rows.take(row + 1).where((row) {
    final cells = onLeft ? row.$1 : row.$2;
    return berth ? cells.any((cell) => cell.endsWith('B')) : cells.any((cell) => cell != '-' && !cell.endsWith('B'));
  }).length;
  final back = !berth && row == rows.length - 1;
  final index = side.indexOf(seat);
  final spot = index == (onLeft ? 0 : side.length - 1)
      ? 'window'
      : !back && index == (onLeft ? side.length - 1 : 0)
      ? 'aisle'
      : 'middle';
  final where = onLeft ? 'left side' : 'right side';
  final deck = plan == BusPlan.upperDeck ? 'Upper deck' : 'Lower deck';
  return (
    plan.decks ? '$deck, $where' : '${where[0].toUpperCase()}${where.substring(1)}, $spot',
    back ? 'Back row' : '${_nth(at)} ${berth ? 'berth' : 'row'} from the front',
  );
}

String _nth(int n) => switch (n) {
  1 => '1st',
  2 => '2nd',
  3 => '3rd',
  _ => '${n}th',
};

/// The front of a bus: one tall window, two decks of glass, or Volvo's.
enum BusFront {
  seater,
  sleeper,
  volvo;

  factory BusFront.of(String? travelClass) {
    final name = (travelClass ?? '').toUpperCase();
    if (name.contains('VOLVO')) return volvo;
    final berths = name.replaceAll(RegExp(r'SEMI[\s-]*SLEEPER'), '');
    return berths.contains('SLEEPER') || berths.contains('BERTH') ? sleeper : seater;
  }
}

/// A class of service as it reads best: "Non AC lower berth seater" for the
/// voucher's capitals; any other as printed.
String busClassText(String travelClass) {
  if (travelClass != travelClass.toUpperCase()) return travelClass;
  final lower = travelClass
      .toLowerCase()
      .replaceAllMapped(RegExp(r'\b(ac|a/c)\b'), (m) => m[0]!.toUpperCase())
      .replaceFirst('volvo', 'Volvo');
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}

/// The town, and the stop after it: TNSTC writes "CHENNAI-KILAMBAKKAM-KCBT".
(String, String?) busTown(String place) {
  final cut = place.indexOf('-');
  if (cut <= 0 || cut == place.length - 1) return (place, null);
  return (place.substring(0, cut).trim(), place.substring(cut + 1).trim());
}
