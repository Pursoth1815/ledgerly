import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/travel/travel_engine.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/tickets_providers.dart';
import 'tickets_parts.dart';
import 'trip_sheet.dart';

/// A planned trip (mockup `PlannedTrip.dc.html`, T3): the route on a dashed
/// pass, when to book, and the way to add the ticket. Once it has its
/// ticket, or is deleted, the page closes.
class PlannedTripPage extends ConsumerStatefulWidget {
  const PlannedTripPage({required this.tripId, this.addTicket = false, this.clock = DateTime.now, super.key});

  final String tripId;

  /// Opens the sheet to add the ticket once the trip is loaded, as I booked
  /// it on the Book by reminder does (T9).
  final bool addTicket;
  final DateTime Function() clock;

  static const editKey = ValueKey('planned-edit');
  static const bookedKey = ValueKey('planned-booked');
  static const deleteKey = ValueKey('planned-delete');

  @override
  ConsumerState<PlannedTripPage> createState() => _PlannedTripPageState();
}

class _PlannedTripPageState extends ConsumerState<PlannedTripPage> {
  bool _closing = false;
  late bool _addTicket = widget.addTicket;

  @override
  void didUpdateWidget(PlannedTripPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // I booked it again, on the page already open.
    if (widget.addTicket && !oldWidget.addTicket) _addTicket = true;
  }

  /// I booked it from the notification: the sheet, once.
  void _openAddTicket(Trip trip) {
    _addTicket = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showTripSheet(context, trip: trip, addTicket: true, clock: widget.clock);
    });
  }

  /// Leaves once the trip is no longer a planned trip.
  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  Future<void> _delete(Trip trip) async {
    final travel = ref.read(travelEngineProvider);
    final gone = await travel.delete(trip.id);
    if (!mounted) return;
    showLoopdToast(
      context,
      'Deleted planned trip',
      action: 'Undo',
      onAction: () => travel.restore(gone),
      kind: LoopdToastKind.deleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = widget.clock();
    final tripAsync = ref.watch(tripProvider(widget.tripId));
    final trip = tripAsync.value;
    if (tripAsync.hasValue && (trip == null || !trip.planned)) _close();
    if (_addTicket && trip != null && trip.planned) _openAddTicket(trip);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            LoopdSpace.gutter,
            LoopdSpace.xl,
            LoopdSpace.gutter,
            116 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Row(
              children: [
                LoopdRoundButton(
                  icon: Icons.arrow_back_rounded,
                  label: 'Back',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: Text(
                    trip == null ? '' : '${tripDay(trip.date, now)} · ${awayText(trip.date, now)}',
                    textAlign: TextAlign.center,
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                  ),
                ),
                LoopdRoundButton(
                  key: PlannedTripPage.editKey,
                  icon: Icons.edit_outlined,
                  label: 'Edit trip',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: trip == null ? null : () => showTripSheet(context, trip: trip, clock: widget.clock),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.xl),
            if (tripAsync.hasError)
              const LoopdErrorNote('This trip could not be loaded. Go back and open it again.')
            else if (trip != null && trip.planned)
              ..._body(context, trip, now),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, Trip trip, DateTime now) {
    final c = context.colors;
    Widget place(String code, CrossAxisAlignment align) => Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: align == CrossAxisAlignment.start ? Alignment.centerLeft : Alignment.centerRight,
        child: Text(code, style: LoopdType.display.copyWith(color: c.textPrimary, fontSize: 40, letterSpacing: -1)),
      ),
    );
    final kind = trip.kind == TripKind.train ? 'train' : 'bus';
    final placed = trip.from.isNotEmpty && trip.to.isNotEmpty;
    return [
      Semantics(
        container: true,
        label: 'Planned $kind trip, ${placed ? '${trip.from} to ${trip.to}' : trip.route}, no ticket yet',
        child: ExcludeSemantics(
          child: CustomPaint(
            foregroundPainter: LoopdDashedBorder(c.line, 26),
            child: Padding(
              padding: const EdgeInsets.all(LoopdSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      TripIcon(kind: trip.kind, color: c.textSecondary, size: 18),
                      const SizedBox(width: LoopdSpace.sm),
                      Flexible(
                        child: Text(
                          'PLANNED · NO TICKET YET',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.caption.copyWith(color: c.textSecondary, letterSpacing: 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      place(placed ? trip.from : trip.route, CrossAxisAlignment.start),
                      if (placed) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm),
                          child: Icon(Icons.arrow_forward_rounded, size: 32, color: c.textMuted),
                        ),
                        place(trip.to, CrossAxisAlignment.end),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: LoopdSpace.xl),
      MergeSemantics(
        child: Container(
          padding: const EdgeInsets.all(LoopdSpace.lg),
          decoration: BoxDecoration(color: c.lendingTint, borderRadius: BorderRadius.circular(LoopdRadius.cardLarge)),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: c.lending, borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.calendar_month_outlined, size: 22, color: c.onAccent),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book by ${tripDay(trip.bookBy ?? trip.date, now)}',
                      style: LoopdType.heading.copyWith(color: c.textPrimary, fontSize: 16),
                    ),
                    Text(
                      bookByReminderText(trip),
                      style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: LoopdSpace.xl),
      Semantics(
        container: true,
        child: LoopdButton(
          key: PlannedTripPage.bookedKey,
          label: 'I booked it · add the ticket',
          accent: c.travel,
          onTap: () => showTripSheet(context, trip: trip, addTicket: true, clock: widget.clock),
        ),
      ),
      const SizedBox(height: LoopdSpace.md),
      Text(
        'Add the ticket and its departure time, and the four journey reminders start.',
        style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
      ),
      const SizedBox(height: LoopdSpace.xl),
      Semantics(
        container: true,
        child: TintButton(
          key: PlannedTripPage.deleteKey,
          label: 'Delete planned trip',
          color: c.danger,
          tint: c.dangerTint,
          onTap: () => _delete(trip),
        ),
      ),
    ];
  }
}
