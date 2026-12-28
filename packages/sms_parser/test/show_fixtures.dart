/// A made-up BookMyShow booking email, laid out as the real ones are: the
/// booking as schema.org data inside the HTML, then the order's prices. Every
/// name, place, seat, ID and amount is made up.
String showEmail({
  String bookingId = 'LOOPDEX',
  String status = 'http://schema.org/Confirmed',
  String title = 'Moonlit Harbour (UA13+)',
  String start = '2027-01-02T19:30:00+05:30',
  String venue = 'Galaxy Cinemas: Lakeside Mall, Chennai(SCREEN 4)',
  String seats = 'GOLD - F7, F8',
  String tickets = '2',
  String paid = '446.60',
  String? barcode,
  String ticketLink = 'https://example.com/track2',
  String picture = 'https://in.bmscdn.com/events/moviecard/made-up.jpg',
}) =>
    '''
<html><head><style>.a{color:#dc3558}</style></head><body><table>
<tr itemscope="" itemtype="http://schema.org/EventReservation"><td><table>
<tr><td><a href="https://example.com/track"><img src="https://in.bmscdn.com/webin/emailer/logo.png" width="150"></a></td></tr>
<tr><td><span style="color:#4caf50">Your booking is confirmed!</span><link itemprop="reservationStatus" href="$status" /></td></tr>
<tr><td>Booking ID <span itemprop="reservationNumber" style="font-weight:bold">$bookingId</span></td></tr>
<tr><td><img src="$picture" width="80" height="120"></td>
<td valign="top" itemprop="reservationFor" itemscope="itemscope" itemtype="http://schema.org/Event"><table>
<tr><td><span itemprop="name">$title</span><time itemprop="startDate" datetime="$start" /></td></tr>
<tr><td>07:30pm | Sat, 2 Jan, 2027<br><span style="color:#828282" itemprop="location" itemscope="" itemtype="http://schema.org/Place"><span itemprop="name">$venue</span><br>Chennai, Chennai
<div itemprop="address" itemscope="" itemtype="http://schema.org/PostalAddress"><meta itemprop="streetAddress" content="Lakeside Road, " /><meta itemprop="addressLocality" content="Chennai" /></div></span></td></tr>
<tr><td><br><span style="font-weight:bold">$seats</span></td></tr></table></td>
${barcode == null ? '' : '<td><img src="$barcode" width="80" height="80"></td>'}</tr>
<tr><td><a href="$ticketLink"><button>Open ticket</button></a></td></tr>
<tr><td>ORDER SUMMARY</td></tr><tr><td>TICKET AMOUNT</td><td>Rs.400.00</td></tr>
<tr><td>Quantity</td><td>$tickets</td><td>tickets</td></tr>
<tr><td>AMOUNT PAID</td><td>Rs.$paid</td></tr>
</table></td></tr></table></body></html>
''';

/// A made-up District booking email: its labels are as in a real one, and it
/// has no data of its own and no movie picture. Everything else is made up.
String districtEmail({
  String heading = 'Booking confirmed',
  String bookingId = 'LOOPDX2',
  String movie = 'Paper Boats: The Return</b><br>(UA13+)</td><td>|</td><td>Tamil</td><td>|</td><td>2D',
  String when = 'Saturday, 16 January 2027 | 6:05 PM',
  String theatre = 'Harbour Cinemas, Lake Road, Chennai',
  String seats = 'SILVER - C3, C4',
  String paid = '1,184.4',
  String extra = '',
}) =>
    '''
<html><head><title>District</title><style>.b{color:#5b21b6}</style></head><body><table>
<tr><td><img src="https://media.insider.in/image/upload/made-up-logo.png" alt="district logo"></td></tr>
<tr><td><b>$heading</b> <img src="https://media.insider.in/image/upload/made-up-tick.png" alt="booking Confirmed icon"></td></tr>
<tr><td>Here are the details :</td></tr><tr><td>Booking Date : Mon, 28 December 2026, 9:12 PM</td></tr>
<tr><td>Order ID : <span>1000000001</span></td></tr>
<tr><td><b>$movie</td></tr>$extra
<tr><td>Scan your QR code at venue</td></tr>
<tr><td><img src="https://api.edition.in/gw/movies/made-up?ticket_key=MADEUP" alt="qr code"></td></tr>
<tr><td>Booking ID</td></tr><tr><td>$bookingId</td></tr>
<tr><td>Date &amp; Time</td></tr><tr><td>$when</td></tr>
<tr><td>Theatre</td></tr><tr><td>$theatre</td><td><a href="https://example.com/track"><img src="https://media.insider.in/image/upload/made-up-pin.png" alt="Get directions icon"></a></td></tr>
<tr><td>Screen</td></tr><tr><td>SCREEN 3</td></tr><tr><td>Seats</td></tr><tr><td>$seats</td></tr>
<tr><td>Bill summary</td></tr><tr><td>Tickets</td><td>₹1016.6</td></tr><tr><td>Taxes &amp; Fees</td><td>₹167.8</td></tr>
<tr><td>Total Amount Paid</td><td>₹$paid</td></tr></table></body></html>
''';

/// Part of a made-up movies page, laid out as District's is: a list as data,
/// the same kind of list inside a script's text, and pictures with names.
const moviesPage = r'''
<script type="application/ld+json">{"@type":"ItemList","itemListElement":[{"@type":"ListItem","url":"https://www.district.in/movies/made-up-MV1","name":"Moonlit Harbour","image":"https://cdn.district.in/movies-assets/images/cinema/moonlit.jpg"},{"@type":"ListItem","url":"https://www.district.in/movies/made-up-MV2","name":"Elsewhere","image":"https://example.com/elsewhere.jpg"}]}</script>
<script>self.__next_f.push([1,"{\"url\":\"https://www.district.in/movies/made-up-MV3\",\"name\":\"Paper Boats: The Return\",\"image\":\"https://cdn.district.in/movies-assets/images/cinema/paper%20(1).jpg\"}"])</script>
<img src="https://cdn.district.in/movies-assets/images/cinema/tom.jpg" alt="Tom &amp; Meera" class="made-up"/>
''';
