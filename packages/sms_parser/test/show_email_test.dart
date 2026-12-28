import 'package:sms_parser/sms_parser.dart';
import 'package:test/test.dart';

import 'show_fixtures.dart';

/// BookMyShow's and District's booking emails, with made-up details.
void main() {
  test('reads the whole ticket', () {
    final show = parseShowEmail(showEmail())!;
    expect(show.bookingId, 'LOOPDEX');
    expect((show.title, show.certificate), ('Moonlit Harbour', 'UA13+'));
    expect((show.day, show.startMinute), (DateTime(2027, 1, 2), 19 * 60 + 30));
    expect((show.venue, show.screen), ('Galaxy Cinemas: Lakeside Mall, Chennai', 'SCREEN 4'));
    expect(show.city, 'Chennai');
    expect(show.seatClass, 'GOLD');
    expect(show.seats, ['F7', 'F8']);
    expect((show.tickets, show.totalPaise), (2, 44660));
    expect(show.qrText, 'LOOPDEX', reason: 'with no QR link, the QR is the booking ID');
    expect(show.pictureUrl, 'https://in.bmscdn.com/events/moviecard/made-up.jpg');
  });

  test('the QR says what its link carries', () {
    String? qr(String type) => parseShowEmail(
      showEmail(
        barcode:
            'https://in.bookmyshow.com/a/b?IsImage=Y&amp;strBarcodeType=$type'
            '&amp;strBarcodeTxt=LOOPDEX%7C0001%7CMADE%20UP&amp;intHeight=200',
      ),
    )!.qrText;
    expect(qr('qrcode'), 'LOOPDEX|0001|MADE UP');
    expect(qr('code128'), 'LOOPDEX', reason: 'another kind of barcode is not a QR');
  });

  test("the ticket's page is read out of the tracking link", () {
    String? page(String inside, {String tracker = 'https://made-up.r.ap-south-1.awstrack.me'}) =>
        parseShowEmail(showEmail(ticketLink: '$tracker/L0/$inside/1/made-up=1'))!.ticketUrl;
    const real = 'https://in.bookmyshow.com/profile/purchase-history?data=MADEUP&bookingID=LOOPDEX&utm_source=mail';
    expect(page(Uri.encodeComponent(real)), real);
    expect(parseShowEmail(showEmail(ticketLink: real.replaceAll('&', '&amp;')))!.ticketUrl, real);
    expect(page(Uri.encodeComponent(real.replaceAll('LOOPDEX', 'OTHERID'))), isNull, reason: 'another booking');
    expect(page(Uri.encodeComponent(real.replaceAll('in.bookmyshow.com', 'in.bookmyshow.com.example.com'))), isNull);
    expect(page(Uri.encodeComponent(real.replaceAll('https', 'http'))), isNull);
    expect(page(Uri.encodeComponent(real), tracker: 'https://example.com'), isNull);
    expect(page('%E0%A4%A'), isNull);
    expect(parseShowEmail(showEmail())!.ticketUrl, isNull);
    expect(parseShowEmail(districtEmail())!.ticketUrl, isNull);
  });

  test('a badly written link never stops the reading', () {
    final show = parseShowEmail(showEmail(barcode: 'https://in.bookmyshow.com/?strBarcodeTxt=%E0%A4%A&amp;x=%'));
    expect(show?.qrText, 'LOOPDEX');
  });

  test('a name keeps brackets that are not a certificate', () {
    final show = parseShowEmail(showEmail(title: 'Tom &amp; Meera (Live)', venue: 'Harbour Grounds'))!;
    expect((show.title, show.certificate), ('Tom & Meera (Live)', null));
    expect((show.venue, show.screen), ('Harbour Grounds', null));
    for (final certificate in ['U', 'A', 'S', 'UA', 'U/A', 'UA 16+', 'UA7+']) {
      expect(parseShowEmail(showEmail(title: 'Moonlit Harbour ($certificate)'))!.certificate, certificate);
    }
  });

  test('what is missing stays empty', () {
    final show = parseShowEmail(showEmail(seats: 'General entry', tickets: 'two', paid: 'nil', picture: ''))!;
    expect((show.seatClass, show.tickets), (null, null));
    expect(show.seats, isEmpty);
    expect((show.totalPaise, show.pictureUrl), (null, null));
  });

  test('anything but a confirmed booking is not a ticket', () {
    expect(parseShowEmail(''), isNull);
    expect(parseShowEmail('<p>This weekend at the movies!</p>'), isNull);
    expect(parseShowEmail(showEmail(status: 'http://schema.org/ReservationCancelled')), isNull);
    expect(parseShowEmail(showEmail(start: 'soon')), isNull);
    expect(parseShowEmail(showEmail(start: '2027-02-31T19:30:00+05:30')), isNull);
    expect(parseShowEmail(showEmail(bookingId: '')), isNull);
    expect(parseShowEmail(showEmail(title: '')), isNull);
  });

  test("a picture comes only from BookMyShow's picture server", () {
    expect(isShowPicture('https://in.bmscdn.com/events/moviecard/made-up.jpg'), isTrue);
    for (final url in [
      'http://in.bmscdn.com/events/moviecard/made-up.jpg',
      'https://notbmscdn.com/events/moviecard/made-up.jpg',
      'https://bmscdn.com.example.com/moviecard/made-up.jpg',
      'https://in.bmscdn.com@example.com/moviecard/made-up.jpg',
      'https://in.bmscdn.com:8443/moviecard/made-up.jpg',
      'https://in.bmscdn.com/webin/emailer/logo.png',
      '',
    ]) {
      expect(isShowPicture(url), isFalse, reason: url);
    }
  });

  group('District', () {
    test('reads the whole ticket from under its labels', () {
      final show = parseShowEmail(districtEmail())!;
      expect((show.app, show.bookingId), (ShowApp.district, 'LOOPDX2'));
      expect((show.title, show.certificate), ('Paper Boats: The Return', 'UA13+'));
      expect((show.language, show.format), ('Tamil', '2D'));
      expect((show.day, show.startMinute), (DateTime(2027, 1, 16), 18 * 60 + 5));
      expect((show.venue, show.city), ('Harbour Cinemas, Lake Road, Chennai', 'Chennai'));
      expect((show.screen, show.seatClass, show.tickets), ('SCREEN 3', 'SILVER', 2));
      expect(show.seats, ['C3', 'C4']);
      expect(show.totalPaise, 118440);
      expect(show.pictureUrl, isNull);
      expect(show.qrText, isNull, reason: 'the email never says what its QR holds');
    });

    test('12 at noon and midnight, and a movie with only its name', () {
      int minute(String time) => parseShowEmail(districtEmail(when: 'Sat, 16 Jan 2027 | $time'))!.startMinute;
      expect((minute('12:10 AM'), minute('12:10 PM'), minute('9:30 am')), (10, 730, 570));
      final show = parseShowEmail(districtEmail(movie: 'Paper Boats (2010)'))!;
      expect((show.title, show.certificate, show.language, show.format), ('Paper Boats (2010)', null, null, null));
    });

    test('a movie picture in the email is used, whenever District adds one', () {
      const url = 'https://cdn.district.in/movies-assets/images/cinema/paper.jpg';
      String? picture(String src, String alt) =>
          parseShowEmail(districtEmail(extra: '<tr><td><img width="80" alt="$alt" src="$src"></td></tr>'))!.pictureUrl;
      expect(picture(url, 'Paper Boats - The Return'), url);
      expect(picture(url, 'Another movie'), isNull);
      expect(picture('https://example.com/paper.jpg', 'Paper Boats: The Return'), isNull);
    });

    test('anything but a confirmed booking is not a ticket', () {
      expect(parseShowEmail(districtEmail(heading: 'Booking cancelled')), isNull);
      expect(parseShowEmail(districtEmail(bookingId: '')), isNull);
      expect(parseShowEmail(districtEmail(when: 'Soon')), isNull);
      expect(parseShowEmail(districtEmail(when: 'Sat, 31 Feb 2027 | 6:05 PM')), isNull);
      expect(parseShowEmail(districtEmail(when: 'Sat, 16 Jan 2027 | 18:05 PM')), isNull);
      expect(parseShowEmail(districtEmail(theatre: '')), isNull);
    });

    test("finds a poster on District's movies page by the whole name only", () {
      const folder = 'https://cdn.district.in/movies-assets/images/cinema';
      expect(findPoster(moviesPage, 'MOONLIT HARBOUR'), '$folder/moonlit.jpg');
      expect(findPoster(moviesPage, 'Paper Boats - The Return'), '$folder/paper%20(1).jpg');
      expect(findPoster(moviesPage, 'Tom & Meera'), '$folder/tom.jpg');
      expect(findPoster(moviesPage, 'Paper Boats'), isNull);
      expect(findPoster(moviesPage, 'Elsewhere'), isNull, reason: "not on District's picture server");
      expect(findPoster('', 'Moonlit Harbour'), isNull);
    });
  });
}
