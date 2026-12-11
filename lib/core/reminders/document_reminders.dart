import 'dart:async';

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../platform/journey_platform.dart';
import '../platform/platform_api.g.dart';
import '../vault/vault_engine.dart';
import '../vault/vault_types.dart';

part 'document_reminders.g.dart';

final _log = Logger('core.document_reminders');

/// The expiry reminder's time: 9:00 am (owner, 11 Dec 2026).
const documentNoticeMinute = 9 * 60;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _date(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// The expiry reminders for [documents] (mockup V10, `VaultExpiry.dc.html`):
/// one for each document with an expiry date from [today] on. Kotlin works
/// out the day it comes: 14 days before, or the next morning when that day
/// has passed.
List<DocumentNotice> documentNotices(List<VaultDocument> documents, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  return [
    for (final document in documents)
      if (document.expiresOn case final expires? when !expires.isBefore(day)) _notice(document, expires),
  ];
}

DocumentNotice _notice(VaultDocument document, DateTime expires) {
  final remind = DateTime(expires.year, expires.month, expires.day - VaultRules.remindDaysBefore);
  // At most 14 days away when it comes, so the year is never needed.
  final expiresText = '${expires.day} ${_months[expires.month - 1]}';
  return DocumentNotice(
    documentId: document.id,
    date: _date(remind),
    expires: _date(expires),
    minute: documentNoticeMinute,
    name: document.name,
    expiresText: expiresText,
    version: '${document.name}\u0001$expiresText',
  );
}

/// Keeps Kotlin's expiry reminders the same as the Vault's documents (ADR
/// 0008), as the journey reminders do: every time the documents change, it
/// sends them all. Kotlin sets an alarm clock and shows each reminder then,
/// even while Loopd is closed. A document deleted, or without an expiry date
/// any more, is left out, and its reminder is taken away.
class DocumentReminders {
  DocumentReminders(this._platform, this._vault, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final JourneyPlatform _platform;
  final VaultEngine _vault;
  final DateTime Function() _clock;
  StreamSubscription<List<VaultDocument>>? _watching;
  String? _sent;

  /// Starts sending; again does nothing.
  void start() {
    if (!_platform.isAvailable || _watching != null) return;
    _watching = _vault.watchDocuments().listen(
      (documents) => unawaited(_send(documentNotices(documents, _clock()))),
      onError: (Object error) => _log.warning('watch_failed type=${error.runtimeType}'),
    );
  }

  Future<void> _send(List<DocumentNotice> notices) async {
    final key = [for (final notice in notices) '${notice.documentId}:${notice.date}:${notice.version}'].join(',');
    if (key == _sent) return;
    _sent = key;
    try {
      await _platform.syncDocuments(notices);
    } on Object catch (error) {
      _sent = null;
      _log.warning('sync_failed type=${error.runtimeType}');
    }
  }

  Future<void> stop() async {
    await _watching?.cancel();
    _watching = null;
    _sent = null;
  }
}

@Riverpod(keepAlive: true)
DocumentReminders documentReminders(Ref ref) {
  final reminders = DocumentReminders(ref.watch(journeyPlatformProvider), ref.watch(vaultEngineProvider));
  ref.onDispose(reminders.stop);
  return reminders;
}
