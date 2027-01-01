import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/journey_platform.dart';
import '../../../core/platform/ticket_files.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/travel/travel_engine.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'bus_ticket.dart';
import 'providers/tickets_providers.dart';
import 'ticket_reminders.dart';
import 'ticket_tone.dart';
import 'tickets_parts.dart';
import 'train_ticket.dart';
import 'trip_sheet.dart';

/// A ticket's details (mockup `Ticket.dc.html`, 6b for a train and 6c for a
/// bus): the pass, the PNR and Show ticket, with Edit at the top. What only
/// the ticket SMS carries is shown once it has come (Travel part 4c): the
/// chart status and the boarding note for a train; the platform, the bus
/// number and the conductor, with Call conductor, for a bus. Under it, the
/// two journey reminders while the trip is to come. Show ticket opens the
/// attached PDF or photo; with none attached, the button attaches one. Once
/// the ticket is deleted the page closes.
class TicketPage extends ConsumerStatefulWidget {
  const TicketPage({required this.tripId, this.clock = DateTime.now, super.key});

  final String tripId;
  final DateTime Function() clock;

  static const editKey = ValueKey('ticket-edit');
  static const arrivalKey = ValueKey('ticket-arrival');
  static const showKey = ValueKey('ticket-show');
  static const attachKey = ValueKey('ticket-attach');
  static const callKey = ValueKey('ticket-call');

  @override
  ConsumerState<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends ConsumerState<TicketPage> {
  bool _closing = false;

  /// Leaves once the ticket is gone.
  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  bool _attaching = false;
  String? _fileError;

  /// Picks the ticket PDF or photo and attaches it at once.
  Future<void> _attach(Trip trip) async {
    setState(() {
      _attaching = true;
      _fileError = null;
    });
    try {
      final file = await ref.read(ticketFilesProvider).pick();
      if (file != null) await ref.read(travelEngineProvider).setFile(trip.id, file);
    } on FileException catch (error) {
      if (mounted) setState(() => _fileError = ticketFileFailureText(error.failure));
    } on TravelException {
      // Deleted meanwhile: the page closes.
    } finally {
      if (mounted) setState(() => _attaching = false);
    }
  }

  Future<void> _pickArrival(Trip trip) async {
    final minute = trip.arriveMinute ?? trip.departMinute ?? 0;
    final time = await showTimePicker(
      context: context,
      helpText: 'Arrival time',
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (time == null || !mounted) return;
    await ref.read(travelEngineProvider).setArrival(trip.id, time.hour * 60 + time.minute);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = widget.clock();
    final tripAsync = ref.watch(tripProvider(widget.tripId));
    final trip = tripAsync.value;
    if (tripAsync.hasValue && (trip == null || trip.planned)) _close();
    final tone = trip == null ? null : ticketTone(c, trip);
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                  ),
                ),
                LoopdRoundButton(
                  key: TicketPage.editKey,
                  icon: Icons.edit_outlined,
                  label: 'Edit ticket',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: trip == null ? null : () => showTripSheet(context, trip: trip, clock: widget.clock),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.xl),
            if (tripAsync.hasError)
              const LoopdErrorNote('This ticket could not be loaded. Go back and open it again.')
            else if (trip != null && tone != null && !trip.planned) ...[
              if (trip.kind == TripKind.train)
                TrainTicket(trip: trip, now: now, onArrival: () => _pickArrival(trip))
              else
                BusTicket(trip: trip, now: now, onArrival: () => _pickArrival(trip)),
              const SizedBox(height: LoopdSpace.xl),
              if (trip.extras.boardingFrom case final from? when trip.kind == TripKind.train) ...[
                _BoardingNote('Boarding allowed from $from only · from the railway SMS', tone),
                const SizedBox(height: LoopdSpace.xl),
              ],
              if (trip.kind == TripKind.bus &&
                  (trip.extras.conductorPhone != null || (expectsBusSms(trip) && trip.isUpcoming(now)))) ...[
                _Conductor(
                  tone: tone,
                  phone: trip.extras.conductorPhone,
                  onCall: ref.read(journeyPlatformProvider).isAvailable
                      ? (phone) => ref.read(journeyPlatformProvider).dial(phone)
                      : null,
                ),
                const SizedBox(height: LoopdSpace.xl),
              ],
              // Show ticket opens the ticket's own PDF or photo; the pass
              // above already says the rest (owner, 7 Dec 2026: no Big pass).
              if (_attaching)
                TicketFileLoading(colour: tone.accent, tint: tone.tint)
              else if (trip.file != null)
                LoopdButton(
                  key: TicketPage.showKey,
                  label: 'Show ticket',
                  accent: tone.solid,
                  foreground: onTicketSolid,
                  onTap: () => context.push(RoutePaths.showTicket(trip.id)),
                )
              else if (ref.read(ticketFilesProvider).isAvailable)
                LoopdDashedButton(
                  key: TicketPage.attachKey,
                  label: 'Attach the ticket PDF or photo',
                  color: tone.accent,
                  onTap: () => _attach(trip),
                ),
              if (_fileError case final error?) ...[const SizedBox(height: LoopdSpace.md), LoopdErrorNote(error)],
              if (ref.watch(exactAlarmsProvider).value case final exact? when trip.isUpcoming(now)) ...[
                const SizedBox(height: LoopdSpace.xxl),
                TicketReminders(trip: trip, exact: exact, tone: tone),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// A 10-digit PNR in groups, as printed: "410 000 0001". Anything else as
/// typed.
String referenceText(String reference) => RegExp(r'^\d{10}$').hasMatch(reference)
    ? '${reference.substring(0, 3)} ${reference.substring(3, 6)} ${reference.substring(6)}'
    : reference;

/// Whether a travel-day SMS with the bus number, platform and conductor is
/// to come: only TNSTC's is read so far. The bus form no longer asks for the
/// operator (owner, 9 Dec 2026), so a ticket with none counts when its PNR
/// looks like TNSTC's, such as T00000009.
bool expectsBusSms(Trip trip) {
  if (trip.kind != TripKind.bus) return false;
  final operator = trip.operator?.trim().toUpperCase() ?? '';
  // SETC is TNSTC's long-distance service, booked on the same site.
  if (operator.isNotEmpty) return operator == 'TNSTC' || operator == 'SETC';
  return _tnstcPnr.hasMatch(trip.reference?.trim() ?? '');
}

/// Whether the bus is TNSTC's or SETC's, whose seat plans Loopd knows.
bool isTnstcTicket(Trip trip) => expectsBusSms(trip) || _tnstcPnr.hasMatch(trip.reference?.trim() ?? '');

final _tnstcPnr = RegExp(r'^[A-Z]\d{6,12}$', caseSensitive: false);

/// What a ticket's pass lists under the route: coach, seat, berth and class
/// for a train; route, seat, platform and bus number for a bus (6c). Only
/// what is known, except that a TNSTC bus still to come says its number
/// comes "On the day".
List<(String, String)> ticketCells(Trip trip, DateTime now) => trip.kind == TripKind.train
    ? [
        if (trip.coach case final coach?) ('Coach', coach),
        if (trip.seat case final seat?) ('Seat', seat),
        if (trip.berth case final berth?) ('Berth', berth),
        if (trip.travelClass case final travelClass?) ('Class', travelClass),
      ]
    : [
        if (trip.number case final number?) ('Route', number),
        if (trip.seat case final seat?) ('Seat', seat),
        if (trip.extras.platform case final platform?) ('Platform', platform),
        if (trip.extras.vehicle case final vehicle?)
          ('Bus no.', vehicle)
        else if (expectsBusSms(trip) && trip.isUpcoming(now))
          ('Bus no.', 'On the day'),
      ];

/// A conductor's phone as it is read out: "90000 00001".
String phoneText(String phone) => phone.length == 10 ? '${phone.substring(0, 5)} ${phone.substring(5)}' : phone;

/// Where boarding is allowed from, when the railway SMS names another
/// station than the start (6b).
class _BoardingNote extends StatelessWidget {
  const _BoardingNote(this.text, this.tone);

  final String text;
  final TicketTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.md),
      decoration: BoxDecoration(color: tone.tint, borderRadius: BorderRadius.circular(16)),
      child: Text(
        text,
        style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
      ),
    );
  }
}

/// A bus's conductor (6c): the phone from the travel-day SMS, with Call
/// conductor, which opens the dialer. Until the SMS comes, what it will
/// bring.
class _Conductor extends StatelessWidget {
  const _Conductor({required this.phone, required this.onCall, required this.tone});

  final TicketTone tone;
  final String? phone;

  /// Null where the dialer can't be opened.
  final void Function(String phone)? onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = this.phone;
    final call = onCall;
    return Container(
      padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 14, 14, 14),
      decoration: BoxDecoration(color: tone.tint, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Conductor', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    phone == null ? 'Number and bus details arrive by SMS on travel day' : phoneText(phone),
                    style: phone == null
                        ? LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500)
                        : LoopdType.bodyStrong.copyWith(
                            color: c.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          // Waits for the number: faded until the SMS comes.
          Opacity(
            opacity: phone == null || call == null ? 0.4 : 1,
            child: LoopdRoundButton(
              key: TicketPage.callKey,
              icon: Icons.call_rounded,
              label: 'Call conductor',
              background: tone.solid,
              foreground: onTicketSolid,
              onTap: phone == null || call == null ? null : () => call(phone),
            ),
          ),
        ],
      ),
    );
  }
}
