import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/planner/planner_types.dart';
import '../../../../core/planner/tasks_engine.dart';
import '../../../../core/travel/travel_engine.dart';
import '../../../../core/travel/travel_types.dart';

part 'tasks_providers.g.dart';

/// Every task, open and done, as they change.
@riverpod
Stream<List<Task>> tasks(Ref ref) => ref.watch(tasksEngineProvider).watchTasks();

/// Every trip, for the planned trips' Book by days in Tasks (owner, 10 Dec
/// 2026).
@riverpod
Stream<List<Trip>> taskTrips(Ref ref) => ref.watch(travelEngineProvider).watchTrips();
