import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

import '../../core/database/app_database.dart';
import '../../core/platform/ticket_files.dart';
import '../../core/routing/route_paths.dart';
import '../../core/settings/parking_setting.dart';
import '../../core/settings/profile_photo_setting.dart';
import '../../core/shows/shows_engine.dart';
import '../../core/travel/travel_engine.dart';
import '../../core/vault/vault_engine.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/capture/capture.dart';
import '../../features/tickets/tickets.dart';
import '../../features/vault/vault.dart';

final _log = Logger('app.shared_file');

/// Stored files (ADR 0010). At start it deletes stored files no trip or
/// document uses, such as one removed from a ticket, or a ticket or document
/// deleted, last time; until then Undo can still bring it back. Then, for a
/// PDF or photo shared from another app, already kept encrypted, it asks
/// Ticket or Document (mockup V9): Ticket opens Add trip with the file,
/// Document the Vault's Add a document. While Loopd is locked the file waits
/// on the Kotlin side, and this runs again once it is unlocked.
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
  /// still waiting. Tickets, the Vault, shows, the profile picture and the
  /// parked spot share the file store (ADR 0010), so all keep their files; if
  /// any list cannot be read, nothing is deleted.
  Future<void> _sweep() async {
    final files = ref.read(ticketFilesProvider);
    if (!files.isAvailable) return;
    try {
      final tickets = await ref.read(travelEngineProvider).fileIds();
      final vault = await ref.read(vaultEngineProvider).fileIds();
      final shows = await ref.read(showsEngineProvider).fileIds();
      final photo = await ProfilePhotoStore(ref.read(appDatabaseProvider)).load();
      final parked = await ParkingStore(ref.read(appDatabaseProvider)).load();
      await files.keepOnly({...tickets, ...vault, ...shows, ?photo?.id, ?parked?.photo?.id});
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
    final SharedFile? shared;
    try {
      shared = await files.takeShared();
    } on Object catch (error) {
      _log.warning('take_failed type=${error.runtimeType}');
      return;
    }
    if (shared == null || !mounted) return;
    if (shared.failure case final failure?) {
      showLoopdToast(context, ticketFileFailureText(failure), kind: LoopdToastKind.problem);
      return;
    }
    final file = shared.file;
    if (file == null) return;
    final saveAs = await showSaveFileToLoopdSheet(context, file: file);
    if (!mounted) return;
    switch (saveAs) {
      case SaveAs.ticket:
        GoRouter.of(context).go(RoutePaths.tickets);
        await showTripSheet(context, file: file.ticket);
      case SaveAs.document:
        await showAddDocumentSheet(context, shared: (file: file.document, name: file.name));
      case _:
        // Closed: nothing is saved, and the file goes at the next start.
        return;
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
