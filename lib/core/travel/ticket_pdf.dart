import 'package:sms_parser/sms_parser.dart';

import '../platform/ticket_files.dart';
import 'travel_types.dart';

export 'package:sms_parser/sms_parser.dart' show TicketFromPdf, TicketPdfKind;

/// What reading a ticket PDF gave (mockups T10 to T12).
sealed class TicketPdfReading {
  const TicketPdfReading();
}

/// The ticket the PDF holds.
class TicketPdfRead extends TicketPdfReading {
  const TicketPdfRead(this.ticket);

  final TicketFromPdf ticket;
}

/// A PDF with no text Loopd can read: a scan, a damaged file, or a layout it
/// does not know.
class TicketPdfUnread extends TicketPdfReading {
  const TicketPdfUnread();
}

/// Reads ticket [file] on the phone, with no network (Phase 11, part 1):
/// null for a photo, which is only attached for now (owner, 19 Dec 2026).
Future<TicketPdfReading?> readTicketPdf(TicketFiles files, TicketFile file) async {
  if (file.kind != TicketFileKind.pdf) return null;
  final text = await files.readText(file);
  return switch (text == null ? null : parseTicketPdf(text)) {
    final ticket? => TicketPdfRead(ticket),
    null => const TicketPdfUnread(),
  };
}
