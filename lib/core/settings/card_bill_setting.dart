import '../database/app_database.dart';
import 'settings_dao.dart';

/// The card bills the owner marked as paid (owner, 9 Dec 2026), one setting
/// each: `card_bills.paid.<card id>.<billing date, YYYY-MM-DD>`. A marked
/// bill counts as paid, whatever Loopd saw of its payments, and nothing of
/// it carries into the next bill. It records no money.
class CardBillsPaidStore {
  CardBillsPaidStore(AppDatabase database) : _dao = SettingsDao(database);

  static const prefix = 'card_bills.paid.';

  final SettingsDao _dao;

  static String keyOf(String accountId, DateTime billingDate) =>
      '$prefix$accountId.${billingDate.year}-${_two(billingDate.month)}-${_two(billingDate.day)}';

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// The keys of every marked bill.
  Future<Set<String>> marked() async => (await _dao.readAll(prefix)).keys.toSet();

  Future<void> mark(String accountId, DateTime billingDate) => _dao.write(keyOf(accountId, billingDate), '1');

  Future<void> unmark(String accountId, DateTime billingDate) => _dao.remove(keyOf(accountId, billingDate));

  /// An event after every change to the settings.
  Stream<void> watchChanges() => _dao.watchChanges();
}
