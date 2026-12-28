/// BookMyShow's and District's booking emails (Phase 12, part 3).
/// BookMyShow's carry the booking as schema.org data inside their HTML, so
/// the ticket is read from that. District's have no such data: each detail
/// is read from under its own label. Nothing here opens a link.
library;

/// Which app the show was booked in.
enum ShowApp { bookMyShow, district }

/// A show ticket as its email tells it. Only what the email says is set.
class ParsedShow {
  const ParsedShow({
    required this.app,
    required this.bookingId,
    required this.title,
    required this.day,
    required this.startMinute,
    required this.venue,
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
    this.pictureUrl,
    this.ticketUrl,
  });

  final ShowApp app;
  final String bookingId;

  /// The movie or show, without its certificate.
  final String title;

  /// Such as UA13+ or A.
  final String? certificate;

  /// Such as Tamil, and 2D. Only District's emails say these.
  final String? language;
  final String? format;

  /// The show's day, at midnight, and its start in minutes after midnight:
  /// the venue's own clock, whatever the phone's time zone is.
  final DateTime day;
  final int startMinute;

  final String venue;
  final String? screen;
  final String? city;

  /// Such as GOLD, and the seats in it, such as F7.
  final String? seatClass;
  final List<String> seats;

  /// How many tickets.
  final int? tickets;

  /// What the ticket's QR code says; null when the email doesn't tell.
  final String? qrText;

  /// Everything paid, fees and food included.
  final int? totalPaise;

  /// The movie's picture on the app's own picture server, over https; null
  /// when the email has none.
  final String? pictureUrl;

  /// This booking's page on BookMyShow, which its app opens on the ticket;
  /// null when the email doesn't tell, as District's never does.
  final String? ticketUrl;
}

/// The booking in [html], or null when the email is not a confirmed booking
/// that says what, when and where.
ParsedShow? parseShowEmail(String html) {
  final start = html.indexOf('schema.org/EventReservation');
  if (start < 0) return _parseDistrict(html);
  final booking = html.substring(start);
  final status = RegExp(
    r'<link\b[^>]*itemprop="reservationStatus"[^>]*>',
    caseSensitive: false,
  ).firstMatch(booking)?.group(0);
  if (status == null || !status.toLowerCase().contains('confirmed')) return null;

  final id = _prop(booking, 'reservationNumber');
  // The event's name comes first and the venue's second.
  final names = [for (final match in _propText('name').allMatches(booking)) _text(match.group(1)!)];
  final at = RegExp(
    r'itemprop="startDate"[^>]*datetime="(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})',
    caseSensitive: false,
  ).firstMatch(booking);
  if (id == null || !RegExp(r'^[A-Za-z0-9]{4,40}$').hasMatch(id) || names.length < 2 || at == null) return null;
  final [year, month, date, hour, minute] = [for (var i = 1; i <= 5; i++) int.parse(at.group(i)!)];
  final day = _realDay(year, month, date);
  if (day == null || hour > 23 || minute > 59) return null;
  final (title, certificate) = _splitEnd(names[0], _certificate);
  final (venue, screen) = _splitEnd(names[1], RegExp(r'.'));
  if (title.isEmpty || venue.isEmpty) return null;

  final words = _text(booking);
  final seats = RegExp('>\\s*$_seats\\s*<').firstMatch(booking);
  final seatList = _seatList(seats);
  final count = RegExp(r'\b(\d{1,2})\s+tickets?\b', caseSensitive: false).firstMatch(words)?.group(1);
  final paid = RegExp(
    r'AMOUNT PAID\s*(?:Rs\.?|₹|INR)\s*([\d,]{1,12})(?:\.(\d{2}))?',
    caseSensitive: false,
  ).firstMatch(words);
  return ParsedShow(
    app: ShowApp.bookMyShow,
    bookingId: id,
    title: title,
    certificate: certificate,
    day: day,
    startMinute: hour * 60 + minute,
    venue: venue,
    screen: screen,
    city: _meta(booking, 'addressLocality'),
    seatClass: seats == null ? null : _filled(_text(seats.group(1)!)),
    seats: seatList,
    tickets: count == null ? (seatList.isEmpty ? null : seatList.length) : int.parse(count),
    qrText: _qrText(booking) ?? id,
    totalPaise: _paise(paid),
    pictureUrl: _sources(booking).where(isShowPicture).firstOrNull,
    ticketUrl: _ticketUrl(booking, id),
  );
}

/// District's email, from the lines under its labels.
ParsedShow? _parseDistrict(String html) {
  final lines = [
    for (final line
        in html
            .replaceAll(RegExp(r'<(style|script|title)\b.*?</\1>', caseSensitive: false, dotAll: true), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .split(RegExp('<[^>]*>')))
      ?_filled(_text(line)),
  ];
  int at(String label) => lines.indexWhere((line) => line.toLowerCase() == label);
  // What stands between two labels, however the email splits it.
  String? between(String label, String next) {
    final from = at(label), to = at(next);
    return from < 0 || to <= from ? null : _filled(lines.sublist(from + 1, to).join(' '));
  }

  if (at('booking confirmed') < 0) return null;
  final id = between('booking id', 'date & time');
  final when = RegExp(
    r'(\d{1,2}) ([A-Za-z]{3})[a-z]* (\d{4}) ?\| ?(\d{1,2}):(\d{2}) ?([AP])M$',
    caseSensitive: false,
  ).firstMatch(between('date & time', 'theatre') ?? '');
  final venue = between('theatre', 'screen');
  if (id == null || !RegExp(r'^[A-Za-z0-9]{4,40}$').hasMatch(id) || when == null || venue == null) return null;

  final month = _months.indexOf(when.group(2)!.toLowerCase()) + 1;
  final day = _realDay(int.parse(when.group(3)!), month, int.parse(when.group(1)!));
  final hour = int.parse(when.group(4)!), minute = int.parse(when.group(5)!);
  if (month == 0 || day == null || hour < 1 || hour > 12 || minute > 59) return null;

  // "Moonlit Harbour (UA13+) | Tamil | 2D", between the order and the QR.
  final all = lines.join(' ');
  final movie = RegExp(r'Order ID ?:? ?\d+ (.{1,200}?) Scan ', caseSensitive: false).firstMatch(all)?.group(1);
  if (movie == null) return null;
  final [name, ...rest] = movie.split('|');
  final (title, certificate) = _splitEnd(name.trim(), _certificate);
  if (title.isEmpty) return null;

  final seats = RegExp('^$_seats\$').firstMatch(between('seats', 'bill summary') ?? '');
  final seatList = _seatList(seats);
  final place = venue.split(',');
  return ParsedShow(
    app: ShowApp.district,
    bookingId: id,
    title: title,
    certificate: certificate,
    language: rest.isEmpty ? null : _filled(rest[0]),
    format: rest.length < 2 ? null : _filled(rest[1]),
    day: day,
    startMinute: (hour % 12 + (when.group(6)!.toLowerCase() == 'p' ? 12 : 0)) * 60 + minute,
    venue: venue,
    screen: between('screen', 'seats'),
    city: place.length < 2 ? null : _filled(place.last),
    seatClass: seats == null ? null : _filled(seats.group(1)!),
    seats: seatList,
    tickets: seatList.isEmpty ? null : seatList.length,
    // The email only links to its QR picture, so what the QR says is not known.
    totalPaise: _paise(
      RegExp(r'Total Amount Paid ?₹ ?([\d,]{1,12})(?:\.(\d{1,2}))?', caseSensitive: false).firstMatch(all),
    ),
    pictureUrl: [
      for (final (url, name) in _pictures(html))
        if (_sameName(name, title) && isShowPicture(url)) url,
    ].firstOrNull,
  );
}

/// The poster of the movie called [title] on District's own movies [page],
/// or null when the page doesn't list it. The whole name has to match: a
/// wrong poster is worse than none.
String? findPoster(String page, String title) {
  // The page writes the same list as plain data and inside a script's text.
  final data = page.replaceAll(r'\"', '"');
  final listed = [
    for (final match in RegExp(r'"name":"([^"]{1,200})","image":"([^"]{1,500})"').allMatches(data))
      (match.group(2)!, _entities(match.group(1)!)),
    ..._pictures(page),
  ];
  for (final (url, name) in listed) {
    if (_sameName(name, title) && isShowPicture(url)) return url;
  }
  return null;
}

/// The same movie name, whatever the capitals, spaces and marks.
bool _sameName(String a, String b) {
  String plain(String name) => name.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true), '');
  return plain(a).isNotEmpty && plain(a) == plain(b);
}

/// Whether [url] is a movie's picture on BookMyShow's or District's picture
/// server: the only addresses a picture is ever downloaded from.
bool isShowPicture(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.userInfo.isEmpty &&
      (!uri.hasPort || uri.port == 443) &&
      (((uri.host == 'bmscdn.com' || uri.host.endsWith('.bmscdn.com')) &&
              uri.path.toLowerCase().contains('moviecard')) ||
          (uri.host == 'cdn.district.in' && uri.path.startsWith('/movies-assets/')));
}

/// The QR's own text, when the email draws its QR through a link that
/// carries it. The link itself is never opened.
String? _qrText(String html) {
  for (final source in _sources(html)) {
    if (!source.contains('strBarcodeTxt')) continue;
    final query = _query(source);
    if (query['strBarcodeType']?.toLowerCase() != 'qrcode') continue;
    final text = query['strBarcodeTxt'];
    if (text != null && text.isNotEmpty && text.length <= 300) return text;
  }
  return null;
}

/// The page of booking [id] on BookMyShow. The email's link goes through a
/// tracking address that has the real one written inside it: that is read
/// here, and the tracking address is never opened.
String? _ticketUrl(String html, String id) {
  for (final match in RegExp(r'\bhref="([^"]*)"', caseSensitive: false).allMatches(html)) {
    var link = _entities(match.group(1)!).trim();
    final inside = RegExp(r'^https://[^/]+\.awstrack\.me/L0/([^/]+)/').firstMatch(link)?.group(1);
    if (inside != null) {
      try {
        link = Uri.decodeComponent(inside);
      } on ArgumentError {
        continue;
      }
    }
    final uri = Uri.tryParse(link);
    if (uri != null &&
        link.length <= 1000 &&
        uri.scheme == 'https' &&
        uri.host == 'in.bookmyshow.com' &&
        uri.userInfo.isEmpty &&
        !uri.hasPort &&
        uri.path == '/profile/purchase-history' &&
        _query(link)['bookingID'] == id) {
      return link;
    }
  }
  return null;
}

/// The link's query; empty for one that is not written properly.
Map<String, String> _query(String url) {
  try {
    return Uri.parse(url).queryParameters;
  } on FormatException {
    return const {};
  } on ArgumentError {
    // A stray % in the query.
    return const {};
  }
}

Iterable<String> _sources(String html) sync* {
  for (final match in RegExp(r'<img\b[^>]*?\bsrc="([^"]*)"', caseSensitive: false).allMatches(html)) {
    yield _entities(match.group(1)!).trim();
  }
}

/// Each picture's address and the name it is given.
Iterable<(String, String)> _pictures(String html) sync* {
  for (final match in RegExp(r'<img\b[^>]*>', caseSensitive: false).allMatches(html)) {
    String? value(String name) =>
        RegExp('\\b$name="([^"]*)"', caseSensitive: false).firstMatch(match.group(0)!)?.group(1);
    if ((value('src'), value('alt')) case (final src?, final alt?)) yield (_entities(src).trim(), _entities(alt));
  }
}

final _certificate = RegExp(r'^(?:U|A|S|UA?\s?/?\s?A?\s?\d{0,2}\s?\+?)$');

const _months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

/// "GOLD - F7, F8".
const _seats = r'([^<>]{1,40}?)\s+-\s+([A-Z]{1,3}\s?\d{1,3}(?:\s*,\s*[A-Z]{1,3}\s?\d{1,3})*)';

List<String> _seatList(RegExpMatch? seats) => [
  for (final seat in (seats?.group(2) ?? '').split(',')) ?_filled(seat.replaceAll(' ', '')),
];

/// Null for a day such as 31 Feb, which rolls over.
DateTime? _realDay(int year, int month, int date) {
  final day = DateTime(year, month, date);
  return day.month == month && day.day == date ? day : null;
}

/// Rupees and paise as matched; "₹446.6" is 60 paise.
int? _paise(RegExpMatch? paid) => switch (int.tryParse(paid?.group(1)?.replaceAll(',', '') ?? '')) {
  final rupees? => rupees * 100 + int.parse((paid!.group(2) ?? '').padRight(2, '0')),
  null => null,
};

RegExp _propText(String name) => RegExp('itemprop="$name"[^>]*>([^<]+)<', caseSensitive: false);

String? _prop(String html, String name) => switch (_propText(name).firstMatch(html)) {
  final match? => _filled(_text(match.group(1)!)),
  null => null,
};

String? _meta(String html, String name) =>
    switch (RegExp('itemprop="$name"[^>]*content="([^"]*)"', caseSensitive: false).firstMatch(html)) {
      final match? => _filled(_text(match.group(1)!)),
      null => null,
    };

/// "Moonlit Harbour (UA13+)" as its name and what the last brackets say,
/// when that looks like [end].
(String, String?) _splitEnd(String text, RegExp end) {
  final match = RegExp(r'^(.+?)\s*\(([^()]{1,40})\)$').firstMatch(text);
  final inside = match?.group(2)!.trim();
  return inside == null || !end.hasMatch(inside) ? (text, null) : (match!.group(1)!.trim(), inside);
}

String? _filled(String text) => text.trim().isEmpty ? null : text.trim();

String _text(String html) => _entities(html.replaceAll(RegExp('<[^>]*>'), ' ')).replaceAll(RegExp(r'\s+'), ' ').trim();

String _entities(String text) => text.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]{1,6}|#\d{1,7}|[a-z]{2,6});'), (match) {
  final name = match.group(1)!;
  final code = name.startsWith('#x')
      ? int.tryParse(name.substring(2), radix: 16)
      : name.startsWith('#')
      ? int.tryParse(name.substring(1))
      : null;
  if (code != null) return code > 0 && code <= 0x10FFFF ? String.fromCharCode(code) : ' ';
  return const {
        'amp': '&',
        'lt': '<',
        'gt': '>',
        'quot': '"',
        'apos': "'",
        'nbsp': ' ',
        'rsquo': '’',
        'ndash': '–',
      }[name] ??
      match.group(0)!;
});
