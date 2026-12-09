/// Made-up ticket messages in the wording of the owner's IRCTC and TNSTC SMS
/// (30 Nov 2026). Every digit, number, code and phone number is invented, and
/// the links are left out.
library;

import 'fixtures.dart' show Fixture, nov;

final ticketFixtures = <Fixture>[
  // The railway's message once the chart is prepared, line by line.
  Fixture(
    'irctc_chart',
    'VM-IRSMSa-S',
    'PNR-4100000001\n'
        'Trn:12653\n'
        'Dt:19-11-26 Dep.Time-23:30 Hrs.\n'
        'Frm MS to TPJ\n'
        'Cls:SL\n'
        'P1-S7,80\n'
        'Boarding allowed from MS only\n'
        'Chart Prepared',
    nov,
  ),
  // Two passengers, before the chart, one still waitlisted, on one line.
  Fixture(
    'irctc_two_waitlisted',
    'AD-IRSMSa-S',
    'PNR-4200000002 Trn:16127 Dt:21-11-26 Dep.Time-06:05 Hrs. Frm MAS to CBE Cls:3A P1-B2,17 P2-WL 9 '
        'Chart Not Prepared',
    nov,
  ),
  // The bus operator's journey-day message, with no platform yet.
  Fixture(
    'tnstc_travel_day',
    'AX-SETCTN-S',
    '* TNSTC * PNR:T00000007, DOJ:21/11/2026, Conductor Mobile No: 9000000017, Vehicle No:TN00AA0007, '
        'Route No:700A,Platform No:.',
    nov,
  ),
  Fixture(
    'tnstc_platform',
    'VM-SETCTN-S',
    '* TNSTC * PNR:T00000008, DOJ:22/11/2026, Conductor Mobile No: 9000000018, Vehicle No:TN00AB0008, '
        'Route No:700A,Platform No:4.',
    nov,
  ),
  // The bus operator's booking message (9 Dec 2026), on one line. Its
  // sender is not known yet: the owner pasted it.
  Fixture(
    'tnstc_booking',
    'VM-SETCTN-S',
    'TNSTC Corporation:SETC, PNR NO.:T00000009, Passenger Name: Asha K From:CHENNAI KILAMBAKKAM KCBT '
        'To TRICHY, Trip Code:2245KCBTRILB, Journey Date:24/12/2026, Time:22:45, Seat No.:5LB '
        '.Class:NON AC LOWER BERTH SEATER, Boarding at:CHENNAI KALAIGNAR CBT. Please carry your photo ID '
        'during journey. T&C apply.',
    nov,
  ),
  // The same message as it came when pasted, broken over lines.
  Fixture(
    'tnstc_booking_lines',
    'VM-SETCTN-S',
    'TNSTC Corporation:SETC, PNR\nNO.:T00000010, Passenger Name: Asha K From:CHENNAI\nKILAMBAKKAM KCBT To '
        'MADURAI, Trip Code:2130KCBMDULB,\nJourney Date:02/01/2027, Time:21:30, Seat No.:12UB\n.Class:AC '
        'SLEEPER, Boarding at:CHENNAI KALAIGNAR CBT.',
    nov,
  ),
];
