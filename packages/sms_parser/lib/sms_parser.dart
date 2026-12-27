/// Reads Indian bank transaction SMS (proposal section 5), and train and bus
/// ticket SMS (section 7). Pure Dart: no Flutter, no database, no network,
/// and no message text is stored here.
library;

export 'src/email.dart' show looksLikeEmail;
export 'src/identity.dart' show smsIdentity;
export 'src/model.dart';
export 'src/parse.dart' show parseEmail, parsePasted, parseSms, parseUpcomingDebit;
export 'src/pattern.dart' show SmsPatternPart, smsPattern, smsPatternIdentity;
export 'src/sender.dart' show isPromotional, senderCode;
export 'src/ticket.dart' show ParsedTicket, TicketSmsKind, TrainSeat, parsePastedTicket, parseTicketSms;
export 'src/ticket_pdf.dart' show TicketFromPdf, TicketPdfKind, parseTicketPdf;
