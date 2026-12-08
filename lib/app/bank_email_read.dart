import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../core/capture_inbox/bank_emails.dart';
import '../core/platform/platform_api.g.dart';

final _log = Logger('app.mail');

/// Reads bank emails from the mail notifications in the tray each time
/// Loopd starts or comes back to the screen, and when a mail notification
/// arrives while it is on screen (Phase 6, ADR 0018). Kotlin lets go of the
/// reader when Loopd leaves the screen. It does nothing until bank emails are
/// turned on, and never in the store build or on iOS.
///
/// Emails become cards in the Review Inbox only: they are never announced
/// as payment notifications (the notifier announces SMS only).
class BankEmailRead extends ConsumerStatefulWidget {
  const BankEmailRead({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<BankEmailRead> createState() => _BankEmailReadState();
}

class _BankEmailReadState extends ConsumerState<BankEmailRead> implements MailEvents {
  late final AppLifecycleListener _lifecycle;
  Timer? _soon;

  /// Read once: the build flavour never changes.
  late final bool _available = ref.read(bankEmailsAvailableProvider);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _read);
    if (_available) MailEvents.setUp(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _read());
  }

  /// A mail notification came, or the reader connected: read the tray once
  /// things settle, as Gmail posts a summary and an update together.
  @override
  void mailChanged() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 600), _read);
  }

  Future<void> _read() async {
    if (!_available || !mounted) return;
    try {
      final read = await ref.read(bankEmailReaderProvider).read();
      if (mounted) ref.read(bankEmailStatusProvider.notifier).set(read.status);
    } on PlatformException catch (error) {
      _log.warning('read_failed code=${error.code}');
    } on Exception catch (error) {
      _log.warning('read_failed ${error.runtimeType}');
    }
  }

  @override
  void dispose() {
    _soon?.cancel();
    if (_available) MailEvents.setUp(null);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
