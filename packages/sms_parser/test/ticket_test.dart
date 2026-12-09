import 'package:sms_parser/sms_parser.dart';
import 'package:test/test.dart';

import 'fixtures.dart';
import 'ticket_fixtures.dart';

ParsedTicket read(String name) {
  final f = ticketFixtures.firstWhere((f) => f.name == name);
  final parsed = parseTicketSms(address: f.address, body: f.body);
  expect(parsed, isNotNull, reason: name);
  return parsed!;
}

/// Train and bus ticket SMS (proposal section 7), from made-up messages in
/// the owner's IRCTC and TNSTC wording.
void main() {
  group('the railway ticket', () {
    test('reads the PNR, train, day, time, stations, class, seat, boarding and chart', () {
      final t = read('irctc_chart');
      expect(t.kind, TicketSmsKind.train);
      expect(t.senderCode, 'IRSMSA');
      expect(t.reference, '4100000001');
      expect(t.trainNumber, '12653');
      expect(t.date, DateTime(2026, 11, 19));
      expect(t.departMinute, 23 * 60 + 30);
      expect((t.from, t.to), ('MS', 'TPJ'));
      expect(t.travelClass, 'SL');
      expect(t.seats, [const TrainSeat(coach: 'S7', berth: '80')]);
      expect(t.boardingFrom, 'MS');
      expect(t.chartPrepared, isTrue);
    });

    test('reads each passenger, a waitlist as a status, and a chart not prepared, on one line', () {
      final t = read('irctc_two_waitlisted');
      expect(t.trainNumber, '16127');
      expect(t.departMinute, 6 * 60 + 5);
      expect((t.from, t.to), ('MAS', 'CBE'));
      expect(t.travelClass, '3A');
      expect(t.seats, [const TrainSeat(coach: 'B2', berth: '17'), const TrainSeat(status: 'WL 9')]);
      expect(t.chartPrepared, isFalse);
      expect(t.boardingFrom, isNull);
    });

    test('reads a pasted one, with no sender', () {
      final f = ticketFixtures.firstWhere((f) => f.name == 'irctc_chart');
      final t = parsePastedTicket(f.body)!;
      expect(t.senderCode, isNull);
      expect(t.reference, '4100000001');
    });

    test('a message without the train number is not a ticket', () {
      expect(parsePastedTicket('PNR-4100000001 Dt:19-11-26 Frm MS to TPJ'), isNull);
    });
  });

  group('the bus journey-day message', () {
    test('reads the reference, day, conductor, bus number and route; no platform yet', () {
      final t = read('tnstc_travel_day');
      expect(t.kind, TicketSmsKind.busTravelDay);
      expect(t.senderCode, 'SETCTN');
      expect(t.reference, 'T00000007');
      expect(t.date, DateTime(2026, 11, 21));
      expect(t.conductorPhone, '9000000017');
      expect(t.vehicle, 'TN00AA0007');
      expect(t.route, '700A');
      expect(t.platform, isNull);
      expect(t.departMinute, isNull);
      expect(t.from, isNull);
    });

    test('reads the platform when it has one', () {
      expect(read('tnstc_platform').platform, '4');
    });
  });

  group('the bus booking message', () {
    test('reads the PNR, places, day, time, seat and class; no bus or conductor yet', () {
      final t = read('tnstc_booking');
      expect(t.kind, TicketSmsKind.busBooking);
      expect(t.reference, 'T00000009');
      expect(t.date, DateTime(2026, 12, 24));
      expect(t.departMinute, 22 * 60 + 45);
      expect((t.from, t.to), ('CHENNAI KILAMBAKKAM KCBT', 'TRICHY'));
      expect(t.seats, [const TrainSeat(berth: '5LB')]);
      expect(t.travelClass, 'NON AC LOWER BERTH SEATER');
      expect(t.conductorPhone, isNull);
      expect(t.vehicle, isNull);
      expect(t.route, isNull);
    });

    test('reads it pasted and broken over lines', () {
      final f = ticketFixtures.firstWhere((f) => f.name == 'tnstc_booking_lines');
      final t = parsePastedTicket(f.body)!;
      expect(t.kind, TicketSmsKind.busBooking);
      expect(t.senderCode, isNull);
      expect(t.reference, 'T00000010');
      expect(t.date, DateTime(2027, 1, 2));
      expect(t.departMinute, 21 * 60 + 30);
      expect((t.from, t.to), ('CHENNAI KILAMBAKKAM KCBT', 'MADURAI'));
      expect(t.seats, [const TrainSeat(berth: '12UB')]);
      expect(t.travelClass, 'AC SLEEPER');
    });

    test('the journey-day message joins it by the same PNR', () {
      final booking = parsePastedTicket(
        'TNSTC Corporation:SETC, PNR NO.:T00000011, From:TRICHY To CHENNAI, Journey Date:05/01/2027, '
        'Time:22:15, Seat No.:3LB',
      )!;
      final day = parsePastedTicket(
        '* TNSTC * PNR:T00000011, DOJ:05/01/2027, Conductor Mobile No: 9000000019, Vehicle No:TN00AC0011, '
        'Route No:300UD,Platform No:.',
      )!;
      expect(day.kind, TicketSmsKind.busTravelDay);
      expect(day.reference, booking.reference);
    });

    test('without the journey date or places it is not a ticket', () {
      expect(parsePastedTicket('TNSTC Corporation:SETC, PNR NO.:T00000012, Seat No.:3LB'), isNull);
    });
  });

  group('not a ticket', () {
    test('no bank message is read as a ticket, nor a ticket as a payment', () {
      for (final f in fixtures) {
        expect(
          parseTicketSms(address: f.address, body: f.body),
          isNull,
          reason: f.name,
        );
      }
      for (final f in ticketFixtures) {
        expect(
          parseSms(address: f.address, body: f.body, receivedAt: f.received),
          isNull,
          reason: f.name,
        );
      }
    });

    test('a bank refund that names the railway is not a ticket', () {
      expect(
        parseTicketSms(
          address: 'AX-YESBNK-S',
          body:
              'Dispute raised against your YES BANK Credit Card ending 4417 for transaction of INR 210.00 at '
              'UPI_IRCTC merchant has been resolved in your favour.',
        ),
        isNull,
      );
    });

    test('a promotion or a phone number is never read', () {
      final f = ticketFixtures.first;
      expect(parseTicketSms(address: 'VM-IRSMSa-P', body: f.body), isNull);
      expect(parseTicketSms(address: '+919000000000', body: f.body), isNull);
    });
  });
}
