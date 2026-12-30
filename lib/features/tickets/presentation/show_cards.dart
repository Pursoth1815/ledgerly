import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/platform/shared_text.dart';
import '../../../core/shows/show_types.dart';
import '../../../core/shows/shows_engine.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import 'show_ticket.dart';

final _log = Logger('features.tickets');

/// Today's show (mockup 29): the full ticket with Open app under it, on the
/// show's day only. Two shows on one day are one below the other.
class TodayShows extends ConsumerWidget {
  const TodayShows({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shows = showsToday(ref.watch(savedShowsProvider).value ?? const [], clock());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, show) in shows.indexed) ...[
          if (i > 0) const SizedBox(height: LoopdSpace.lg),
          _TicketWithApp(show: show, clock: clock),
        ],
      ],
    );
  }
}

/// Opens [show]'s full ticket, from its card in Tickets.
Future<void> showShowSheet(BuildContext context, ShowTicket show, {DateTime Function() clock = DateTime.now}) =>
    showLoopdSheet(
      context: context,
      builder: (context) => SingleChildScrollView(
        child: _TicketWithApp(show: show, clock: clock),
      ),
    );

class _TicketWithApp extends ConsumerWidget {
  const _TicketWithApp({required this.show, required this.clock});

  final ShowTicket show;
  final DateTime Function() clock;

  /// The app on Android, and the page it opens: the booking's own when its
  /// email told it, else the list of bookings. Never a tracking address
  /// (owner, 28 Dec 2026).
  static (String, String) _address(ShowTicket show) => switch (show.app) {
    ShowApp.bookMyShow => ('com.bt.bms', show.ticketUrl ?? 'https://in.bookmyshow.com/profile/purchase-history'),
    ShowApp.district => ('com.application.zomato.district', 'https://www.district.in/'),
  };

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final (app, page) = _address(show);
    var opened = false;
    try {
      opened = await ref.read(shareApiProvider).openApp(app, page);
    } on PlatformException catch (error, stack) {
      _log.warning('open_app_failed', error, stack);
      // Told below.
    }
    if (!opened && context.mounted) {
      showLoopdToast(context, '${showAppName(show.app)} could not be opened', kind: LoopdToastKind.problem);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShowTicketView(show: show, clock: clock),
        const SizedBox(height: LoopdSpace.md),
        LoopdButton(
          label: 'Open app',
          trailingIcon: Icons.open_in_new_rounded,
          accent: c.surfaceRaised,
          foreground: c.textPrimary,
          onTap: () => _open(context, ref),
        ),
      ],
    );
  }
}
