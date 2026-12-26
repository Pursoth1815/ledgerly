import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../core/capture_inbox/bank_emails.dart';
import '../core/capture_inbox/bank_mailboxes.dart';
import '../core/capture_inbox/capture_inbox_engine.dart';
import '../core/capture_inbox/payment_notifier.dart';
import '../core/capture_inbox/sms_scanner.dart';
import '../core/ledger/ledger_types.dart';
import '../core/planner/planner_types.dart';
import '../core/planner/tasks_engine.dart';
import '../features/accounts/accounts.dart';
import '../features/app_lock/app_lock.dart';
import 'config/app_config.dart';

final _log = Logger('app.sms');

/// Reads new SMS each time Loopd starts and each time it comes back to the
/// screen (ADR 0007). HiOS freezes Loopd soon after it leaves the screen, so
/// the receiver cannot be relied on; this makes sure nothing is missed. It
/// does nothing until SMS capture is turned on, and never in the store
/// build.
///
/// Then it fetches new bank emails from each connected Gmail mailbox
/// (Phase 6, ADR 0019), after the SMS so a payment told by both waits once,
/// as the SMS's card. The mail is fetched by itself only when Loopd starts;
/// after that the owner pulls Today down to fetch it, or taps Check now
/// (owner, 13 Dec 2026: coming back to Loopd fetched it too often). The one
/// exception is a late Agenda payment, once a day (owner, 26 Dec 2026).
///
/// It also matches the waiting payments again whenever an account or card is
/// added, changed or removed (owner, 29 Nov 2026), so a payment read before
/// its card was saved does not stay unknown.
class SmsAutoScan extends ConsumerStatefulWidget {
  const SmsAutoScan({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SmsAutoScan> createState() => _SmsAutoScanState();
}

class _SmsAutoScanState extends ConsumerState<SmsAutoScan> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _scan(mail: false));
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan(mail: true));
  }

  Future<void> _scan({required bool mail}) async {
    if (ref.read(appConfigProvider).distribution != Distribution.personal) return;
    try {
      await ref.read(smsScannerProvider).scan();
    } on PlatformException catch (error) {
      _log.warning('scan_failed code=${error.code}');
    }
    // First, so closing Loopd straight away never announces them later. Not
    // while it is locked or has left the screen: the owner has not seen them.
    if (mounted &&
        !ref.read(appLockProvider).locked &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      try {
        await ref.read(paymentNoticesProvider).markSeen();
      } on PlatformException catch (error) {
        _log.warning('mark_seen_failed code=${error.code}');
      }
    }
    if (mounted) await _rematch();
    if (mounted && (mail || await _paymentLate())) await _checkMail();
  }

  /// Whether the Agenda is about to say "Not seen yet", and Gmail was not
  /// read today: it is read first, even when Loopd only comes back to the
  /// screen (owner, 26 Dec 2026).
  Future<bool> _paymentLate() async {
    if (!ref.read(bankEmailsAvailableProvider)) return false;
    try {
      final now = DateTime.now();
      final late = TaskLists.notSeen(await ref.read(tasksEngineProvider).tasks(), now).isNotEmpty;
      return late && mounted && (await ref.read(mailboxViewsProvider.future)).any((view) => view.isUnreadOn(now));
    } on Exception catch (error) {
      _log.warning('payment_late_failed ${error.runtimeType}');
      return false;
    }
  }

  Future<void> _checkMail() async {
    if (!ref.read(bankEmailsAvailableProvider)) return;
    try {
      await ref.read(mailboxViewsProvider.notifier).check(onOpen: true);
    } on Exception catch (error) {
      _log.warning('mail_check_failed ${error.runtimeType}');
    }
  }

  Future<void> _rematch() async {
    try {
      await ref.read(captureInboxEngineProvider).rematch();
    } on Exception catch (error) {
      _log.warning('rematch_failed ${error.runtimeType}');
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Any change to the accounts or cards: match the waiting payments again.
    for (final kind in const [AccountKind.bank, AccountKind.creditCard]) {
      ref.listen(accountsOfKindProvider(kind), (previous, next) {
        if (previous?.value != null && next.hasValue) _rematch();
      });
    }
    return widget.child;
  }
}
