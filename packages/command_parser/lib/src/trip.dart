part of 'parse.dart';

// "Tatkal ticket podanum naalaiku", "book a train from Chennai to Madurai on
// friday" (owner, 1 Jan 2027): a trip to book. Loopd plans it and reminds; the
// owner books it. For Tatkal the day said is the one to book on, and the travel
// is the day after.

/// Towns as they are said, by how they start, as Tamil adds endings:
/// "சேலத்துக்கு". Any other place is written by its sound.
const _towns = {
  'சென்னை': 'Chennai', 'மதுரை': 'Madurai', 'கோயம்': 'Coimbatore', 'கோயமுத்தூர்': 'Coimbatore', //
  'கோவை': 'Coimbatore', 'திருச்சி': 'Trichy', 'சேல': 'Salem', 'ஈரோடு': 'Erode', 'ஈரோட்': 'Erode',
  'திருப்பூர்': 'Tiruppur', 'திருநெல்வேலி': 'Tirunelveli', 'நெல்லை': 'Tirunelveli', 'தூத்துக்குடி': 'Thoothukudi',
  'தஞ்சாவூர்': 'Thanjavur', 'தஞ்சை': 'Thanjavur', 'கும்பகோண': 'Kumbakonam', 'வேலூர்': 'Vellore', 'காட்பாடி': 'Katpadi',
  'விழுப்புர': 'Villupuram', 'திண்டுக்கல்': 'Dindigul', 'நாகர்கோவில்': 'Nagercoil', 'நாகர்கோயில்': 'Nagercoil',
  'கன்னியாகுமரி': 'Kanyakumari', 'ராமேஸ்வர': 'Rameswaram', 'காரைக்குடி': 'Karaikudi', 'கரூர்': 'Karur',
  'நாமக்கல்': 'Namakkal', 'ஓசூர்': 'Hosur', 'ஊட்டி': 'Ooty', 'பழனி': 'Palani', 'தென்காசி': 'Tenkasi',
  'பாண்டிச்சேரி': 'Pondicherry', 'புதுச்சேரி': 'Puducherry', 'பெங்களூர்': 'Bengaluru', 'பெங்களூரு': 'Bengaluru',
  'பேங்களூர்': 'Bengaluru', 'ஹைதராபாத்': 'Hyderabad', 'மும்பை': 'Mumbai', 'டெல்லி': 'Delhi', 'திருப்பதி': 'Tirupati',
  'கொச்சி': 'Kochi', 'எர்ணாகுள': 'Ernakulam', 'திருவனந்தபுர': 'Thiruvananthapuram', 'மைசூர்': 'Mysuru',
  'எக்மோர்': 'Egmore', 'தாம்பரம்': 'Tambaram', 'தாம்பரத்': 'Tambaram',
};

/// "Tatkal" in its many spellings, and as the speech app hears it.
final _tatkalSound = RegExp(r'^t[ae]t[ae]?k[ae]l$|^takt?[ae]l$');

/// Right before "ticket" more of them are Tatkal: "Utkal", "தற்கால்", "சக்கால்"
/// (owner's phone, 1 Jan 2027).
final _tatkalBefore = RegExp(r'^(?:u?ta?|sa)[rt]?a?k[ae]l$');
bool _isTatkal(String word) => _tatkalSound.hasMatch(_sound(word));

const _tickets = {'ticket', 'tickets', 'tkt', 'train', 'trains', 'bus', 'trip'};
const _books = {
  'book', 'booking', 'plan', 'reserve', 'reservation', 'general', 'podanum', 'podanu', 'podanam', 'podu', //
  'pottu', 'edukkanum', 'edukanum', 'edukkanu', 'edukanu', 'edukka', 'eduka', 'pannanum', 'pannanu',
  'pananum',
};

/// Said around a trip: they name no place.
final _aroundTrip = {
  ..._filler, ..._aside, ..._pannu, ..._tickets, ..._books, 'ac', 'a/c', 'non', 'non-ac', 'nonac', 'sleeper', //
  'class', 'tier', 'second', 'third', '2nd', '3rd', 'i', 'we', 'me', 'us', 'need', 'want', 'have', 'has', 'going',
  'go', 'travel', 'travelling', 'get', 'one', 'oru', 'venum', 'vendum', 'enakku', 'quota', 'opens', 'day',
  'seat', 'seats', "i'm", 'am', 'make', 'will', 'should', 'there', 'is',
};

/// A question, a card to settle, something done already, or a ticket for
/// something else.
const _noTrip = {
  ..._questionWords, 'open', 'accept', 'delete', 'clear', 'confirm', 'approve', 'reject', 'remove', 'cancel', //
  'booked', 'yesterday', 'paid', 'spent', 'bought', 'got', 'lent', 'gave', 'movie', 'movies', 'cinema', 'film',
  'flight', 'concert', 'match', 'theatre', 'theater', 'cab', 'taxi', 'hotel', 'potten', 'pottutten', 'eduthen',
  'eduthutten', 'pannitten', 'panniten', 'pannen', 'remind', 'call', 'message',
};

/// "Chennai la irundhu": "from" in two words.
final _fromApart = RegExp(r'\b(?:la|le|il)\s+(?=i?runn?[dt]h?u\b)', caseSensitive: false);
final _beforeTicket = RegExp(r'\S+(?=\s+(?:tickets?|tkt)\b)', caseSensitive: false);

/// The town [name] is, however it was spelt: "Madhurai".
String? _town(String name) {
  String heard(String name) => _sound(name.replaceAll(' ', '')).replaceAll('y', 'i');
  return _towns.values.where((town) => heard(town) == heard(name)).firstOrNull;
}

final _toAfter = RegExp(r'^k+u$');
final _fromAfter = RegExp(r'^(?:la|le)?i?r+u?n+(?:dh?|th?)u$|^lendh?u$');

TripCommand? _trip(String text, DateTime now) {
  final l = _Line(
    text
        .replaceAll(_fromApart, '')
        .replaceAllMapped(_beforeTicket, (m) => _tatkalBefore.hasMatch(_sound(m[0]!)) ? 'tatkal' : m[0]!)
        .replaceAll(
          RegExp(
            r'\bt[aou]t+a?[\s-]?(?:k[ae]l|call?|cul|gal)\b(?=.*\b(?:ticket|book|podanum|train))',
            caseSensitive: false,
          ),
          'tatkal',
        ),
  );
  final at = l.low.indexWhere(_isTatkal);
  final tatkal = at >= 0;
  if (!tatkal && !(l.low.any(_tickets.contains) && l.low.any(_books.contains))) return null;
  if (l.low.any(_noTrip.contains)) return null;
  if (tatkal) l.use(at);

  DateTime? said;
  for (var i = 0; i < l.length; i++) {
    final found = dayAt(l.low, i, now);
    if (found == null) continue;
    said ??= found.day;
    l.useRange(i, i + found.used);
  }
  final ac =
      l.low.any(const {'ac', 'a/c'}.contains) && !l.low.any(const {'non', 'non-ac', 'nonac', 'sleeper'}.contains);
  for (var i = 0; i < l.length; i++) {
    if (!l.isFree(i)) continue;
    // Tatkal opens at its own time, so one said changes nothing.
    if (timeAt(l.low, i) case final time?) {
      l.useRange(i, i + time.used);
    } else if (_amountOf(l.low[i]) != null) {
      // "3 AC", "2 tickets"; any other number is money.
      final next = i + 1 < l.length ? l.low[i + 1] : '';
      const counted = {'ac', 'tier', 'ticket', 'tickets', 'train', 'bus', 'seat', 'seats'};
      if (l.low[i].length > 1 || !counted.contains(next)) return null;
      l.use(i);
    }
  }

  String? from;
  String? to;
  String? alone;
  var unknown = false;
  bool known(int i) => !l.isFree(i) || _aroundTrip.contains(l.low[i]) || _toAfter.hasMatch(l.low[i]);
  for (var i = 0; i < l.length; i++) {
    if (known(i) || _fromAfter.hasMatch(l.low[i])) continue;
    final start = i;
    while (i < l.length && !known(i) && !_fromAfter.hasMatch(l.low[i])) {
      i++;
    }
    final before = start == 0 ? '' : l.low[start - 1];
    final after = i < l.length ? l.low[i] : '';
    final said = [for (final word in l.raw.sublist(start, i)) _capital(word)];
    // "Maduraikku", "to Madurai".
    final ends = RegExp(r'^(.{4,}?)k+u$').firstMatch(said.last);
    if (ends != null) said.last = ends[1]!;
    final towns = said.length == 2 && said.every((name) => _town(name) != null) && from == null && to == null;
    final town = _town(said.join(' '));
    final name = town ?? said.take(3).join(' ');
    if (towns) {
      (from, to) = (_town(said.first), _town(said.last));
    } else if (before == 'from' || _fromAfter.hasMatch(after) || (after == 'to' && !known(i + 1))) {
      from ??= name;
    } else if (before == 'to' || ends != null || _toAfter.hasMatch(after)) {
      // "எங்களுக்கு மதுரைக்கு": for us, to Madurai.
      if (to == null || (town != null && _town(to) == null)) to = name;
    } else if (town != null) {
      alone ??= town;
    } else {
      unknown = true;
    }
  }
  final bus = !tatkal && l.low.contains('bus');
  // "book amma ticket" may be for anything. With Tatkal or a train it is a word
  // misheard, and names no place: "tatkal ticket paudhe Nam naleku".
  if (unknown && !tatkal && !bus && !l.low.any(const {'train', 'trains'}.contains)) return null;
  to ??= alone;
  return TripCommand(
    bus: bus,
    tatkal: tatkal,
    ac: tatkal && ac,
    from: from,
    to: to,
    day: said == null || !tatkal ? said : DateTime(said.year, said.month, said.day + 1),
  );
}
