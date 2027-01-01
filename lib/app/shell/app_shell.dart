import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/capture_inbox/bank_mailboxes.dart';
import '../../core/platform/place_finder.dart';
import '../../core/platform/voice.dart';
import '../../core/routing/route_paths.dart';
import '../../core/travel/travel_types.dart';
import '../../design_system/components/loopd_edge_glow.dart';
import '../../design_system/components/loopd_pressable.dart';
import '../../design_system/loopd_colors.dart';
import '../../design_system/loopd_motion.dart';
import '../../features/accounts/accounts.dart';
import '../../features/capture/capture.dart';
import '../../features/expenses/expenses.dart';
import '../../features/lending/lending.dart';
import '../../features/notes/notes.dart';
import '../../features/parking/parking.dart';
import '../../features/tasks/tasks.dart';
import '../../features/tickets/tickets.dart';
import 'app_tab.dart';
import 'capture_button_visibility.dart';
import 'journey_host.dart';
import 'links_host.dart';
import 'loopd_tab_bar.dart';
import 'open_draft.dart';
import 'open_place.dart';
import 'open_planner.dart';
import 'open_review.dart';
import 'payment_notice_host.dart';
import 'save_draft.dart';
import 'setup_host.dart';
import 'shared_file_host.dart';
import 'shared_text_host.dart';
import 'tab_reset.dart';

/// The four-tab shell (ADR 0003). Each tab keeps its own navigator and history.
///
/// The bar floats over the page, with the mic in its middle (canvas 42a;
/// owner, 1 Jan 2027). It gets smaller on the way down a page and comes back on
/// the way up. The capture button floats above it on every tab (proposal
/// section 3). It adds what the tab holds, or opens the capture sheet. It steps
/// aside while a sheet or dialog is open ([captureButtonVisibleProvider]).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with SingleTickerProviderStateMixin {
  late final _fold = AnimationController(vsync: this);

  /// A page shorter than this much more than the screen leaves the bar alone.
  static const _short = 80;

  @override
  void dispose() {
    _fold.dispose();
    super.dispose();
  }

  void _foldTo(double fold) {
    if (_fold.value == fold && !_fold.isAnimating) return;
    final duration = LoopdMotion.of(context).reduced ? Duration.zero : const Duration(milliseconds: 320);
    _fold.animateTo(fold, duration: duration, curve: Curves.easeInOutCubic).ignore();
  }

  bool _scrolled(UserScrollNotification scroll) {
    if (scroll.metrics.axis != Axis.vertical) return false;
    switch (scroll.direction) {
      case ScrollDirection.reverse when scroll.metrics.maxScrollExtent > _short:
        _foldTo(1);
      case ScrollDirection.forward:
        _foldTo(0);
      case _:
    }
    return false;
  }

  /// The listening screen while it is open.
  Future<void>? _listening;

  /// Opens the listening screen out of [mic]; from outside Loopd there is
  /// none, and one left open starts again.
  Future<void> _speak([Rect? mic]) async {
    // iOS: Coming Soon.
    if (!Voice.isAvailable) return _openCapture(context, ref);
    if (_listening != null) Navigator.of(context, rootNavigator: true).pop();
    final screen = showVoiceScreen(
      context,
      voice: Voice.instance,
      from: mic,
      onSave: (command) => saveDraft(context, command),
      onEdit: (command) => openDraft(context, command),
      onLine: (line) => _openCapture(context, ref, line: line),
      onApp: (open) => openApp(context, open),
      onReview: (card, {required accept}) => reviewSpoken(context, card, accept: accept),
    );
    _listening = screen;
    await screen;
    if (_listening == screen) _listening = null;
  }

  @override
  Widget build(BuildContext context) {
    // Another page starts with the whole bar.
    ref.listen(shellLocationProvider, (_, _) => _foldTo(0));
    final ground = Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              SetupHost(
                child: PaymentNoticeHost(
                  child: SharedTextHost(
                    onSpeak: _speak,
                    child: SharedFileHost(
                      child: JourneyHost(
                        child: LinksHost(
                          child: NotificationListener<UserScrollNotification>(
                            onNotification: _scrolled,
                            child: widget.navigationShell,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // The page fades out behind the bar.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 168,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [ground.withValues(alpha: 0), ground],
                        stops: const [0, 0.88],
                      ),
                    ),
                  ),
                ),
              ),
              Builder(
                builder: (context) => AnimatedBuilder(
                  animation: _fold,
                  builder: (context, button) => Positioned(
                    right: 20,
                    // Comes down with the bar.
                    bottom: 20 + MediaQuery.paddingOf(context).bottom - 16 * _fold.value,
                    child: button!,
                  ),
                  child: const _CaptureButtonSlot(),
                ),
              ),
            ],
          ),
          bottomNavigationBar: LoopdTabBar(
            currentIndex: widget.navigationShell.currentIndex,
            fold: _fold,
            onSpeak: _speak,
            // A tab always opens on its first page: tapping the current tab
            // again returns to it, and a tab left on an inner page starts afresh
            // (owner, 12 Dec 2026; tab_reset.dart).
            onSelected: (index) => widget.navigationShell.goBranch(index, initialLocation: true),
          ),
        ),
        // Round the whole screen, over the tab bar too.
        const Positioned.fill(child: _PaymentsGlow()),
      ],
    );
  }
}

void _addExpense(BuildContext context) =>
    showExpenseSheet(context, onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind));

/// The capture sheet with every choice, and [line] already on its line.
void _openCapture(BuildContext context, WidgetRef ref, {String? line}) => showCaptureSheet(
  context,
  line: line,
  onPaste: () => openPasteSheet(context),
  shortcuts: {
    CaptureShortcut.expense: () => _addExpense(context),
    CaptureShortcut.lent: () => showLendSheet(context),
    CaptureShortcut.trip: () => showTripSheet(context),
    CaptureShortcut.note: () => openNewNote(context),
    CaptureShortcut.task: () => showTaskSheet(context),
    // Android only (ADR 0025).
    if (ref.read(placeFinderProvider).isAvailable) CaptureShortcut.parked: () => showParkedSheet(context),
  },
  onDraft: (draft) => openDraft(context, draft),
).ignore();

/// On Today, while new payments are fetched from the bank emails, a light
/// in Loopd's colours runs along the screen's bottom edge (owner, 12 and 13 Dec 2026), in
/// place of a shimmer on the cards.
class _PaymentsGlow extends ConsumerWidget {
  const _PaymentsGlow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onToday = tabOf(ref.watch(shellLocationProvider)) == AppTab.today;
    return LoopdEdgeGlow(on: onToday && ref.watch(mailCheckingProvider));
  }
}

/// Shows or hides the capture button with a short fade and shrink. Hidden,
/// it takes no taps and is not read out.
class _CaptureButtonSlot extends ConsumerWidget {
  const _CaptureButtonSlot();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(captureButtonVisibleProvider);
    final duration = LoopdMotion.of(context).quick;
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: duration,
          child: AnimatedScale(
            scale: visible ? 1 : 0.7,
            duration: duration,
            curve: LoopdMotion.ease,
            child: const CaptureButton(),
          ),
        ),
      ),
    );
  }
}

/// What the capture button does where it is (owner, 6 Dec 2026): on Money
/// and Tickets it adds what that tab holds; on Planner it adds a note or a
/// task, as its switch shows (owner, 12 Dec 2026); on Today and More it
/// opens the capture sheet with every choice.
sealed class CaptureTarget {
  const CaptureTarget();

  /// For the page at [path]. [lending] is Money showing Lending; [tasks] is
  /// the Planner showing Tasks; [trips] is what Tickets shows.
  factory CaptureTarget.at(String path, {required bool lending, bool tasks = false, TripKind? trips}) {
    bool under(String tab) => path == tab || path.startsWith('$tab/');
    if (under(RoutePaths.money)) {
      // A person's page lends to that person.
      final person = RegExp('^${RegExp.escape(RoutePaths.money)}/lending/([^/]+)\$').firstMatch(path)?[1];
      if (person != null) return CaptureLend(personId: person);
      return lending ? const CaptureLend() : const CaptureExpense();
    }
    if (under(RoutePaths.tickets)) return CaptureTrip(kind: trips);
    if (under(RoutePaths.planner)) return tasks ? const CaptureTask() : const CaptureNote();
    return const CaptureAnything();
  }

  /// What the button is read out as.
  String get label;
}

final class CaptureAnything extends CaptureTarget {
  const CaptureAnything();

  @override
  String get label => 'Add anything';
}

final class CaptureExpense extends CaptureTarget {
  const CaptureExpense();

  @override
  String get label => 'Add expense';
}

final class CaptureLend extends CaptureTarget {
  const CaptureLend({this.personId});

  final String? personId;

  @override
  String get label => 'Lend money';
}

final class CaptureTrip extends CaptureTarget {
  const CaptureTrip({this.kind});

  /// Train or Bus, as the Tickets tab shows (owner, 12 Dec 2026).
  final TripKind? kind;

  @override
  String get label => 'Add trip';
}

final class CaptureNote extends CaptureTarget {
  const CaptureNote();

  @override
  String get label => 'New note';
}

final class CaptureTask extends CaptureTarget {
  const CaptureTask();

  @override
  String get label => 'New task';
}

/// The round capture button from the mockups: 60 px, the strongest neutral,
/// with a plus. What it opens depends on the tab ([CaptureTarget]).
class CaptureButton extends ConsumerWidget {
  const CaptureButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final target = CaptureTarget.at(
      ref.watch(shellLocationProvider),
      lending: ref.watch(moneyShowsLendingProvider),
      tasks: ref.watch(plannerShowsTasksProvider),
      trips: ref.watch(ticketsShowsProvider)?.kind,
    );
    return LoopdPressable(
      onTap: () => switch (target) {
        CaptureExpense() => _addExpense(context),
        CaptureLend(:final personId) => showLendSheet(context, personId: personId),
        CaptureTrip(:final kind) => showTripSheet(context, kind: kind),
        CaptureNote() => openNewNote(context),
        CaptureTask() => showTaskSheet(context),
        CaptureAnything() => _openCapture(context, ref),
      },
      label: target.label,
      pressedScale: 0.92,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(color: c.buttonFill, shape: BoxShape.circle),
        child: Icon(Icons.add_rounded, size: 30, color: c.onButton),
      ),
    );
  }
}
