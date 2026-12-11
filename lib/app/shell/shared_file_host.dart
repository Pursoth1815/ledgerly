import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

import '../../core/platform/ticket_files.dart';
import '../../core/routing/route_paths.dart';
import '../../core/travel/travel_engine.dart';
import '../../core/vault/vault_engine.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/travel/travel.dart';

final _log = Logger('app.shared_file');

/// Ticket files (ADR 0010). At start it deletes stored files no trip uses,
/// such as one removed from a ticket, or a ticket deleted, last time; until
/// then Undo can still bring it back. Then it opens a new ticket with a PDF
/// or photo shared from another app, already kept encrypted. While Loopd is
/// locked the file waits on the Kotlin side, and this runs again once it is
/// unlocked.
///
/// It sits inside the shell, so it has a page to open the sheet over.
class SharedFileHost extends ConsumerStatefulWidget {
  const SharedFileHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SharedFileHost> createState() => _SharedFileHostState();
}

class _SharedFileHostState extends ConsumerState<SharedFileHost> {
  late final AppLifecycleListener _lifecycle;
  late final Future<void> _swept;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _take);
    _swept = _sweep();
    WidgetsBinding.instance.addPostFrameCallback((_) => _take());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Once per start, before a shared file is taken: Kotlin keeps the one
  /// still waiting. Tickets and the Vault share the file store (ADR 0010),
  /// so both keep their files; if either list cannot be read, nothing is
  /// deleted.
  Future<void> _sweep() async {
    final files = ref.read(ticketFilesProvider);
    if (!files.isAvailable) return;
    try {
      final tickets = await ref.read(travelEngineProvider).fileIds();
      final vault = await ref.read(vaultEngineProvider).fileIds();
      await files.keepOnly({...tickets, ...vault});
    } on Object catch (error) {
      _log.warning('sweep_failed type=${error.runtimeType}');
    }
  }

  Future<void> _take() async {
    await _swept;
    // After the lock has had its turn to come back.
    await Future<void>.delayed(Duration.zero);
    final files = ref.read(ticketFilesProvider);
    if (!mounted || !files.isAvailable || ref.read(appLockProvider).locked) return;
    final SharedTicketFile? shared;
    try {
      shared = await files.takeShared();
    } on Object catch (error) {
      _log.warning('take_failed type=${error.runtimeType}');
      return;
    }
    if (shared == null || !mounted) return;
    if (shared.failure case final failure?) {
      showLoopdToast(context, ticketFileFailureText(failure));
      return;
    }
    if (shared.file case final file?) {
      GoRouter.of(context).go(RoutePaths.travel);
      await showTripSheet(context, file: file);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appLockProvider.select((lock) => lock.locked), (_, locked) {
      if (!locked) _take();
    });
    return widget.child;
  }
}
