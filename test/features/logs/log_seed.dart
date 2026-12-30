import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/logging/log_store.dart';

/// 30 Dec 2026, 21:30: the "now" of the Export logs tests.
final logsNow = DateTime(2026, 12, 30, 21, 30);

/// A made-up log: 2 lines today, 5 this week and 6 in all.
LogStore seededLogs() {
  final folder = Directory.systemTemp.createTempSync('loopd_logs');
  addTearDown(() => folder.deleteSync(recursive: true));
  for (final (at, part, text) in [
    ('2026-12-10 08:00:00', LogPart.app, 'database opened schema=36 new=false'),
    ('2026-12-28 08:00:00', LogPart.app, 'errors uncaught | StateError | package:loopd/app/app.dart:1:2'),
    ('2026-12-29 02:00:10', LogPart.backup, 'backup backup_done'),
    ('2026-12-29 14:02:11', LogPart.sms, 'sms_scan scan_done read=3 added=1 matched=0'),
    ('2026-12-30 09:15:00', LogPart.sms, 'capture_inbox ingested read=2 added=1 matched=1'),
    ('2026-12-30 21:30:00', LogPart.reminders, 'posted kind=ticket'),
  ]) {
    LogStore(folder, clock: () => DateTime.parse(at)).add(part, text);
  }
  return LogStore(folder, clock: () => logsNow);
}
