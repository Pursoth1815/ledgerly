import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/screen_brightness.dart';
import '../../../core/platform/ticket_files.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/tickets_providers.dart';
import 'ticket_tone.dart';
import 'tickets_parts.dart';

/// Show ticket (mockup `ShowTicket.dc.html`, T6): the ticket's own PDF or
/// photo, full screen and at full brightness for a quick check, readable with
/// no internet. The sun turns full brightness off and on again; it goes back
/// to the phone's own when this closes. The Big pass was dropped (owner, 7 Dec
/// 2026): the ticket page shows the same.
class ShowTicketPage extends ConsumerStatefulWidget {
  const ShowTicketPage({required this.tripId, this.clock = DateTime.now, super.key});

  final String tripId;
  final DateTime Function() clock;

  static const fileViewKey = ValueKey('show-ticket-file');
  static const brightnessKey = ValueKey('show-ticket-brightness');

  @override
  ConsumerState<ShowTicketPage> createState() => _ShowTicketPageState();
}

class _ShowTicketPageState extends ConsumerState<ShowTicketPage> {
  late final ScreenBrightness _brightness = ref.read(screenBrightnessProvider);
  bool _bright = true;

  @override
  void initState() {
    super.initState();
    _brightness.full(true).ignore();
  }

  @override
  void dispose() {
    _brightness.full(false).ignore();
    super.dispose();
  }

  void _toggleBrightness() {
    setState(() => _bright = !_bright);
    _brightness.full(_bright).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tripAsync = ref.watch(tripProvider(widget.tripId));
    final trip = tripAsync.value;
    final tone = trip == null ? null : ticketTone(c, trip);
    final now = widget.clock();
    const sides = EdgeInsets.symmetric(horizontal: LoopdSpace.gutter);
    Widget note(String text) => Padding(
      padding: sides,
      child: Align(alignment: Alignment.topCenter, child: LoopdErrorNote(text)),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 0),
              child: Row(
                children: [
                  LoopdRoundButton(
                    icon: Icons.close_rounded,
                    label: 'Close',
                    background: c.surfaceRaised,
                    foreground: c.textPrimary,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: trip == null
                        ? const SizedBox.shrink()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_title(trip)} · ${trip.from} → ${trip.to}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 16),
                              ),
                              Text(
                                [
                                  tripDay(trip.date, now),
                                  if (trip.departMinute case final minute?) departText(minute),
                                ].join(' · '),
                                style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(width: LoopdSpace.md),
                  Semantics(
                    toggled: _bright,
                    child: LoopdRoundButton(
                      key: ShowTicketPage.brightnessKey,
                      icon: _bright ? Icons.wb_sunny_rounded : Icons.wb_sunny_outlined,
                      label: 'Full brightness',
                      background: _bright && tone != null ? tone.tint : c.surfaceRaised,
                      foreground: _bright && tone != null ? tone.accent : c.textMuted,
                      onTap: _toggleBrightness,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: LoopdSpace.lg),
            Expanded(
              child: switch ((tripAsync.hasError, trip, trip?.file)) {
                (true, _, _) => note('This ticket could not be loaded. Close it and open it again.'),
                (_, null, _) => const SizedBox.shrink(),
                (_, _, null) => note('No ticket PDF or photo is attached. Attach one on the ticket page.'),
                (_, _, final file?) => TicketFileView(key: ShowTicketPage.fileViewKey, file: file),
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _title(Trip trip) => switch (trip.kind) {
    TripKind.train => trip.number == null ? 'Train' : 'Train ${trip.number}',
    TripKind.bus => trip.operator ?? 'Bus',
  };
}

/// A ticket's PDF pages or photo on white, opened from this phone. One finger
/// moves through the pages and two fingers zoom.
class TicketFileView extends ConsumerStatefulWidget {
  const TicketFileView({required this.file, super.key});

  final TicketFile file;

  @override
  ConsumerState<TicketFileView> createState() => _TicketFileViewState();
}

class _TicketFileViewState extends ConsumerState<TicketFileView> {
  Future<List<Uint8List>>? _pages;
  TicketFile? _pagesFile;
  int _widthPx = 0;

  /// Draws the pages sharp enough to zoom in twice, within Kotlin's limit.
  Future<List<Uint8List>> _load(int widthPx) {
    if (_pages == null || widthPx != _widthPx || _pagesFile != widget.file) {
      _widthPx = widthPx;
      _pagesFile = widget.file;
      _pages = ref.read(ticketFilesProvider).open(widget.file, widthPx);
    }
    return _pages!;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - LoopdSpace.gutter * 2;
        final ratio = MediaQuery.devicePixelRatioOf(context);
        final widthPx = (width * ratio * 2).clamp(320, 2400).round();
        return FutureBuilder<List<Uint8List>>(
          future: _load(widthPx),
          builder: (context, snapshot) {
            final error = snapshot.error;
            if (error != null) {
              final failure = error is FileException ? error.failure : FileFailure.unreadable;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.gutter),
                child: Align(alignment: Alignment.topCenter, child: LoopdErrorNote(ticketFileFailureText(failure))),
              );
            }
            final pages = snapshot.data;
            if (pages == null) {
              return Align(
                alignment: Alignment.topCenter,
                child: Text(
                  'Opening the ticket…',
                  style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRect(
                    child: InteractiveViewer(
                      constrained: false,
                      minScale: 1,
                      maxScale: 5,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.gutter),
                          child: Column(
                            children: [
                              for (final (i, page) in pages.indexed) ...[
                                if (i > 0) const SizedBox(height: LoopdSpace.md),
                                Semantics(
                                  image: true,
                                  label: widget.file.kind == TicketFileKind.pdf
                                      ? 'Ticket PDF, page ${i + 1} of ${pages.length}'
                                      : 'Ticket photo',
                                  child: Container(
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFFFF),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Image.memory(
                                      page,
                                      width: width,
                                      fit: BoxFit.fitWidth,
                                      cacheWidth: widthPx,
                                      gaplessPlayback: true,
                                      errorBuilder: (context, _, _) => Padding(
                                        padding: const EdgeInsets.all(LoopdSpace.lg),
                                        child: LoopdErrorNote(ticketFileFailureText(FileFailure.unreadable)),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, 10, LoopdSpace.gutter, LoopdSpace.lg),
                  child: Text(
                    'Pinch to zoom · opened from this phone, with no internet',
                    textAlign: TextAlign.center,
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
