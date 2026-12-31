import 'package:sms_parser/sms_parser.dart';
import 'package:test/test.dart';

/// Ticket PDFs' text in the layouts of the owner's IRCTC, SETC, AbhiBus and
/// redBus tickets (19 Dec 2026), as Android's PDF reader gives it. Every
/// name, number, place and time is made up.
void main() {
  test('IRCTC: the slip gives the boarding station, times, coach, seat and berth', () {
    const text = '''
Electronic Reservation Slip (ERS)-Normal User
Booked from To
CHENNAI EGMORE (MS) CHENNAI EGMORE (MS) TIRUCHCHIRAPALI (TPJ)
Start Date* 19-Nov-2026 Departure* 23:30 19-Nov-2026 Arrival* 05:10 20-Nov-2026
PNR Train No./Name Class
4100000001 12653/ROCKFORT EXP SLEEPER CLASS (SL)
Quota Distance Booking Date
GENERAL (GN) 330 KM 01-Nov-2026 10:00:00 HRS
Passenger Details
# Name Age Gender Booking Status Current Status
1. ASHA KUMAR 34 F CNF/S7/80/UPPER CNF/S7/80/UPPER
Acronyms: RLWL: REMOTE LOCATION WAITLIST
Ticket Fare 450.00
''';
    expect(
      parseTicketPdf(text),
      TicketFromPdf(
        kind: TicketPdfKind.train,
        reference: '4100000001',
        number: '12653',
        travelClass: 'SL',
        from: 'MS',
        to: 'TPJ',
        date: DateTime(2026, 11, 19),
        departMinute: 23 * 60 + 30,
        arriveMinute: 5 * 60 + 10,
        coach: 'S7',
        seat: '80',
        berth: 'UB',
      ),
    );
  });

  test("IRCTC as Android's reader gives some slips: passengers first, 'Booked From', spaces by the slashes", () {
    const text = '''
# Name Age Gender     Booking Status     Current Status
1. ASHA KUMAR   34     F   CNF/S4/23/MIDDLE   CNF /S4/23/MIDDLE
Payment Details
Electronic Reservation Slip (ERS)-Normal User
Booked From To
CHENNAI EGMORE (MS) CHENNAI EGMORE (MS) MADURAI (MDU)
Start Date* 03-Sept-2026 Departure* 13:05 03-Sept-2026 Arrival* 20:45 03-Sept-2026
PNR Train No./Name Class
4100000003 06001 / MS MDU SF SPL SLEEPER CLASS (SL)
Passenger Details
''';
    final ticket = parseTicketPdf(text)!;
    expect((ticket.from, ticket.to, ticket.number, ticket.travelClass), ('MS', 'MDU', '06001', 'SL'));
    expect((ticket.departMinute, ticket.arriveMinute), (13 * 60 + 5, 20 * 60 + 45));
    expect((ticket.coach, ticket.seat, ticket.berth, ticket.seatStatus), ('S4', '23', 'MB', null));
  });

  test('IRCTC: boarding later than booked, "Sept", a side berth and a waitlist', () {
    String slip(String status) =>
        '''
Electronic Reservation Slip (ERS)-Normal User
Booked from To
CHENNAI EGMORE (MS) TAMBARAM (TBM) TIRUCHCHIRAPALI (TPJ)
Start Date* 03-Sept-2026 Departure* 00:10 04-Sept-2026 Arrival* 05:10 04-Sept-2026
PNR Train No./Name Class
4100000002 12653/ROCKFORT EXP AC 3 TIER (3A)
Passenger Details
# Name Age Gender Booking Status Current Status
1. ASHA KUMAR 34 F $status
''';
    final side = parseTicketPdf(slip('CNF/B2/17/SIDE LOWER CNF/B2/17/SIDE LOWER'))!;
    expect((side.from, side.to, side.date, side.departMinute), ('TBM', 'TPJ', DateTime(2026, 9, 4), 10));
    expect((side.travelClass, side.coach, side.seat, side.berth), ('3A', 'B2', '17', 'SL'));
    final waiting = parseTicketPdf(slip('GNWL/30 GNWL/12'))!;
    expect((waiting.coach, waiting.seat, waiting.berth, waiting.seatStatus), (null, null, null, 'GNWL 12'));
    final window = parseTicketPdf(slip('CNF/D5/23/WINDOW SIDE CNF/D5/23/WINDOW SIDE'))!;
    expect((window.coach, window.seat, window.berth), ('D5', '23', 'WS'));
    final noChoice = parseTicketPdf(slip('CNF/D5/24/NC CNF/D5/24/NC'))!;
    expect((noChoice.coach, noChoice.seat, noChoice.berth), ('D5', '24', null));
    final rac = parseTicketPdf(slip('RAC/S7/41 RAC/S7/41'))!;
    expect((rac.coach, rac.seat, rac.berth, rac.seatStatus), ('S7', '41', null, 'RAC'));
  });

  test("SETC and TNSTC as Android's reader gives them: a place broken after its hyphen", () {
    const text = '''
E-Ticket/Reservation Voucher
Corporation : SETC PNR Number : T00000001
Date of Journey : 14/01/2027 Route No : 852LB
Service Start Place : CHENNAI-KILAMBAKKAM-
KCBT Service End Place : TRICHY Hrs.
Service Start Time : 04:30:00 Hrs.
Passenger Start Point : CHENNAI-KILAMBAKKAM-
KCBT Passenger End Point : TRICHY KKBT
Passenger Pickup Point : CHENNAI KCBT BAY 2 Passenger Pickup Time : 14/01/2027 04:30
Seat No/s : 7LB
''';
    final ticket = parseTicketPdf(text)!;
    expect(
      (ticket.from, ticket.to, ticket.boardingPoint),
      ('CHENNAI-KILAMBAKKAM-KCBT', 'TRICHY KKBT', 'CHENNAI KCBT BAY 2'),
    );
    expect((ticket.seat, ticket.departMinute, ticket.number), ('7LB', 4 * 60 + 30, '852LB'));
    expect(parseTicketPdf(text.replaceFirst('Seat No/s : 7LB', 'Seat No/s : 7LB, 8lb'))!.seat, '7LB, 8LB');
  });

  test('SETC and TNSTC: the e-ticket voucher, with the pickup point and time', () {
    const text = '''
E-Ticket/Reservation Voucher
Corporation : SETC PNR Number : T00000000
Date of Journey : 21/11/2026 Route No : 852UD
Service Start Place : TRICHY Service End Place : CHENNAI-KILAMBAKKAM\uFFFEKCBT Hrs.
Service Start Time : 21:30:00 Hrs.
Passenger Start Point : TRICHY Passenger End Point : CHENNAI KCBT
Passenger Pickup Point : CENTRAL BUS STAND BAY 4 Passenger Pickup Time : 21/11/2026 22:00
Platform Number : null Class of Service : NON AC SLEEPER
SEATER
Trip Code : 2130TRIKCB OB Reference No.: OS00000000
Seat No/s : 5LB
Passenger Information
Total Fare : 450.00
''';
    expect(
      parseTicketPdf(text),
      TicketFromPdf(
        kind: TicketPdfKind.bus,
        reference: 'T00000000',
        operator: 'SETC',
        number: '852UD',
        from: 'TRICHY',
        to: 'CHENNAI KCBT',
        boardingPoint: 'CENTRAL BUS STAND BAY 4',
        travelClass: 'NON AC SLEEPER SEATER',
        date: DateTime(2026, 11, 21),
        departMinute: 22 * 60,
        seat: '5LB',
      ),
    );
  });

  test('AbhiBus: departure and arrival blocks, the boarding point on several lines', () {
    const text = '''
 
AbhiBus Ticket
Booked on 01 Nov 2026, 10:00
AbhiBus Booking ID: AZ0000000001
Bus Partner PNR: KAVA-AP-00000000001
Kaveri Travels
A-C Sleeper(2+1)
Bus Start Time: 22:00
Service # 2200
Chennai-Salem
Departure
Chennai 
21 Nov 2026
21:15
Boarding Point:
Guindy bus stop
near the flyover, 
Arrival
Salem
 22 Nov 2026 04:50
 Dropping Point:
Salem 
Passenger Details
Name Gender Age Seat No
Asha Female 34 U7
Payment Details
''';
    expect(
      parseTicketPdf(text),
      TicketFromPdf(
        kind: TicketPdfKind.bus,
        reference: 'AZ0000000001',
        operator: 'Kaveri Travels',
        travelClass: 'A-C Sleeper(2+1)',
        number: '2200',
        from: 'Chennai',
        to: 'Salem',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60 + 15,
        arriveMinute: 4 * 60 + 50,
        boardingPoint: 'Guindy bus stop near the flyover',
        seat: 'U7',
      ),
    );
  });

  test('redBus: the route line, the times in 12-hour form and the boarding place', () {
    const text = '''
SUNRISE TRAVELS
A/C Sleeper (2+1)
Travels
Rs. 700.00
(inclusive of GST)
Ticket Price
Chennai
Koyambedu
Land Mark Near the metro station
Landmark: Koyambedu
9000000021
Boarding Point
Madurai
Land Mark Bus stand gate 2
DROPPING DATE & TIME:
22/11/2026, 06:05 AM
Dropping Point
Passenger Details Seat no
asha
34Yrs, FEMALE
l12
Ticket Information
Chennai-Madurai on Saturday, 21
November 2026
Ticket Number: TVXX00000001 | PNR No: SUNR-AP-0000000001
Journey Date and Time
21/11/2026, 09:45 PM
How to cancel your ticket on redbus app
''';
    expect(
      parseTicketPdf(text),
      TicketFromPdf(
        kind: TicketPdfKind.bus,
        reference: 'TVXX00000001',
        operator: 'SUNRISE TRAVELS',
        travelClass: 'A/C Sleeper (2+1)',
        from: 'Chennai',
        to: 'Madurai',
        date: DateTime(2026, 11, 21),
        departMinute: 21 * 60 + 45,
        arriveMinute: 6 * 60 + 5,
        boardingPoint: 'Koyambedu, Near the metro station',
        seat: 'L12',
      ),
    );
  });

  test('anything else, and a scan with no text, is not read', () {
    expect(parseTicketPdf(''), isNull);
    expect(parseTicketPdf('Invoice\nTotal 450.00'), isNull);
    expect(parseTicketPdf('Electronic Reservation Slip (ERS)\nNo PNR here'), isNull);
  });
}
