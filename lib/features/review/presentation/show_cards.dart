import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/shows/show_types.dart';
import '../../../core/shows/shows_engine.dart';
import '../../../design_system/components/loopd_toast.dart';
import 'review_parts.dart';

/// Saves a show found in an email to Tickets, or takes it out of the inbox,
/// with Undo. The email says everything a ticket needs, so there is nothing
/// to review. Says whether it is done.
Future<bool> moveShow(BuildContext context, WidgetRef ref, ShowTicket show, ShowStatus to) async {
  final shows = ref.read(showsEngineProvider);
  final was = await shows.setStatus(show.id, to);
  if (was == null || !context.mounted) return was != null;
  showLoopdToast(
    context,
    to == ShowStatus.saved ? 'Saved ${show.title} to Tickets' : 'Deleted the show ticket',
    action: 'Undo',
    onAction: () => undoInboxAction(context, () => shows.setStatus(show.id, was)),
    kind: to == ShowStatus.saved ? LoopdToastKind.done : LoopdToastKind.deleted,
  );
  return true;
}
