import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderObserver, ProviderObserverContext;
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:logging/logging.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../capture_inbox/capture_types.dart' show InboxException;
import '../errors/app_exception.dart';
import 'log_redaction.dart';
import 'log_store.dart';

final _log = Logger('app.errors');
final _own = RegExp(r'^(app|core|features|profile|wellbeing)\.');

/// Configures `package:logging` for the whole app (ADR 0014).
///
/// Code logs events with safe fields only, for example
/// `Logger('core.database').info('opened schema=1')`. Errors are written as
/// their type, never their message, because messages can carry data.
/// Lines go to [store], the log on this phone, and to the debug console in
/// debug builds ([kDebugMode]).
void configureLogging(LogStore store) {
  store.tidy();
  Logger.root.level = Level.INFO;
  Logger.root.onRecord.listen((record) {
    if (kDebugMode) debugPrint(formatLogRecord(record));
    // Only Loopd's own lines are known to be safe, not a package's.
    if (_own.hasMatch(record.loggerName)) store.add(LogPart.of(record.loggerName), formatStoredRecord(record));
  });

  // An error nothing caught: its type, and where in Loopd it happened.
  final present = FlutterError.onError;
  FlutterError.onError = (details) {
    _log.severe('uncaught', details.exception, details.stack);
    present?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _log.severe('uncaught', error, stack);
    // Not handled: Flutter still reports it as before.
    return false;
  };
}

/// One redacted line for [record].
String formatLogRecord(LogRecord record) =>
    redactSensitive('${record.level.name} ${record.loggerName}: ${record.message}${_error(record)}');

/// [record] in the log on this phone, which has its own time and part: the
/// end of the logger's name, the event, and for an error its type and place.
String formatStoredRecord(LogRecord record) {
  final place = RegExp(r'package:loopd/[^\s)]+').firstMatch('${record.stackTrace ?? ''}')?[0];
  final event = redactSensitive('${record.loggerName.split('.').last} ${record.message}${_error(record)}');
  return place == null ? event : '$event | $place';
}

String _error(LogRecord record) => record.error == null ? '' : ' | ${errorName(record.error!)}';

/// An error's type and, where it has one, its code. Never its message, which
/// can carry data.
String errorName(Object error) => switch (error) {
  // These two write only their own type and code.
  AppException() || InboxException() => '$error',
  PlatformException(:final code) => 'PlatformException($code)',
  SqliteException(:final extendedResultCode) => 'SqliteException($extendedResultCode)',
  // The database's own isolate sends its errors wrapped.
  DriftRemoteException(:final remoteCause) => errorName(remoteCause),
  _ => '${error.runtimeType}',
};

/// Logs what a screen's data failed with: the screen shows only that it
/// could not load.
final class LogObserver extends ProviderObserver {
  const LogObserver();

  @override
  void providerDidFail(ProviderObserverContext context, Object error, StackTrace stackTrace) {
    // One that fails only because another did: that one is logged.
    if (error is ProviderException) return;
    _log.warning('provider_failed name=${context.provider.name}', error, stackTrace);
  }
}
