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
];
