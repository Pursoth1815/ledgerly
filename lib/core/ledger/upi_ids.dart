import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';

part 'upi_ids.g.dart';

/// [typed] as a UPI ID is kept, in lower case, or null when it isn't one:
/// a name, @, and the bank's or app's handle.
String? cleanUpiId(String typed) {
  final id = typed.trim().toLowerCase();
  return RegExp(r'^[a-z0-9][a-z0-9._-]{0,254}@[a-z][a-z0-9]{1,63}$').hasMatch(id) ? id : null;
}

/// What a UPI QR says, so any UPI app can pay [upiId]: no amount, as the
/// person paying types it.
String upiPayText(String upiId, {String? name}) =>
    'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(name ?? upiId.split('@').first)}&cu=INR';

/// The owner's own UPI IDs, by bank account (owner, 31 Dec 2026).
class UpiIdBook {
  UpiIdBook(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  /// Each account's IDs, as they were added. The account's [UpiIds.shown] is
  /// the one to show first. Removed accounts are left out.
  Stream<Map<String, UpiIds>> watch() => _active().watch().map((rows) {
    final byAccount = <String, List<UpiIdRow>>{};
    for (final row in rows) {
      byAccount.putIfAbsent(row.accountId, () => []).add(row);
    }
    return {
      for (final MapEntry(key: account, value: ids) in byAccount.entries)
        account: UpiIds(
          all: [for (final id in ids) id.upiId],
          shown: ids.reduce((a, b) => b.shownAt > a.shownAt ? b : a).upiId,
        ),
    };
  });

  /// Which account each of the owner's own IDs pays into.
  Future<Map<String, String>> accounts() async => {for (final row in await _active().get()) row.upiId: row.accountId};

  Selectable<UpiIdRow> _active() {
    final query = _db.select(_db.ownUpiIds).join([
      innerJoin(_db.accounts, _db.accounts.id.equalsExp(_db.ownUpiIds.accountId) & _db.accounts.removedAt.isNull()),
    ])..orderBy([OrderingTerm(expression: _db.ownUpiIds.createdAt), OrderingTerm(expression: _db.ownUpiIds.upiId)]);
    return query.map((row) => row.readTable(_db.ownUpiIds));
  }

  /// Saves [typed] under the bank account [accountId]. Its first ID is the
  /// one shown; one added later leaves the one picked before (owner, 1 Jan
  /// 2027).
  Future<void> add(String accountId, String typed) => _db.transaction(() async {
    final id = cleanUpiId(typed) ?? (throw const LedgerException(LedgerFailure.invalidUpiId));
    final account = await (_db.select(_db.accounts)..where((a) => a.id.equals(accountId))).getSingleOrNull();
    if (account == null || account.removedAt != null || account.kind != 'bank') {
      throw const LedgerException(LedgerFailure.notFound);
    }
    final saved = await accounts();
    if (saved.containsKey(id)) throw const LedgerException(LedgerFailure.duplicateUpiId);
    final shownAt = saved.containsValue(accountId) ? 0 : await _latest();
    final row = UpiIdRow(upiId: id, accountId: accountId, shownAt: shownAt, createdAt: _now);
    // One left behind by a removed account moves here.
    await _db.into(_db.ownUpiIds).insertOnConflictUpdate(row);
  });

  /// Shows [upiId] first from now on.
  Future<void> show(String upiId) => _db.transaction(() async {
    await (_db.update(
      _db.ownUpiIds,
    )..where((u) => u.upiId.equals(upiId))).write(OwnUpiIdsCompanion(shownAt: Value(await _latest())));
  });

  /// Deletes [upiId], and returns what [restore] needs for Undo.
  Future<UpiIdRow?> remove(String upiId) => _db.transaction(() async {
    final row = await (_db.select(_db.ownUpiIds)..where((u) => u.upiId.equals(upiId))).getSingleOrNull();
    await (_db.delete(_db.ownUpiIds)..where((u) => u.upiId.equals(upiId))).go();
    return row;
  });

  Future<void> restore(UpiIdRow row) => _db.into(_db.ownUpiIds).insertOnConflictUpdate(row);

  /// Now, but after every other ID's, whatever the phone's clock says.
  Future<int> _latest() async {
    final newest = _db.ownUpiIds.shownAt.max();
    final row = await (_db.selectOnly(_db.ownUpiIds)..addColumns([newest])).getSingle();
    final last = row.read(newest) ?? 0;
    return last >= _now ? last + 1 : _now;
  }
}

/// One bank account's own UPI IDs; never empty.
class UpiIds {
  const UpiIds({required this.all, required this.shown});

  final List<String> all;

  /// The one whose QR shows first: the last one shown.
  final String shown;
}

@Riverpod(keepAlive: true)
UpiIdBook upiIdBook(Ref ref) => UpiIdBook(ref.watch(appDatabaseProvider));

/// The owner's UPI IDs by bank account, as they change.
@riverpod
Stream<Map<String, UpiIds>> ownUpiIds(Ref ref) => ref.watch(upiIdBookProvider).watch();
