import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/ticket_inbox.dart';
import '../../../core/capture_inbox/ticket_types.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/platform/ticket_files.dart';
import '../../../core/travel/ticket_pdf.dart';
import '../../../core/travel/travel_engine.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'tickets_parts.dart';

/// What the sheet did, for the toast.
class _TripDone {
  const _TripDone(this.message, {this.deleted});

  final String message;

  /// A deleted trip, which Undo puts back.
  final Trip? deleted;
}

/// Opens the trip sheet (mockups T1 and T2): a new ticket or planned trip,
/// or [trip] to change or delete. With [addTicket], a planned trip gets its
/// ticket and becomes one. [file] is a ticket PDF or photo shared into
/// Loopd, for a new ticket: a PDF is read on the phone and fills the sheet
/// (T10 to T12). [plan] fills in a new planned trip. A toast says what happened, with Undo after a
/// delete.
Future<void> showTripSheet(
  BuildContext context, {
  Trip? trip,
  bool addTicket = false,
  TicketFile? file,
  TripKind? kind,
  TripInput? plan,
  DateTime Function() clock = DateTime.now,
}) async {
  final travel = ProviderScope.containerOf(context, listen: false).read(travelEngineProvider);
  final done = await showLoopdSheet<_TripDone>(
    context: context,
    tall: true,
    builder: (_) => TripSheet(trip: trip, addTicket: addTicket, file: file, kind: kind, plan: plan, clock: clock),
  );
  if (done == null || !context.mounted) return;
  final deleted = done.deleted;
  if (deleted == null) {
    showLoopdToast(context, done.message);
  } else {
    showLoopdToast(
      context,
      done.message,
      kind: LoopdToastKind.deleted,
      action: 'Undo',
      onAction: () => travel.restore(deleted),
    );
  }
}

/// Opens a ticket SMS as "Check this ticket" (mockup T5): the trip sheet
/// filled in from the SMS, and from the saved ticket with the same PNR, which
/// it changes instead of adding a second one. Nothing is saved until Save
/// ticket.
Future<void> showTicketReview(
  BuildContext context,
  TicketDraft draft, {
  DateTime Function() clock = DateTime.now,
}) async {
  final saved = await ProviderScope.containerOf(context, listen: false).read(ticketInboxProvider).savedFor(draft);
  if (!context.mounted) return;
  final done = await showLoopdSheet<_TripDone>(
    context: context,
    tall: true,
    builder: (_) => TripSheet(trip: saved, review: draft, clock: clock),
  );
  if (done == null || !context.mounted) return;
  showLoopdToast(context, done.message);
}

/// One form for a ticket and a planned trip, train or bus. A ticket needs its
/// places, date and time, and a planned trip only its date; the rest is optional.
/// Nothing is saved until Save.
class TripSheet extends ConsumerStatefulWidget {
  const TripSheet({
    this.trip,
    this.addTicket = false,
    this.file,
    this.review,
    this.kind,
    this.plan,
    this.clock = DateTime.now,
    super.key,
  });

  final Trip? trip;
  final bool addTicket;

  /// A ticket SMS to check (mockup T5): the sheet is filled in from it, and
  /// Save ticket takes it out of the Review Inbox. [trip] is then the saved
  /// ticket with its PNR, or null.
  final TicketDraft? review;

  /// A file shared into Loopd, already kept encrypted, for a new ticket.
  final TicketFile? file;

  /// Train or Bus to start on, for a new trip: the Tickets tab's filter.
  final TripKind? kind;

  /// A spoken or typed trip to book, to change before it is saved.
  final TripInput? plan;
  final DateTime Function() clock;

  static const fromKey = ValueKey('trip-from');
  static const toKey = ValueKey('trip-to');
  static const swapKey = ValueKey('trip-swap');
  static const dateKey = ValueKey('trip-date');
  static const timeKey = ValueKey('trip-time');
  static const bookByKey = ValueKey('trip-book-by');
  static const remindKey = ValueKey('trip-remind');
  static const numberKey = ValueKey('trip-number');
  static const classKey = ValueKey('trip-class');
  static const coachKey = ValueKey('trip-coach');
  static const seatKey = ValueKey('trip-seat');
  static const berthKey = ValueKey('trip-berth');
  static const arrivalKey = ValueKey('trip-arrival');
  static const referenceKey = ValueKey('trip-reference');
  static const operatorKey = ValueKey('trip-operator');
  static const boardingKey = ValueKey('trip-boarding');
  static const attachKey = ValueKey('trip-attach');
  static const removeFileKey = ValueKey('trip-remove-file');

  @override
  ConsumerState<TripSheet> createState() => _TripSheetState();
}

class _TripSheetState extends ConsumerState<TripSheet> {
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _number = TextEditingController();
  final _operator = TextEditingController();
  final _class = TextEditingController();
  final _coach = TextEditingController();
  final _seat = TextEditingController();
  final _berth = TextEditingController();
  final _reference = TextEditingController();
  final _boarding = TextEditingController();

  List<TextEditingController> get _fields => [
    _boarding,
    _from,
    _to,
    _number,
    _operator,
    _class,
    _coach,
    _seat,
    _berth,
    _reference,
  ];

  TripKind _kind = TripKind.train;
  bool _planned = false;
  late DateTime _date;
  int? _departMinute;

  /// When a ticket arrives; optional, and it can be the next day.
  int? _arriveMinute;

  /// The book-by day and reminder time the owner picked; null for the ones
  /// offered.
  DateTime? _bookBy;
  int? _remindMinute;
  TripQuota _quota = TripQuota.general;
  TatkalClass _tatkalClass = TatkalClass.ac;

  /// A trip to book doesn't ask for its places (owner, 1 Jan 2027). They show
  /// only when it has some, such as spoken ones, to change them.
  bool _hasPlaces = false;
  bool _saving = false;
  String? _error;

  /// The ticket PDF or photo, kept encrypted on the phone. Removing it here
  /// only unlinks it; the file goes at the next start, so Undo still works.
  TicketFile? _file;
  bool _attaching = false;

  /// What the ticket PDF gave, once read (T10 to T12), and the ticket saved
  /// with its PNR, which Save adds the PDF to instead of a second ticket.
  TicketPdfReading? _pdf;
  Trip? _pdfSaved;

  /// A ticket PDF read and filling the sheet.
  bool get _fromPdf => _pdf is TicketPdfRead && !_editing && !_reviewing;

  Trip? get _trip => widget.trip;

  /// Checking a ticket SMS (mockup T5).
  bool get _reviewing => widget.review != null;

  /// Changing an existing ticket or planned trip, not adding its ticket.
  bool get _editing => _trip != null && !widget.addTicket && !_reviewing;

  /// Whether the travel date came from the SMS or the saved ticket; when it
  /// did not, it is orange until it is picked.
  bool _dateKnown = true;

  DateTime get _today {
    final now = widget.clock();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _tatkal => _kind == TripKind.train && _quota == TripQuota.tatkal;

  DateTime get _bookByDay => _tatkal ? tatkalBookBy(_date) : _bookBy ?? defaultBookBy(_date, _today);

  int get _usualMinute => bookingRemindMinute(
    _kind,
    quota: _kind == TripKind.train ? _quota : null,
    tatkalClass: _tatkal ? _tatkalClass : null,
  );

  bool get _placeSaid => _from.text.trim().isNotEmpty || _to.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _date = _today;
    _file = widget.file;
    if (widget.kind case final kind?) _kind = kind;
    if (widget.plan case final plan?) {
      _planned = true;
      _kind = plan.kind;
      _from.text = plan.from;
      _to.text = plan.to;
      _date = plan.date;
      // The day offered moves with the travel date; another is kept.
      if (plan.bookBy != defaultBookBy(plan.date, _today)) _bookBy = plan.bookBy;
      _quota = plan.quota ?? _quota;
      _tatkalClass = plan.tatkalClass ?? _tatkalClass;
      _remindMinute = plan.remindMinute;
    }
    final trip = _trip;
    if (trip != null) {
      _kind = trip.kind;
      _from.text = trip.from;
      _to.text = trip.to;
      _date = trip.date;
      if (_editing) {
        _planned = trip.planned;
        _departMinute = trip.departMinute;
        _number.text = trip.number ?? '';
        _operator.text = trip.operator ?? '';
        _class.text = trip.travelClass ?? '';
        _coach.text = trip.coach ?? '';
        _seat.text = trip.seat ?? '';
        _berth.text = trip.berth ?? '';
        _arriveMinute = trip.arriveMinute;
        _reference.text = trip.reference ?? '';
        _boarding.text = trip.boardingPoint ?? '';
        _bookBy = trip.bookBy;
        _quota = trip.quota ?? TripQuota.general;
        _tatkalClass = trip.tatkalClass ?? TatkalClass.ac;
        _remindMinute = trip.remindMinute;
        _file = trip.file;
      }
    }
    if (widget.review case final draft?) _fill(trip, draft);
    _hasPlaces = _placeSaid;
    for (final field in _fields) {
      field.addListener(() => setState(() => _error = null));
    }
    if (widget.file case final file? when trip == null && !_reviewing) _readPdf(file);
  }

  /// Reads ticket PDF [file] on the phone and fills what is still empty
  /// (T10). A ticket already saved with its PNR fills first, and Save adds
  /// the PDF to it (T11). A PDF with no readable text says so (T12). A photo
  /// is only attached.
  Future<void> _readPdf(TicketFile file) async {
    final reading = await readTicketPdf(ref.read(ticketFilesProvider), file);
    if (reading == null || !mounted) return;
    Trip? saved;
    if (reading case TicketPdfRead(:final ticket) when _trip == null && !_reviewing) {
      saved = await ref.read(travelEngineProvider).ticketWithReference(ticket.reference);
    }
    if (!mounted) return;
    setState(() {
      _pdf = reading;
      _pdfSaved = saved;
      if (reading case TicketPdfRead(:final ticket)) _fillFromPdf(ticket, saved);
    });
  }

  void _fillFromPdf(TicketFromPdf ticket, Trip? saved) {
    void put(TextEditingController field, String? value) {
      if (value != null && field.text.trim().isEmpty) field.text = value;
    }

    final fresh = _trip == null && !_reviewing;
    if (fresh) {
      _kind = ticket.kind == TicketPdfKind.train ? TripKind.train : TripKind.bus;
      _planned = false;
    }
    if (saved != null) {
      // What is saved stays; the PDF fills only what it is missing.
      _kind = saved.kind;
      put(_from, saved.from);
      put(_to, saved.to);
      put(_number, saved.number);
      put(_operator, saved.operator);
      put(_class, saved.travelClass);
      put(_coach, saved.coach);
      put(_seat, saved.seat);
      put(_berth, saved.berth);
      put(_reference, saved.reference);
      put(_boarding, saved.boardingPoint);
      _date = saved.date;
      _departMinute = saved.departMinute;
      _arriveMinute = saved.arriveMinute;
    }
    put(_from, ticket.from);
    put(_to, ticket.to);
    put(_number, ticket.number);
    put(_operator, ticket.operator);
    put(_class, ticket.travelClass);
    put(_coach, ticket.coach);
    put(_seat, ticket.seat);
    put(_berth, ticket.berth);
    put(_reference, ticket.reference);
    put(_boarding, ticket.boardingPoint);
    if (fresh && saved == null) _date = ticket.date ?? _date;
    _departMinute ??= ticket.departMinute;
    _arriveMinute ??= ticket.arriveMinute;
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  /// Fills the sheet from a ticket SMS, over the saved ticket with its PNR:
  /// what the SMS says replaces what is saved (mockup T5).
  void _fill(Trip? saved, TicketDraft draft) {
    void put(TextEditingController field, String? value) {
      if (value != null) field.text = value;
    }

    if (saved != null) {
      _kind = saved.kind;
      _departMinute = saved.departMinute;
      _arriveMinute = saved.arriveMinute;
      put(_number, saved.number);
      put(_operator, saved.operator);
      put(_class, saved.travelClass);
      put(_coach, saved.coach);
      put(_seat, saved.seat);
      put(_berth, saved.berth);
      _file = saved.file;
    } else {
      _kind = draft.kind;
    }
    _planned = false;
    put(_from, draft.from);
    put(_to, draft.to);
    put(_number, draft.number);
    put(_operator, draft.operator);
    put(_class, draft.travelClass);
    put(_coach, draft.coach);
    put(_seat, draft.seat);
    put(_berth, draft.berth);
    _reference.text = draft.reference;
    _departMinute = draft.departMinute ?? _departMinute;
    _date = draft.date ?? saved?.date ?? _date;
    _dateKnown = draft.date != null || saved != null;
  }

  /// A new kind or booking offers its own reminder time again.
  void _rebook(VoidCallback change) => setState(() {
    change();
    _remindMinute = null;
    _error = null;
  });

  void _swap() => setState(() {
    final from = _from.text;
    _from.text = _to.text;
    _to.text = from;
  });

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final today = _today;
    final first = _date.isBefore(today) ? _date : DateTime(today.year - 1, today.month, today.day);
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: first,
      lastDate: DateTime(today.year + 2, today.month, today.day),
    );
    if (date == null || !mounted) return;
    setState(() {
      _date = date;
      _dateKnown = true;
      // A book-by day after the new travel day is offered again.
      if (_bookBy?.isAfter(date) ?? false) _bookBy = null;
      _error = null;
    });
  }

  Future<void> _pickTime() async {
    final minute = await _askTime(_departMinute ?? 0);
    if (minute == null || !mounted) return;
    setState(() {
      _departMinute = minute;
      _error = null;
    });
  }

  Future<void> _pickArrival() async {
    final minute = await _askTime(_arriveMinute ?? _departMinute ?? 0);
    if (minute == null || !mounted) return;
    setState(() => _arriveMinute = minute);
  }

  /// The 24-hour time picker, starting at [minute].
  Future<int?> _askTime(int minute) async {
    FocusScope.of(context).unfocus();
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    return time == null ? null : time.hour * 60 + time.minute;
  }

  Future<void> _pickBookBy() async {
    FocusScope.of(context).unfocus();
    final today = _today;
    final last = _date;
    final first = _bookByDay.isBefore(today) ? _bookByDay : today;
    final date = await showDatePicker(
      context: context,
      initialDate: _bookByDay,
      firstDate: first.isAfter(last) ? last : first,
      lastDate: last,
    );
    if (date == null || !mounted) return;
    setState(() {
      _bookBy = date;
      _error = null;
    });
  }

  Future<void> _pickRemind() async {
    FocusScope.of(context).unfocus();
    final minute = _remindMinute ?? _usualMinute;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (time == null || !mounted) return;
    setState(() => _remindMinute = time.hour * 60 + time.minute);
  }

  String _place(TextEditingController field) =>
      _kind == TripKind.train ? field.text.trim().toUpperCase() : field.text.trim();

  TripInput get _input => TripInput(
    kind: _kind,
    planned: _planned,
    from: _place(_from),
    to: _place(_to),
    date: _date,
    departMinute: _planned ? null : _departMinute,
    arriveMinute: _planned ? null : _arriveMinute,
    number: _number.text,
    operator: _operator.text,
    travelClass: _class.text,
    coach: _coach.text,
    seat: _seat.text,
    berth: _berth.text,
    reference: _reference.text,
    boardingPoint: _boarding.text,
    bookBy: _planned ? _bookByDay : null,
    quota: _planned && _kind == TripKind.train ? _quota : null,
    tatkalClass: _planned && _tatkal ? _tatkalClass : null,
    remindMinute: _planned ? _remindMinute ?? _usualMinute : null,
    file: _planned ? null : _file,
  );

  Future<void> _attach() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _attaching = true;
      _error = null;
    });
    try {
      final file = await ref.read(ticketFilesProvider).pick();
      if (!mounted) return;
      setState(() => _file = file ?? _file);
      if (file != null && !_planned) await _readPdf(file);
    } on FileException catch (error) {
      if (!mounted) return;
      setState(() => _error = ticketFileFailureText(error.failure));
    } finally {
      if (mounted) setState(() => _attaching = false);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final travel = ref.read(travelEngineProvider);
    final trip = _trip;
    final pdfSaved = _fromPdf ? _pdfSaved : null;
    setState(() => _saving = true);
    try {
      if (pdfSaved != null) {
        await travel.edit(pdfSaved.id, _input);
      } else if (widget.review case final draft?) {
        await ref.read(ticketInboxProvider).save(draft.id, _input, tripId: trip?.id);
      } else if (trip == null) {
        await travel.add(_input);
      } else {
        await travel.edit(trip.id, _input);
      }
      if (!mounted) return;
      final route = _input.route;
      Navigator.of(context).pop(
        _TripDone(switch ((trip != null, _planned)) {
          _ when pdfSaved != null => 'Added the PDF to $route',
          (true, _) when _reviewing => 'Saved changes to $route',
          (_, _) when widget.addTicket => 'Added the ticket for $route',
          (true, _) => 'Saved changes',
          (false, true) => 'Planned $route',
          (false, false) => 'Saved ticket $route',
        }),
      );
    } on TravelException catch (error) {
      _fail(error.failure);
    }
  }

  Future<void> _delete(Trip trip) async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final gone = await ref.read(travelEngineProvider).delete(trip.id);
      if (!mounted) return;
      Navigator.of(context).pop(_TripDone(trip.planned ? 'Deleted planned trip' : 'Deleted ticket', deleted: gone));
    } on TravelException catch (error) {
      _fail(error.failure);
    }
  }

  void _fail(TravelFailure failure) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = switch (failure) {
        TravelFailure.missingPlace => 'Add where the trip starts and ends.',
        TravelFailure.missingTime => 'Add the departure time.',
        TravelFailure.bookByAfterTravel => 'Book by must be on or before the travel day.',
        TravelFailure.notFound => _reviewing ? 'This ticket was already dealt with.' : 'This trip was deleted.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final trip = _trip;
    final train = _kind == TripKind.train;
    final bookByLate = _planned && _bookByDay.isAfter(_date);
    final canSave =
        (_planned || (_from.text.trim().isNotEmpty && _to.text.trim().isNotEmpty && _departMinute != null)) &&
        _dateKnown &&
        !bookByLate &&
        !_saving;
    final message = bookByLate ? 'Book by must be on or before the travel day.' : _error;
    final title = switch ((_editing, _planned)) {
      _ when _reviewing || _fromPdf => 'Check this ticket',
      _ when widget.addTicket => 'Add the ticket',
      (true, true) => 'Edit planned trip',
      (true, false) => 'Edit ticket',
      (false, true) => 'Plan a trip',
      (false, false) => 'Add trip',
    };
    final now = widget.clock();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        if (widget.review case final draft?) ...[
          const SizedBox(height: LoopdSpace.xs),
          Text(
            '${draft.senderCode == null ? 'Pasted' : 'From an SMS'} · ${shortTripDay(draft.receivedAt, now)}, ${reminderText(draft.receivedAt.hour * 60 + draft.receivedAt.minute)}'
            ' · nothing is saved until you confirm',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
        if (_fromPdf) ...[
          const SizedBox(height: LoopdSpace.xs),
          Text(
            'From the ticket PDF · nothing is saved until you tap Save',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
        const SizedBox(height: LoopdSpace.lg),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A saved trip keeps its kind: no Train / Bus switch when
                // editing it or adding its ticket (owner, 6 Dec 2026).
                if (_pdfNote(c) case final note?) ...[note, const SizedBox(height: LoopdSpace.lg)],
                if (trip == null && !_reviewing) ...[
                  LoopdSegmented<TripKind>(
                    segments: [
                      LoopdSegment(value: TripKind.train, label: 'Train', color: c.travel),
                      LoopdSegment(value: TripKind.bus, label: 'Bus', color: c.travel),
                    ],
                    selected: _kind,
                    onChanged: (kind) => _rebook(() => _kind = kind),
                  ),
                  const SizedBox(height: LoopdSpace.lg),
                  // A ticket's PDF is a ticket, not a plan.
                  if (_pdf == null) ...[
                    TripChoices<bool>(
                      choices: const [(false, 'I have a ticket'), (true, 'Planned, no ticket yet')],
                      selected: _planned,
                      onChanged: (planned) => setState(() {
                        _planned = planned;
                        _hasPlaces = _placeSaid;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: LoopdSpace.lg),
                  ],
                ],
                if (!_planned || _hasPlaces) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _PlaceField(
                          label: 'From',
                          hint: train ? 'Station code' : 'Bus stand',
                          controller: _from,
                          fieldKey: TripSheet.fromKey,
                          codes: train,
                          ask: _reviewing,
                        ),
                      ),
                      const SizedBox(width: LoopdSpace.sm),
                      LoopdRoundButton(
                        key: TripSheet.swapKey,
                        icon: Icons.swap_horiz_rounded,
                        label: 'Swap from and to',
                        background: c.buttonFill,
                        foreground: c.onButton,
                        size: 40,
                        iconSize: 18,
                        onTap: _swap,
                      ),
                      const SizedBox(width: LoopdSpace.sm),
                      Expanded(
                        child: _PlaceField(
                          label: 'To',
                          hint: train ? 'Station code' : 'Bus stand',
                          controller: _to,
                          fieldKey: TripSheet.toKey,
                          codes: train,
                          ask: _reviewing,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: LoopdSpace.lg),
                ],
                if (_planned && train) ...[
                  TripChoices<TripQuota>(
                    choices: const [(TripQuota.general, 'General'), (TripQuota.tatkal, 'Tatkal')],
                    selected: _quota,
                    onChanged: (quota) => _rebook(() => _quota = quota),
                  ),
                  if (_tatkal) ...[
                    const SizedBox(height: LoopdSpace.lg),
                    TripChoices<TatkalClass>(
                      choices: const [(TatkalClass.ac, 'AC'), (TatkalClass.nonAc, 'Non-AC')],
                      selected: _tatkalClass,
                      onChanged: (tatkalClass) => _rebook(() => _tatkalClass = tatkalClass),
                    ),
                  ],
                  const SizedBox(height: LoopdSpace.lg),
                ],
                _RowsCard(
                  rows: [
                    _PickRow(
                      key: TripSheet.dateKey,
                      label: _planned ? 'Travel date' : 'Date',
                      sub: _dateKnown ? null : _notSaid,
                      value: _dateKnown ? tripDay(_date, now) : 'Add',
                      ask: !_dateKnown,
                      onTap: _pickDate,
                    ),
                    if (!_planned)
                      _PickRow(
                        key: TripSheet.timeKey,
                        label: 'Departure time',
                        sub: _reviewing && _departMinute == null ? _notSaid : null,
                        value: switch (_departMinute) {
                          final minute? => departText(minute),
                          null => 'Add',
                        },
                        muted: _departMinute == null,
                        ask: _reviewing && _departMinute == null,
                        onTap: _pickTime,
                      ),
                    if (!_planned)
                      _PickRow(
                        key: TripSheet.arrivalKey,
                        label: 'Arrival time',
                        sub: 'Optional',
                        value: switch (_arriveMinute) {
                          final minute? => departText(minute),
                          null => 'Add',
                        },
                        muted: _arriveMinute == null,
                        onTap: _pickArrival,
                      )
                    else ...[
                      _PickRow(
                        key: TripSheet.bookByKey,
                        label: 'Book by',
                        sub: _tatkal ? 'Tatkal opens the day before travel' : null,
                        value: tripDay(_bookByDay, now),
                        onTap: _tatkal ? null : _pickBookBy,
                      ),
                      _PickRow(
                        key: TripSheet.remindKey,
                        label: 'Remind me at',
                        sub: (_remindMinute ?? _usualMinute) == _usualMinute
                            ? opensText(_kind, train ? _quota : null, _tatkal ? _tatkalClass : null)
                            : null,
                        value: reminderText(_remindMinute ?? _usualMinute),
                        onTap: _pickRemind,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: LoopdSpace.lg),
                if (_planned)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
                    decoration: BoxDecoration(
                      color: c.lendingTint,
                      borderRadius: BorderRadius.circular(LoopdRadius.inner),
                    ),
                    child: Text(
                      'No journey reminders yet. They start once you add the ticket and its departure time.',
                      style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500),
                    ),
                  )
                else ...[
                  ..._details(c, train),
                  if (ref.read(ticketFilesProvider).isAvailable || _file != null) ...[
                    const SizedBox(height: LoopdSpace.md),
                    _fileRow(c),
                  ],
                ],
                if (_editing) ...[
                  const SizedBox(height: LoopdSpace.lg),
                  Semantics(
                    container: true,
                    child: TintButton(
                      label: trip!.planned ? 'Delete planned trip' : 'Delete ticket',
                      color: c.danger,
                      tint: c.dangerTint,
                      onTap: _saving ? null : () => _delete(trip),
                    ),
                  ),
                ],
                const SizedBox(height: LoopdSpace.lg),
              ],
            ),
          ),
        ),
        if (message != null) ...[LoopdErrorNote(message), const SizedBox(height: LoopdSpace.md)],
        Semantics(
          container: true,
          child: LoopdButton(
            label: _fromPdf && _pdfSaved != null
                ? 'Add the PDF to this ticket'
                : _reviewing
                ? 'Save ticket'
                : _editing
                ? 'Save changes'
                : _planned
                ? 'Save planned trip'
                : 'Save ticket',
            onTap: canSave ? _save : null,
          ),
        ),
      ],
    );
  }

  /// What reading the PDF found (T11, T12): a ticket already saved with its
  /// PNR, in blue, or a PDF it could not read, in orange.
  Widget? _pdfNote(LoopdColors c) {
    final (title, text, color, tint, mark) = switch (_pdf) {
      TicketPdfUnread() when !_editing && !_reviewing => (
        'Couldn’t read this PDF',
        'It may be a scan or a photo saved as a PDF. Type the details; the PDF stays attached.',
        c.review,
        c.reviewTint,
        Icons.priority_high_rounded,
      ),
      TicketPdfRead(:final ticket) when _fromPdf && _pdfSaved != null => (
        'This ticket is already saved',
        '${_kind == TripKind.train ? 'PNR' : 'Ticket'} ${ticket.reference} is saved already. Save adds this PDF to it '
            'and fills in what it was missing.',
        c.travel,
        c.travelTint,
        Icons.check_rounded,
      ),
      _ => (null, null, c.travel, c.travelTint, Icons.check_rounded),
    };
    if (title == null || text == null) return null;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(mark, size: 18, color: c.onAccent),
              ),
            ),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The attached ticket file (mockup T1), or the button to attach one.
  Widget _fileRow(LoopdColors c) {
    final file = _file;
    if (_attaching) return const TicketFileLoading();
    if (file == null) {
      return LoopdPressable(
        key: TripSheet.attachKey,
        onTap: _attaching || _saving ? null : _attach,
        label: 'Attach the ticket PDF or photo',
        child: CustomPaint(
          painter: LoopdDashedBorder(c.line, null),
          child: SizedBox(
            height: LoopdSize.button,
            child: Center(
              child: Text('+ Attach the ticket PDF or photo', style: LoopdType.label.copyWith(color: c.textPrimary)),
            ),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(LoopdSpace.md, 10, LoopdSpace.xs, 10),
      decoration: BoxDecoration(color: c.travelTint, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 36,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: c.line),
              ),
              child: file.kind == TicketFileKind.pdf
                  ? Text(
                      'PDF',
                      style: LoopdType.caption.copyWith(color: c.travel, fontSize: 10, fontWeight: FontWeight.w800),
                    )
                  : Icon(Icons.image_outlined, size: 18, color: c.travel),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticketFileText(file), style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 14)),
                const SizedBox(height: 2),
                Text('Kept encrypted on this phone', style: LoopdType.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          LoopdRoundButton(
            key: TripSheet.removeFileKey,
            icon: Icons.close_rounded,
            label: 'Remove the file',
            background: Colors.transparent,
            foreground: c.textSecondary,
            size: 40,
            iconSize: 18,
            onTap: _saving ? null : () => setState(() => _file = null),
          ),
        ],
      ),
    );
  }

  List<Widget> _details(LoopdColors c, bool train) {
    final small = LoopdType.caption.copyWith(color: c.textMuted);
    final cells = train
        ? [
            [
              _DetailField(label: 'Train no.', controller: _number, fieldKey: TripSheet.numberKey, digits: true),
              _DetailField(label: 'Class', controller: _class, fieldKey: TripSheet.classKey, capitals: true),
              _DetailField(label: 'Coach', controller: _coach, fieldKey: TripSheet.coachKey, capitals: true),
            ],
            [
              _DetailField(label: 'Berth', controller: _berth, fieldKey: TripSheet.berthKey),
              _DetailField(label: 'Seat no.', controller: _seat, fieldKey: TripSheet.seatKey),
              _DetailField(
                label: 'PNR',
                controller: _reference,
                fieldKey: TripSheet.referenceKey,
                digits: true,
                mono: true,
                flex: 2,
              ),
            ],
          ]
        : [
            // The route is not asked: TNSTC's journey-day SMS brings the
            // route, bus and conductor, joined by the PNR (owner, 9 Dec 2026).
            // The operator and boarding point come from a ticket PDF or are
            // typed (owner, 19 Dec 2026). What is saved stays.
            [
              _DetailField(label: 'Seat', controller: _seat, fieldKey: TripSheet.seatKey, capitals: true),
              _DetailField(
                label: 'PNR',
                controller: _reference,
                fieldKey: TripSheet.referenceKey,
                capitals: true,
                mono: true,
                flex: 2,
              ),
            ],
            [
              _DetailField(
                label: 'Operator',
                controller: _operator,
                fieldKey: TripSheet.operatorKey,
                flex: 3,
                maxLength: 40,
              ),
            ],
            [
              _DetailField(
                label: 'Boarding point',
                controller: _boarding,
                fieldKey: TripSheet.boardingKey,
                flex: 3,
                maxLength: 80,
              ),
            ],
          ];
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text('Details', style: LoopdType.small.copyWith(color: c.textMuted)),
            ),
          ),
          Text(
            _reviewing
                ? 'Filled in from the SMS'
                : _fromPdf
                ? 'Filled in from the PDF'
                : 'Optional',
            style: small,
          ),
        ],
      ),
      const SizedBox(height: LoopdSpace.sm),
      for (final (i, row) in cells.indexed) ...[
        if (i > 0) const SizedBox(height: LoopdSpace.sm),
        Row(
          children: [
            for (final (j, cell) in row.indexed) ...[
              if (j > 0) const SizedBox(width: LoopdSpace.sm),
              Expanded(flex: cell.flex, child: cell),
            ],
          ],
        ),
      ],
    ];
  }
}

/// From or To: a label over a large field.
class _PlaceField extends StatelessWidget {
  const _PlaceField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.fieldKey,
    required this.codes,
    this.ask = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final Key fieldKey;

  /// Station codes, typed in capitals.
  final bool codes;

  /// Orange while it is empty: the SMS did not say (mockup T5).
  final bool ask;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        final missing = ask && value.text.trim().isEmpty;
        return _field(c, missing);
      },
    );
  }

  Widget _field(LoopdColors c, bool missing) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: missing ? c.reviewTint : c.surfaceRaised,
          borderRadius: BorderRadius.circular(LoopdRadius.inner),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: LoopdType.caption.copyWith(color: missing ? c.review : c.textMuted)),
            TextField(
              key: fieldKey,
              controller: controller,
              textCapitalization: codes ? TextCapitalization.characters : TextCapitalization.words,
              inputFormatters: [LengthLimitingTextInputFormatter(40)],
              style: LoopdType.heading.copyWith(color: c.textPrimary),
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: LoopdType.body.copyWith(color: c.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One optional detail: a small label over its field.
class _DetailField extends StatelessWidget {
  const _DetailField({
    required this.label,
    required this.controller,
    required this.fieldKey,
    this.digits = false,
    this.capitals = false,
    this.mono = false,
    this.flex = 1,
    this.maxLength = 24,
  });

  final String label;
  final TextEditingController controller;
  final Key fieldKey;
  final bool digits;
  final bool capitals;
  final bool mono;
  final int flex;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = (mono ? LoopdType.code.copyWith(fontSize: 15, fontWeight: FontWeight.w600) : LoopdType.bodyStrong)
        .copyWith(color: c.textPrimary);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: LoopdSpace.sm),
        decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.tile)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: LoopdType.micro.copyWith(color: c.textMuted)),
            TextField(
              key: fieldKey,
              controller: controller,
              keyboardType: digits ? TextInputType.number : TextInputType.text,
              textCapitalization: capitals ? TextCapitalization.characters : TextCapitalization.none,
              inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
              style: style,
              decoration: InputDecoration.collapsed(
                hintText: '—',
                hintStyle: style.copyWith(color: c.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rows in one outlined card, divided by hairlines (mockup T1: Date and
/// Departure time).
class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[if (i > 0) Divider(height: 1, thickness: 1, color: c.line), row],
        ],
      ),
    );
  }
}

/// A row that opens a picker: the label, an optional line under it, and the
/// value. Without [onTap] it only shows the value.
class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.sub,
    this.muted = false,
    this.ask = false,
    super.key,
  });

  final String label;
  final String? sub;
  final String value;
  final VoidCallback? onTap;

  /// Shows [value] as a prompt, such as "Add".
  final bool muted;

  /// Orange: a ticket SMS did not say this (mockup T5).
  final bool ask;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Container(
      color: ask ? c.reviewTint : null,
      constraints: const BoxConstraints(minHeight: LoopdSize.button),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: LoopdType.label.copyWith(
                      color: ask ? c.textPrimary : c.textSecondary,
                      fontWeight: ask ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (sub case final sub?)
                    Text(
                      sub,
                      style: LoopdType.caption.copyWith(
                        color: ask ? c.review : c.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.sm),
            Text(
              onTap == null ? value : '$value ›',
              style: LoopdType.bodyStrong.copyWith(
                color: ask
                    ? c.review
                    : muted
                    ? c.travel
                    : c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return LoopdPressable(
      onTap: onTap,
      label: [label, ?sub, value].join(', '),
      child: ExcludeSemantics(child: row),
    );
  }
}

/// What a ticket SMS did not say (mockup T5).
const _notSaid = 'The SMS doesn’t say';
