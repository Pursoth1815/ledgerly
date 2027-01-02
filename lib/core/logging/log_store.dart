import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'log_redaction.dart';

part 'log_store.g.dart';

/// The parts of Export logs (mockup 10h). [tag] is how a line is marked;
/// Kotlin writes the same tags (`BackgroundRunLog.kt`).
enum LogPart {
  /// What went wrong, whichever part it was in: see [_isError].
  error('ERROR'),
  sms('SMS'),
  reminders('REMIND'),
  backup('BACKUP'),
  app('APP');

  const LogPart(this.tag);

  final String tag;

  /// The part a logger's lines belong to.
  static LogPart of(String logger) => switch (logger) {
    'core.sms_scan' ||
    'core.capture_inbox' ||
    'core.ticket_inbox' ||
    'core.bank_mail' ||
    'core.payment_notices' ||
    'app.sms' ||
    'app.payment_notices' => sms,
    'core.journey_reminders' ||
    'core.task_reminders' ||
    'core.document_reminders' ||
    'core.card_bills' ||
    'app.journeys' => reminders,
    'core.backup' => backup,
    _ => app,
  };
}

/// One line of the log: "2026-12-30 14:02:11 SMS    scan_done read=3".
typedef LogLine = ({String day, String time, LogPart part, String text});

/// The log on this phone (ADR 0014): events and times only, one file a day,
/// kept for [keepDays]. Plain files outside the database, so a database that
/// can't open is still logged. They are never in a backup, and leave the
/// phone only as the file the owner exports.
class LogStore {
  LogStore(this.folder, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const keepDays = 30;

  /// One day never grows past this, whatever goes wrong.
  static const _maxDayBytes = 512 * 1024;

  final Directory folder;
  final DateTime Function() _clock;

  /// Adds [text] now, before anything else runs, so a crash right after it
  /// still leaves it. A line that can't be written is dropped.
  void add(LogPart part, String text) {
    try {
      final at = _clock().toString().substring(0, 19);
      final file = File(p.join(folder.path, '${at.substring(0, 10)}-app.log'));
      folder.createSync(recursive: true);
      if (file.existsSync() && file.lengthSync() > _maxDayBytes) return;
      file.writeAsStringSync('$at ${part.tag.padRight(6)} ${_oneLine(text)}\n', mode: FileMode.append);
    } on FileSystemException {
      // The log is a diagnostic aid; losing a line must never stop the app.
    }
  }

  /// The last [keepDays] days, oldest first: Dart's lines and Kotlin's.
  List<LogLine> read() {
    final lines = <String>[];
    for (final file in _files()) {
      if (_isKept(file)) lines.addAll(file.readAsLinesSync());
    }
    lines.sort();
    return [
      for (final line in lines)
        if (_line.firstMatch(line) case final found?)
          (
            day: found[1]!,
            time: found[2]!,
            part: _isError.hasMatch(found[4]!)
                ? LogPart.error
                : LogPart.values.firstWhere((part) => part.tag == found[3], orElse: () => LogPart.app),
            // Kotlin's lines pass the same safety net as Dart's.
            text: redactSensitive(found[4]!),
          ),
    ];
  }

  /// Deletes the days past [keepDays]. Run at every start.
  void tidy() {
    try {
      for (final file in _files()) {
        if (!_isKept(file)) file.deleteSync();
      }
    } on FileSystemException {
      // Tried again at the next start.
    }
  }

  /// Whether [day], as in a [LogLine], is one of the last [days], today last.
  bool isWithin(String day, int days) => day.compareTo(_firstDay(days)) >= 0;

  static final _line = RegExp(r'^(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d) (\w+) +(.*)$');

  /// Known by the event's name, so that Kotlin's lines and those written
  /// before count too: every event that failed is named `…_failed`.
  static final _isError = RegExp(
    r'\b(?:uncaught|crashed|key_rejected|\w*failed)(?= |$)|\bended reason=(?:crash|crash_native|froze|start_failed)\b',
  );

  static String _oneLine(String text) => const LineSplitter().convert(text).join(' ');

  Iterable<File> _files() =>
      folder.existsSync() ? folder.listSync().whereType<File>().where((file) => file.path.endsWith('.log')) : const [];

  bool _isKept(File file) => isWithin(p.basename(file.path), keepDays);

  String _firstDay(int days) {
    final now = _clock();
    return DateTime(now.year, now.month, now.day - days + 1).toString().substring(0, 10);
  }
}

/// Opened in `bootstrap()` and injected by overriding this provider.
@Riverpod(keepAlive: true)
LogStore logStore(Ref ref) => throw UnimplementedError('logStoreProvider is overridden in bootstrap');
