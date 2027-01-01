import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/ticket_inbox.dart';
import '../../../core/shows/show_types.dart';
import '../../../core/shows/shows_engine.dart';

/// Deletes every card that waits in the Review Inbox, told by voice or typed
/// (owner, 1 Jan 2027). Saves nothing. [undo] brings all of them back.
///
/// Two messages that may be one payment stay, as on their own card: one of
/// them may be real spending. [kept] counts those.
Future<({int cleared, int kept, Future<void> Function() undo})> clearWaiting(ProviderContainer container) async {
  final inbox = container.read(captureInboxEngineProvider);
  final tickets = container.read(ticketInboxProvider);
  final shows = container.read(showsEngineProvider);
  final view = await inbox.view();
  final back = <Future<void> Function()>[];
  var kept = view.same.length;

  Future<void> clear(Future<Future<void> Function()> Function() delete) async {
    try {
      back.add(await delete());
    } on InboxException {
      // Dealt with elsewhere in the meantime.
    }
  }

  for (final item in view.items) {
    await clear(() async {
      await (item.state == InboxState.notSpending ? inbox.dismiss(item.id) : inbox.deleteItem(item.id));
      return () => inbox.restore(item.id);
    });
  }
  for (final pair in view.pairs) {
    if (pair.isSure) {
      await clear(() async {
        final dismissed = await inbox.dismissPair(pair);
        return () => inbox.restorePair(pair, dismissed);
      });
    } else if (pair.into == null) {
      await clear(() async {
        await inbox.deleteItem(pair.out.id);
        return () => inbox.restore(pair.out.id);
      });
    } else {
      kept++;
    }
  }
  for (final ticket in view.tickets) {
    await clear(() async {
      await tickets.delete(ticket.id);
      return () => tickets.restore(ticket.id);
    });
  }
  for (final show in view.shows) {
    await clear(() async {
      final was = await shows.setStatus(show.id, ShowStatus.deleted);
      return () async {
        if (was != null) await shows.setStatus(show.id, was);
      };
    });
  }
  return (
    cleared: back.length,
    kept: kept,
    undo: () async {
      for (final one in back) {
        await one();
      }
    },
  );
}
