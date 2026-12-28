import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

import '../../core/card_bills/card_bills.dart';
import '../../core/planner/paid_expenses.dart';
import '../../core/planner/tasks_engine.dart';
import '../../core/platform/journey_platform.dart';
import '../../core/reminders/document_reminders.dart';
import '../../core/reminders/journey_reminders.dart';
import '../../core/reminders/task_reminders.dart';
import '../../core/routing/route_paths.dart';
import '../../core/shows/shows_engine.dart';
import '../../core/travel/travel_engine.dart';
import '../../core/vault/vault_engine.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/notes/notes.dart';
import '../../features/tickets/tickets.dart';
import 'capture_button_visibility.dart';
import 'pay_task.dart';

final _log = Logger('app.journeys');

/// The app's side of the two journey notifications (ADR 0008, mockups T7
/// and T8), in both builds:
/// - keeps Kotlin's schedule the same as the saved tickets, from the start;
/// - keeps the Book by reminders (T9) the same as the planned trips;
/// - keeps each card's due-day notification (A8) the same as its bill;
/// - keeps the task reminders and daily summaries (10g) the same as the
///   tasks;
/// - keeps each Vault document's expiry reminder (V10) the same as its date;
/// - opens what a notification was tapped for, once Loopd is unlocked: the
///   ticket's page, or with Show ticket, its PDF or photo over that page; a
///   show's ticket over Tickets; a
///   planned trip's page, or with I booked it, the sheet to add its ticket;
///   Planner on the Agenda for a task notification, with a payment's Paid
///   its expense form over it; a document's page, after the Vault lock, for
///   its expiry reminder;
/// - closes an Agenda payment once its expense is saved, and opens it again
///   if that is deleted;
/// - once a ticket, planned trip, task reminder or expiry date is saved, asks Android to allow
///   notifications, then explains Allow alarms (T7), each once on each phone.
///
/// It sits inside the shell, so it has a page to open sheets over.
class JourneyHost extends ConsumerStatefulWidget {
  const JourneyHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<JourneyHost> createState() => _JourneyHostState();
}

class _JourneyHostState extends ConsumerState<JourneyHost> {
  late final AppLifecycleListener _lifecycle;
  bool _busy = false;
  bool _again = false;

  // Once each while Loopd runs, whatever comes back: an interrupted question
  // is not an answer, and must not be asked in a loop.
  bool _askedNotifications = false;
  bool _askedAlarms = false;

  JourneyPlatform get _platform => ref.read(journeyPlatformProvider);

  @override
  void initState() {
    super.initState();
    ref.read(journeyRemindersProvider).start();
    ref.read(billRemindersProvider).start();
    ref.read(taskRemindersProvider).start();
    ref.read(paidExpensesProvider).start();
    ref.read(documentRemindersProvider).start();
    _lifecycle = AppLifecycleListener(onResume: _onFront);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onFront());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Loopd is on the screen. While it is locked, this runs again once it is
  /// unlocked.
  Future<void> _onFront() async {
    // After the lock has had its turn to come back.
    await Future<void>.delayed(Duration.zero);
    if (!mounted || !_platform.isAvailable) return;
    // A new day may bring a card's next bill (A8).
    unawaited(ref.read(billRemindersProvider).refresh());
    // And the next days' task summaries.
    unawaited(ref.read(taskRemindersProvider).refresh());
    if (ref.read(appLockProvider).locked) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      final target = await _quietly(_platform.takeOpened);
      if (target != null && mounted) {
        // What the owner came for comes first; setup waits for it.
        await _open(target);
      } else {
        await _setUp();
      }
    } finally {
      _busy = false;
    }
    if (_again) {
      _again = false;
      await _onFront();
    }
  }

  Future<void> _open(String target) async {
    final (kind, id) = switch (target.split(':')) {
      [final kind, final id] => (kind, id),
      _ => ('', ''),
    };
    if (kind == 'task' || kind == 'tasks' || kind == 'pay') {
      ref.read(plannerShowsTasksProvider.notifier).set(tasks: true);
      GoRouter.of(context).go(RoutePaths.planner);
      if (kind != 'pay') return;
      final payment = await _quietly(() => ref.read(tasksEngineProvider).task(id));
      // Closed or moved on since: the Agenda shows it as it is now.
      if (payment == null || !payment.isPayment || payment.isDone || payment.due.isAfter(DateTime.now())) return;
      if (mounted) await payTask(context, payment);
      return;
    }
    if (kind == 'document') {
      final document = await _quietly(() => ref.read(vaultEngineProvider).document(id));
      if (!mounted) return;
      // Deleted since: the Vault instead. Either way the Vault lock asks first.
      GoRouter.of(context).go(document == null ? RoutePaths.vault : RoutePaths.vaultDocument(id));
      return;
    }
    final trip = await _quietly(() => ref.read(travelEngineProvider).trip(id));
    if (!mounted) return;
    final router = GoRouter.of(context);
    // A show, or deleted since: the Tickets list then.
    if (trip == null) {
      final shows = await _quietly(ref.read(showsEngineProvider).saved) ?? const [];
      if (!mounted) return;
      router.go(RoutePaths.tickets);
      for (final show in shows.where((show) => show.id == id)) {
        unawaited(showShowSheet(context, show));
      }
      return;
    }
    if (trip.planned) {
      router.go(RoutePaths.plannedTrip(trip.id, addTicket: kind == 'book'));
      return;
    }
    // Its ticket already added, I booked it opens the ticket.
    router.go(RoutePaths.ticket(trip.id));
    if (kind == 'show' && trip.file != null) await router.push(RoutePaths.showTicket(trip.id));
  }

  /// Asks for what the journey and Book by notifications still need, never
  /// over another sheet, and only once a ticket or planned trip is to come.
  Future<void> _setUp() async {
    if (_askedNotifications && _askedAlarms) return;
    if (!_canSetUp) return;
    final now = DateTime.now();
    final trips = await _quietly(ref.read(travelEngineProvider).trips) ?? const [];
    final tasks = await _quietly(ref.read(tasksEngineProvider).tasks) ?? const [];
    final documents = await _quietly(ref.read(vaultEngineProvider).documents) ?? const [];
    final today = DateTime(now.year, now.month, now.day);
    final reminding =
        tasks.any((task) => !task.isDone && task.minute != null && task.remind != null) ||
        documents.any((document) => document.expiresOn?.isAfter(today) ?? false);
    final shows = await _quietly(ref.read(showsEngineProvider).saved) ?? const [];
    if (!trips.any((trip) => trip.isUpcoming(now)) && !shows.any((show) => show.isUpcoming(now)) && !reminding) return;
    if (!_askedNotifications && mounted && _canSetUp) {
      if (await _quietly(_platform.needsNotificationPermission) ?? false) {
        _askedNotifications = true;
        await _quietly(_platform.askNotificationPermission);
      } else {
        _askedNotifications = true;
      }
    }
    if (_askedAlarms || !mounted || !_canSetUp) return;
    final exact = await _quietly(_platform.exactAlarms) ?? true;
    final asked = await _quietly(_platform.alarmsAsked) ?? true;
    _askedAlarms = true;
    if (exact || asked || !mounted || !_canSetUp) return;
    await _quietly(_platform.markAlarmsAsked);
    if (!mounted) return;
    final open = await showAllowAlarmsSheet(context);
    if (open) await _quietly(_platform.openAlarmSettings);
  }

  bool get _canSetUp => !ref.read(appLockProvider).locked && ref.read(openOverlaysProvider) == 0;

  Future<T?> _quietly<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on Object catch (error) {
      _log.warning('journeys_failed type=${error.runtimeType}');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(appLockProvider.select((lock) => lock.locked), (_, locked) {
        if (!locked) _onFront();
      })
      // The last sheet closed, such as the trip sheet after a ticket was
      // saved: setup can go on.
      ..listen(openOverlaysProvider, (_, open) {
        if (open == 0) _onFront();
      });
    return widget.child;
  }
}
