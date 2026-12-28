import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/shows.dart';

part 'shows_dao.g.dart';

/// Reads and writes the shows table. Used only inside `core/shows`.
@DriftAccessor(tables: [Shows])
class ShowsDao extends DatabaseAccessor<AppDatabase> with _$ShowsDaoMixin {
  ShowsDao(super.attachedDatabase);

  Stream<List<ShowRow>> watchSaved() => (select(shows)..where((show) => show.status.equals('saved'))).watch();

  /// The shows waiting in the Review Inbox, newest email first.
  Future<List<ShowRow>> pending() =>
      (select(shows)
            ..where((show) => show.status.equals('pending'))
            ..orderBy([(show) => OrderingTerm.desc(show.receivedAt), (show) => OrderingTerm.desc(show.id)]))
          .get();

  /// Every show but the deleted ones.
  Future<List<ShowRow>> kept() => (select(shows)..where((show) => show.status.equals('deleted').not())).get();

  Future<ShowRow?> byId(String id) => (select(shows)..where((show) => show.id.equals(id))).getSingleOrNull();

  /// Adds [show] unless its booking is known. True when it was added.
  Future<bool> insert(ShowsCompanion show) async =>
      await into(shows).insertReturningOrNull(show, mode: InsertMode.insertOrIgnore) != null;

  Future<int> change(String id, ShowsCompanion change) =>
      (update(shows)..where((show) => show.id.equals(id))).write(change);
}
