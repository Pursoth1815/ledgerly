import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/route_paths.dart';
import '../../design_system/components/loopd_pressable.dart';
import '../../design_system/loopd_colors.dart';
import '../../design_system/loopd_motion.dart';
import '../../features/accounts/accounts.dart';
import '../../features/capture/capture.dart';
import '../../features/expenses/expenses.dart';
import '../../features/lending/lending.dart';
import '../../features/tasks/tasks.dart';
import '../../features/travel/travel.dart';
import 'capture_button_visibility.dart';
import 'journey_host.dart';
import 'loopd_tab_bar.dart';
import 'open_planner.dart';
import 'open_review.dart';
import 'payment_notice_host.dart';
import 'shared_file_host.dart';
import 'shared_text_host.dart';

/// The five-tab shell (ADR 0003). Each tab keeps its own navigator and history.
///
/// The capture button floats above the tab bar on every tab (proposal
/// section 3). It adds what the tab holds, or opens the capture sheet. It steps aside while a sheet or
/// dialog is open ([captureButtonVisibleProvider]).
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        PaymentNoticeHost(
          child: SharedTextHost(
            child: SharedFileHost(child: JourneyHost(child: navigationShell)),
          ),
        ),
        const Positioned(right: 20, bottom: 20, child: _CaptureButtonSlot()),
      ],
    ),
    bottomNavigationBar: LoopdTabBar(
      currentIndex: navigationShell.currentIndex,
      onSelected: (index) => navigationShell.goBranch(
        index,
        // Tapping the current tab again returns to its first page.
        initialLocation: index == navigationShell.currentIndex,
      ),
    ),
  );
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
/// and Travel it adds what that tab holds; on Today, Planner and More it
/// opens the capture sheet with every choice.
sealed class CaptureTarget {
  const CaptureTarget();

  /// For the page at [path]. [lending] is Money showing Lending.
  factory CaptureTarget.at(String path, {required bool lending}) {
    bool under(String tab) => path == tab || path.startsWith('$tab/');
    if (under(RoutePaths.money)) {
      // A person's page lends to that person.
      final person = RegExp('^${RegExp.escape(RoutePaths.money)}/lending/([^/]+)\$').firstMatch(path)?[1];
      if (person != null) return CaptureLend(personId: person);
      return lending ? const CaptureLend() : const CaptureExpense();
    }
    if (under(RoutePaths.travel)) return const CaptureTrip();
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
  const CaptureTrip();

  @override
  String get label => 'Add trip';
}

/// The round capture button from the mockups: 60 px, the strongest neutral,
/// with a plus. What it opens depends on the tab ([CaptureTarget]).
class CaptureButton extends ConsumerWidget {
  const CaptureButton({super.key});

  static void _addExpense(BuildContext context) =>
      showExpenseSheet(context, onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final target = CaptureTarget.at(ref.watch(shellLocationProvider), lending: ref.watch(moneyShowsLendingProvider));
    return LoopdPressable(
      onTap: () => switch (target) {
        CaptureExpense() => _addExpense(context),
        CaptureLend(:final personId) => showLendSheet(context, personId: personId),
        CaptureTrip() => showTripSheet(context),
        CaptureAnything() => showCaptureSheet(
          context,
          onPaste: () => openPasteSheet(context),
          shortcuts: {
            CaptureShortcut.expense: () => _addExpense(context),
            CaptureShortcut.lent: () => showLendSheet(context),
            CaptureShortcut.trip: () => showTripSheet(context),
            CaptureShortcut.note: () => openNewNote(context),
            CaptureShortcut.task: () => showTaskSheet(context),
          },
        ),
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
