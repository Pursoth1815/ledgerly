import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import 'account_digits.dart';
import 'alert_email.dart';
import 'ledger_dao.dart';
import 'ledger_defaults.dart';
import 'ledger_rules.dart';
import 'ledger_types.dart';
import 'lending_types.dart';
import 'spending_trends.dart';

part 'ledger_engine.g.dart';
part 'ledger_lending.dart';
part 'ledger_split.dart';

/// A balance as the ledger knows it (proposal section 13). With a starting
/// point (an opening balance, or an Update count of Cash in hand) it is the
/// tracked balance; without one it is only the movement since tracking
/// began.
class AccountBalance {
  const AccountBalance({required this.paise, this.openingAsOf});

  /// In the ledger's sign: positive is money held or owed to you; a card's
  /// negative is the amount owed.
  final int paise;

  /// When the starting point was set.
  final DateTime? openingAsOf;

  bool get hasOpening => openingAsOf != null;
}

/// Cash in hand as Accounts and cards shows it.
class CashInHand {
  const CashInHand({required this.balance, this.lastInPaise, this.lastInAt});

  /// Before the first count this starts from ₹0 and follows what is
  /// recorded; each count sets it again.
  final AccountBalance balance;

  /// The latest Update count.
  DateTime? get lastCountAt => balance.openingAsOf;

  /// The latest money moved in from a bank, such as an ATM withdrawal.
  final int? lastInPaise;
  final DateTime? lastInAt;
}

/// Every money movement goes through here (ADR 0006): expenses, refunds,
/// lending (`ledger_lending.dart`), income, transfers (including ATM withdrawals into Cash in hand), card
/// settlements and Update count. Modules never write money rows
/// themselves, so the totals cannot disagree.
///
/// Each command checks the posting shape for its kind, writes in one
/// database transaction, and keeps a revision with a full snapshot.
class LedgerEngine {
  LedgerEngine(this._db, {DateTime Function()? clock, Random? random})
    : _dao = LedgerDao(_db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final AppDatabase _db;
  final LedgerDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  // --- Set-up -------------------------------------------------------------

  /// Creates Cash in hand, the bookkeeping accounts and the default
  /// categories, if they are missing. Safe to run on every start.
  ///
  /// A default added in a later version takes its own colour and icon when
  /// free, otherwise the first free colour; it is not added while the owner
  /// has a category of that name, or has no colour left. A default keeps
  /// its fixed name (owner, 8 Dec 2026): one renamed before then, or Fun,
  /// now Movies, gets it back unless another category has it. Fun's star
  /// becomes the film icon when that is free.
  ///
  /// A former default that no expense or refund uses goes. One that is used
  /// stays as the owner's own, which they can delete.
  Future<void> ensureDefaults() => _db.transaction(() async {
    final now = _now;
    Future<void> system(String id, AccountKind kind, String name) => _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(id: id, kind: kind.db, name: name, createdAt: now),
          mode: InsertMode.insertOrIgnore,
        );
    await system(SystemAccounts.cash, AccountKind.cash, 'Cash in hand');
    await system(SystemAccounts.adjustment, AccountKind.adjustment, 'Adjustments');
    await system(SystemAccounts.opening, AccountKind.opening, 'Opening balances');
    await system(SystemAccounts.income, AccountKind.income, 'Income');
    await system(SystemAccounts.writeOff, AccountKind.writeOff, 'Written off');
    // A default added in a later version (Misc, Insurance, Investments)
    // joins an existing install after the categories already there, and
    // Misc then moves back to the end.
    for (final (id, name, colour, icon) in defaultCategories) {
      final others = (await _dao.activeAccounts(AccountKind.category)).where((a) => a.id != id);
      final nameTaken = others.any((a) => a.name.toLowerCase() == name.toLowerCase());
      final looks = (await _db.select(_db.categories).get()).where((k) => k.accountId != id);
      bool colourFree(int i) => looks.every((k) => k.colour != i);
      bool iconFree(String key) => looks.every((k) => k.icon != key);
      final row = await _dao.getAccount(id);
      if (row != null) {
        if (row.name != name && !nameTaken) {
          await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(name: Value(name)));
        }
        final former = formerDefaultIcons[id];
        if (former != null && iconFree(icon)) {
          await (_db.update(_db.categories)..where((c) => c.accountId.equals(id) & c.icon.equals(former))).write(
            CategoriesCompanion(icon: Value(icon)),
          );
        }
        continue;
      }
      final freeColour = colourFree(colour)
          ? colour
          : List.generate(categoryColours, (i) => i).where(colourFree).firstOrNull;
      if (nameTaken || freeColour == null || !iconFree(icon)) continue;
      await system(id, AccountKind.category, name);
      final order = await _dao.lastCategoryOrder() + 1;
      await _db
          .into(_db.categories)
          .insert(CategoriesCompanion.insert(accountId: id, colour: freeColour, icon: icon, sortOrder: order));
    }
    await _keepMiscLast();
    for (final id in formerDefaultCategoryIds) {
      final row = await _dao.getAccount(id);
      if (row == null || row.removedAt != null || (await _dao.liveTransactionsOn({id})).isNotEmpty) continue;
      await (_db.delete(_db.categories)..where((c) => c.accountId.equals(id))).go();
      await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(removedAt: Value(now)));
    }
  });

  // --- Accounts and categories -------------------------------------------

  /// Adds a bank account (used for UPI) or a credit card. It becomes the
  /// default of its kind only when [makeDefault] is set; there may be none.
  ///
  /// [last4], when given, must be four digits, or three for a bank account
  /// whose SMS show only three (owner, 1 Dec 2026). The same digits cannot be
  /// saved twice among bank accounts, or twice among cards, whatever the
  /// bank (owner, 18 Nov 2026), and one bank cannot have the same ending
  /// twice ([digitsTakenBy]). A bank account and a card may share them.
  ///
  /// [alertEmail], when given, must look like an email address
  /// ([normaliseAlertEmail]); it is saved in lower case. Several accounts may
  /// share one.
  Future<String> addAccount({
    required AccountKind kind,
    required String name,
    String? bankName,
    String? bankCode,
    String? last4,
    int? billDueDay,
    String? alertEmail,
    bool makeDefault = false,
  }) async {
    if (kind != AccountKind.bank && kind != AccountKind.creditCard) {
      throw const LedgerException(LedgerFailure.invalidAccount);
    }
    _checkBillDueDay(kind, billDueDay);
    final email = _checkAlertEmail(alertEmail);
    final nickname = name.trim();
    final bank = bankName?.trim();
    if (nickname.isEmpty || (bank != null && bank.isEmpty)) throw const LedgerException(LedgerFailure.invalidAccount);
    if (last4 != null && !digitsComplete(kind, last4)) {
      throw const LedgerException(LedgerFailure.invalidAccount);
    }
    return _db.transaction(() async {
      if (last4 != null && digitsTakenBy(await accounts(kind), last4, bankCode: bankCode, bankName: bank) != null) {
        throw const LedgerException(LedgerFailure.duplicateAccount);
      }
      final id = _newId();
      if (makeDefault) await _clearDefault(kind);
      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              kind: kind.db,
              name: nickname,
              bankName: Value(bank),
              bankCode: Value(bankCode),
              last4: Value(last4),
              billDueDay: Value(billDueDay),
              alertEmail: Value(email),
              isDefault: Value(makeDefault),
              createdAt: _now,
            ),
          );
      return id;
    });
  }

  /// Saves what Account details can change: the nickname, whether it is the
  /// default of its kind, a credit card's bill due day, and, when given, the
  /// bank and the last digits. Past expenses stay on this account, so they
  /// show the new name and digits. The digits follow the same rules as in
  /// [addAccount], because they link each SMS. A new bank is checked too: its
  /// other accounts may have the same ending. [alertEmail], when given, sets
  /// the alert email, or clears it when its address is null; left out, the
  /// alert email stays as it is. [payDays], when given, sets a card's due
  /// date as days after its billing date, or clears it when null; left out,
  /// it stays, unless the billing date is cleared, which clears it too.
  /// [forFamily], when given, says whether new payments start as "Not my
  /// spending"; saved ones stay as they are ([markAllNotMine] changes them).
  Future<void> saveAccountDetails(
    String accountId, {
    required String nickname,
    required bool isDefault,
    int? billDueDay,
    ({int? days})? payDays,
    ({String name, String? code})? bank,
    String? last4,
    ({String? address})? alertEmail,
    bool? forFamily,
  }) => _db.transaction(() async {
    final account = await _dao.getAccount(accountId);
    if (account == null || account.removedAt != null) throw const LedgerException(LedgerFailure.notFound);
    final kind = AccountKind.fromDb(account.kind);
    if (kind != AccountKind.bank && kind != AccountKind.creditCard) {
      throw const LedgerException(LedgerFailure.invalidAccount);
    }
    final name = nickname.trim();
    if (name.isEmpty) throw const LedgerException(LedgerFailure.invalidAccount);
    _checkBillDueDay(kind, billDueDay);
    _checkPayDays(kind, payDays?.days);
    final email = alertEmail == null ? null : _checkAlertEmail(alertEmail.address);
    final bankName = bank?.name.trim();
    if (bankName != null && bankName.isEmpty) throw const LedgerException(LedgerFailure.invalidAccount);
    if (last4 != null && !digitsComplete(kind, last4)) throw const LedgerException(LedgerFailure.invalidAccount);
    final digits = last4 ?? account.last4;
    if (digits != null && (last4 != null || bank != null)) {
      final taken = digitsTakenBy(
        (await accounts(kind)).where((other) => other.id != accountId),
        digits,
        bankCode: bank == null ? account.bankCode : bank.code,
        bankName: bank == null ? account.bankName : bankName,
      );
      if (taken != null) throw const LedgerException(LedgerFailure.duplicateAccount);
    }
    if (isDefault) await _clearDefault(kind);
    await (_db.update(_db.accounts)..where((a) => a.id.equals(accountId))).write(
      AccountsCompanion(
        name: Value(name),
        isDefault: Value(isDefault),
        billDueDay: Value(billDueDay),
        billPayDays: billDueDay == null
            ? const Value(null)
            : (payDays == null ? const Value.absent() : Value(payDays.days)),
        bankName: bank == null ? const Value.absent() : Value(bankName),
        bankCode: bank == null ? const Value.absent() : Value(bank.code),
        last4: last4 == null ? const Value.absent() : Value(last4),
        alertEmail: alertEmail == null ? const Value.absent() : Value(email),
        forFamily: forFamily == null ? const Value.absent() : Value(forFamily),
      ),
    );
  });

  /// An alert email in lower case, or null when none is given. One that
  /// does not look like an address is refused.
  static String? _checkAlertEmail(String? address) {
    if (address == null) return null;
    return normaliseAlertEmail(address) ?? (throw const LedgerException(LedgerFailure.invalidAccount));
  }

  /// Only a credit card has a due day, from 1 to 31.
  static void _checkPayDays(AccountKind kind, int? days) {
    if (days != null && (kind != AccountKind.creditCard || days < 1 || days > LedgerAccount.mostPayDays)) {
      throw const LedgerException(LedgerFailure.invalidAccount);
    }
  }

  static void _checkBillDueDay(AccountKind kind, int? day) {
    if (day != null && (kind != AccountKind.creditCard || day < 1 || day > 31)) {
      throw const LedgerException(LedgerFailure.invalidAccount);
    }
  }

  /// Makes [accountId] the one default of its kind.
  Future<void> setDefault(String accountId) => _db.transaction(() async {
    final account = await _dao.getAccount(accountId) ?? (throw const LedgerException(LedgerFailure.notFound));
    if (account.removedAt != null) throw const LedgerException(LedgerFailure.accountRemoved);
    await _clearDefault(AccountKind.fromDb(account.kind));
    await (_db.update(
      _db.accounts,
    )..where((a) => a.id.equals(accountId))).write(const AccountsCompanion(isDefault: Value(true)));
  });

  Future<void> _clearDefault(AccountKind kind) => (_db.update(
    _db.accounts,
  )..where((a) => a.kind.equals(kind.db))).write(const AccountsCompanion(isDefault: Value(false)));

  /// Removes an account or card. Its past transactions stay, under the name
  /// they were saved with; there is no archived state. Removing the default
  /// leaves no default until you choose one.
  Future<void> removeAccount(String accountId) async {
    if (SystemAccounts.all.contains(accountId)) throw const LedgerException(LedgerFailure.systemAccount);
    await _db.transaction(() async {
      final account = await _dao.getAccount(accountId) ?? (throw const LedgerException(LedgerFailure.notFound));
      if (account.removedAt != null) return;
      await (_db.update(_db.accounts)..where((a) => a.id.equals(account.id))).write(
        AccountsCompanion(removedAt: Value(_now), isDefault: const Value(false)),
      );
    });
  }

  /// The longest category name, so it fits a chip in the expense form.
  static const categoryNameMax = 20;

  /// The colours in the category palette, 0 to 24: one for each icon.
  static const categoryColours = 25;

  /// The most categories there can be: each needs a colour and an icon of
  /// its own, and there are twenty-five of each (owner, 18 Nov 2026).
  static const categoryMax = categoryColours;

  /// Adds a category with a name, a colour (0 to 24) and an icon. It goes
  /// last in the list, just before Misc. Names are unique, ignoring case and spaces, and no
  /// two categories share a colour or an icon (owner, 18 Nov 2026), so there
  /// are at most [categoryMax].
  Future<String> addCategory({required String name, required int colour, required String icon}) =>
      _db.transaction(() async {
        final count = (await _dao.activeAccounts(AccountKind.category)).length;
        if (count >= categoryMax) throw const LedgerException(LedgerFailure.categoryLimit);
        final clean = await _checkCategory(name, colour, icon);
        final id = _newId();
        final last = await _dao.lastCategoryOrder();
        await _db
            .into(_db.accounts)
            .insert(AccountsCompanion.insert(id: id, kind: AccountKind.category.db, name: clean, createdAt: _now));
        await _db
            .into(_db.categories)
            .insert(CategoriesCompanion.insert(accountId: id, colour: colour, icon: icon, sortOrder: last + 1));
        await _keepMiscLast();
        return id;
      });

  /// Misc always comes last (owner, 8 Dec 2026): after a default added in a
  /// later version, and after a category the owner adds.
  Future<void> _keepMiscLast() async {
    final looks = await _db.select(_db.categories).get();
    final misc = looks.where((k) => k.accountId == miscCategoryId).firstOrNull;
    if (misc == null || looks.every((k) => k.accountId == miscCategoryId || k.sortOrder < misc.sortOrder)) return;
    final last = looks.map((k) => k.sortOrder).reduce(max);
    await (_db.update(
      _db.categories,
    )..where((c) => c.accountId.equals(miscCategoryId))).write(CategoriesCompanion(sortOrder: Value(last + 1)));
  }

  /// Renames, recolours or changes the icon of a category. Its past
  /// expenses move with it, because they point at the category, not its name.
  /// A default category keeps its name: only its colour and icon change
  /// (owner, 8 Dec 2026).
  Future<void> updateCategory(String accountId, {String? name, int? colour, String? icon}) => _db.transaction(() async {
    final row = await _dao.getAccount(accountId);
    if (row == null || row.kind != AccountKind.category.db) throw const LedgerException(LedgerFailure.notFound);
    if (name != null &&
        defaultCategoryIds.contains(accountId) &&
        name.trim().replaceAll(RegExp(r'\s+'), ' ') != row.name) {
      throw const LedgerException(LedgerFailure.builtInCategory);
    }
    final current = await (_db.select(_db.categories)..where((c) => c.accountId.equals(accountId))).getSingle();
    final clean = await _checkCategory(
      name ?? row.name,
      colour ?? current.colour,
      icon ?? current.icon,
      except: accountId,
    );
    await (_db.update(_db.accounts)..where((a) => a.id.equals(accountId))).write(AccountsCompanion(name: Value(clean)));
    await (_db.update(_db.categories)..where((c) => c.accountId.equals(accountId))).write(
      CategoriesCompanion(
        colour: colour == null ? const Value.absent() : Value(colour),
        icon: icon == null ? const Value.absent() : Value(icon),
      ),
    );
  });

  /// How many live expenses use any of [categoryIds], all time.
  Future<int> countCategoryExpenses(Iterable<String> categoryIds) async =>
      (await _dao.liveTransactionsOn(categoryIds)).where((t) => t.kind == TransactionKind.expense.db).length;

  /// Deletes categories the owner added, after moving their expenses and
  /// refunds to [moveTo] (Misc unless they choose another). Each moved one
  /// gets an edit revision, as if recategorised by hand. The category is
  /// removed like an account, so deleted transactions keep pointing at it;
  /// its colour and icon are free again. Default categories cannot be
  /// deleted.
  Future<void> deleteCategories(Iterable<String> categoryIds, {String moveTo = miscCategoryId}) =>
      _db.transaction(() async {
        final ids = categoryIds.toSet();
        if (ids.isEmpty) return;
        if (ids.any(defaultCategoryIds.contains) || ids.contains(moveTo)) {
          throw const LedgerException(LedgerFailure.builtInCategory);
        }
        for (final id in {...ids, moveTo}) {
          final row = await _dao.getAccount(id);
          if (row == null || row.kind != AccountKind.category.db || row.removedAt != null) {
            throw const LedgerException(LedgerFailure.notFound);
          }
        }
        // Purchases first: a refund must follow its purchase's category.
        final moving = await _dao.liveTransactionsOn(ids);
        moving.sort(
          (a, b) => (a.kind == TransactionKind.refund.db ? 1 : 0) - (b.kind == TransactionKind.refund.db ? 1 : 0),
        );
        for (final row in {for (final t in moving) t.id: t}.values) {
          final postings = await _dao.getPostings(row.id);
          final moved = <String, int>{};
          for (final MapEntry(key: account, value: paise) in postings.entries) {
            final to = ids.contains(account) ? moveTo : account;
            moved[to] = (moved[to] ?? 0) + paise;
          }
          await _write(row.id, _entryOf(row, postings).withPostings(moved), action: 'edit', existing: row);
        }
        await (_db.delete(_db.categories)..where((c) => c.accountId.isIn(ids))).go();
        await (_db.update(_db.accounts)..where((a) => a.id.isIn(ids))).write(AccountsCompanion(removedAt: Value(_now)));
      });

  /// Checks a category's name, colour and icon against the others, and
  /// returns the name with spaces tidied. The table's unique keys back this
  /// up.
  Future<String> _checkCategory(String name, int colour, String icon, {String? except}) async {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty ||
        clean.length > categoryNameMax ||
        colour < 0 ||
        colour >= categoryColours ||
        icon.trim().isEmpty) {
      throw const LedgerException(LedgerFailure.invalidCategory);
    }
    final others = await _dao.activeAccounts(AccountKind.category);
    if (others.any((a) => a.id != except && a.name.toLowerCase() == clean.toLowerCase())) {
      throw const LedgerException(LedgerFailure.duplicateCategory);
    }
    final looks = await _db.select(_db.categories).get();
    if (looks.any((k) => k.accountId != except && (k.colour == colour || k.icon == icon))) {
      throw const LedgerException(LedgerFailure.categoryLookTaken);
    }
    return clean;
  }

  // --- Money ---------------------------------------------------------------

  /// An expense: the category goes up, the funding account goes down. The
  /// method must fit the account (UPI → bank, Credit Card → card, Cash →
  /// Cash in hand). A card paid by UPI QR is [PaymentMethod.creditCard] with
  /// channel `upi_qr`.
  ///
  /// A detected payment passes the [id] it was given when it was detected
  /// (ADR 0007), so confirming it twice can never save it twice.
  ///
  /// With [notMine] it was paid for someone else, such as family (owner,
  /// 29 Dec 2026): it counts in its card's bill and in no spending total.
  Future<String> recordExpense({
    required int amountPaise,
    required PaymentMethod method,
    required String fundingAccountId,
    required String categoryId,
    required DateTime occurredAt,
    String? merchant,
    String? note,
    String? channel,
    String? id,
    bool notMine = false,
  }) => _create(
    _expenseEntry(
      amountPaise: amountPaise,
      method: method,
      fundingAccountId: fundingAccountId,
      categoryId: categoryId,
      occurredAt: occurredAt,
      merchant: merchant,
      note: note,
      channel: channel,
      notMine: notMine,
    ),
    id: id,
  );

  /// What was typed in by hand that a bank SMS may be about (proposal
  /// section 5, step 7): the live expenses, loans and money paid back from
  /// [accountId], or with [moneyIn] the live repayments, borrowings and refunds into
  /// it, for exactly [amountPaise] and dated within [window] of [around]. A
  /// split bill is found by its whole bill: the expense with its friends'
  /// shares, which are never found on their own.
  Future<List<String>> recordedLike({
    required int amountPaise,
    required String accountId,
    required DateTime around,
    bool moneyIn = false,
    Duration window = const Duration(days: 1),
  }) async {
    final at = around.toUtc().millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          'SELECT t.id FROM ledger_transactions t '
          "WHERE t.kind IN (${moneyIn ? "'repayment', 'borrow', 'refund'" : "'expense', 'loan', 'pay_back'"}) AND t.deleted_at IS NULL "
          'AND t.split_of IS NULL AND t.occurred_at BETWEEN ? AND ? '
          'AND (SELECT SUM(p.amount_paise) FROM postings p JOIN ledger_transactions x ON x.id = p.transaction_id '
          'WHERE p.account_id = ? AND x.deleted_at IS NULL AND (x.id = t.id OR x.split_of = t.id)) = ? '
          'ORDER BY ABS(t.occurred_at - ?)',
          variables: [
            Variable.withInt(at - window.inMilliseconds),
            Variable.withInt(at + window.inMilliseconds),
            Variable.withString(accountId),
            Variable.withInt(moneyIn ? amountPaise : -amountPaise),
            Variable.withInt(at),
          ],
          readsFrom: {_db.ledgerTransactions, _db.postings},
        )
        .get();
    return [for (final row in rows) row.read<String>('id')];
  }

  /// Changes an expense: method, account or card, category, amount, date,
  /// merchant or note. The id, its refunds and its SMS links stay. Without
  /// [notMine], whether it is the owner's spending stays too.
  Future<void> editExpense(
    String id, {
    required int amountPaise,
    required PaymentMethod method,
    required String fundingAccountId,
    required String categoryId,
    required DateTime occurredAt,
    String? merchant,
    String? note,
    String? channel,
    bool? notMine,
  }) async => _replace(
    id,
    _expenseEntry(
      amountPaise: amountPaise,
      method: method,
      fundingAccountId: fundingAccountId,
      categoryId: categoryId,
      occurredAt: occurredAt,
      merchant: merchant,
      note: note,
      channel: channel,
      notMine: notMine ?? (await _dao.getTransaction(id))?.notMine ?? false,
    ),
    action: 'edit',
  );

  /// The saved payments from [accountId] that can still become "Not my
  /// spending" (30g): how many, and what they count for now. A split bill is
  /// left out: the owner's share is their own.
  Future<({int count, int paise})> stillMine(String accountId) async {
    final entries = await _stillMine(accountId);
    return (count: entries.length, paise: entries.fold(0, (sum, e) => sum + e.countedPaise));
  }

  Future<List<SpendingEntry>> _stillMine(String accountId) async => [
    for (final e in await _spendingEntries('0000-01-01', '9999-12-31'))
      if (e.accountId == accountId && !e.isRefund && !e.notMine && e.splitPaise == 0) e,
  ];

  /// "Change all": makes every payment [stillMine] counts "Not my spending",
  /// as one change. Returns one of them and its new revision, for [undo],
  /// which takes them all back; null when there is none.
  Future<({String id, int revision})?> markAllNotMine(String accountId) => _db.transaction(() async {
    ({String id, int revision})? first;
    final operation = _newId();
    for (final e in await _stillMine(accountId)) {
      final row = (await _dao.getTransaction(e.id))!;
      final entry = _entryOf(row, await _dao.getPostings(e.id)).asNotMine();
      await _write(e.id, entry, action: 'edit', existing: row, operation: operation);
      first ??= (id: e.id, revision: row.revision + 1);
    }
    return first;
  });

  LedgerEntry _expenseEntry({
    required int amountPaise,
    required PaymentMethod method,
    required String fundingAccountId,
    required String categoryId,
    required DateTime occurredAt,
    String? merchant,
    String? note,
    String? channel,
    bool notMine = false,
  }) {
    _positive(amountPaise);
    return LedgerEntry(
      kind: TransactionKind.expense,
      notMine: notMine,
      method: method,
      channel: channel,
      occurredAt: occurredAt,
      merchant: merchant,
      note: note,
      postings: {categoryId: amountPaise, fundingAccountId: -amountPaise},
    );
  }

  /// A refund of [originalId]: the money comes back to [destinationAccountId]
  /// (the same card, a bank account or cash) and the original's category goes
  /// down. Refunds can never add up to more than the original. A detected
  /// refund passes its [id], as in [recordExpense].
  Future<String> recordRefund({
    required String originalId,
    required int amountPaise,
    required PaymentMethod method,
    required String destinationAccountId,
    required DateTime occurredAt,
    String? note,
    String? id,
  }) async => _create(
    await _refundEntry(
      originalId: originalId,
      amountPaise: amountPaise,
      method: method,
      destinationAccountId: destinationAccountId,
      occurredAt: occurredAt,
      note: note,
    ),
    id: id,
  );

  /// Money back onto [cardId] for a purchase Loopd does not have ("Not in
  /// Loopd", owner, 29 Dec 2026): a correction outside spending, which only
  /// lowers the card's bill of that day.
  Future<String> recordBillCredit({
    required int amountPaise,
    required String cardId,
    required DateTime occurredAt,
    String? id,
  }) async {
    _positive(amountPaise);
    final kinds = await _dao.accountKinds([cardId]);
    if (kinds[cardId] != AccountKind.creditCard) throw const LedgerException(LedgerFailure.methodMismatch);
    return _create(
      LedgerEntry(
        kind: TransactionKind.adjustment,
        occurredAt: occurredAt,
        postings: {cardId: amountPaise, SystemAccounts.adjustment: -amountPaise},
      ),
      id: id,
    );
  }

  /// The purchases a refund of [amountPaise] onto card [cardId] at [at] may
  /// be for (30f; owner, 29 Dec 2026): on that card, bought by that day and
  /// at most 90 days before, with at least that much not refunded yet. The
  /// same amount first, then the newest.
  Future<List<SpendingEntry>> refundPurchases({
    required String cardId,
    required int amountPaise,
    required DateTime at,
  }) async {
    final day = DateTime(at.year, at.month, at.day);
    final entries = await _spendingEntries(
      _localDate(DateTime(day.year, day.month, day.day - 90)),
      _localDate(DateTime(day.year, day.month, day.day + 1)),
    );
    final fits = [
      for (final e in entries)
        if (!e.isRefund && e.accountId == cardId && e.amountPaise - e.refundedPaise >= amountPaise) e,
    ];
    return [...fits.where((e) => e.amountPaise == amountPaise), ...fits.where((e) => e.amountPaise != amountPaise)];
  }

  /// Changes a refund: the amount, where the money came back to, the date or
  /// the note. It stays linked to the same purchase.
  Future<void> editRefund(
    String id, {
    required int amountPaise,
    required PaymentMethod method,
    required String destinationAccountId,
    required DateTime occurredAt,
    String? note,
  }) async {
    final row = await _dao.getTransaction(id);
    if (row == null || row.kind != TransactionKind.refund.db) throw const LedgerException(LedgerFailure.notFound);
    return _replace(
      id,
      await _refundEntry(
        originalId: row.refundOf!,
        amountPaise: amountPaise,
        method: method,
        destinationAccountId: destinationAccountId,
        occurredAt: occurredAt,
        note: note,
      ),
      action: 'edit',
    );
  }

  Future<LedgerEntry> _refundEntry({
    required String originalId,
    required int amountPaise,
    required PaymentMethod method,
    required String destinationAccountId,
    required DateTime occurredAt,
    String? note,
  }) async {
    _positive(amountPaise);
    final original = await _dao.getTransaction(originalId);
    if (original == null || original.deletedAt != null || original.kind != TransactionKind.expense.db) {
      throw const LedgerException(LedgerFailure.refundWithoutOriginal);
    }
    final kinds = await _dao.accountKinds((await _dao.getPostings(originalId)).keys);
    final category = kinds.entries.firstWhere((entry) => entry.value == AccountKind.category).key;
    return LedgerEntry(
      kind: TransactionKind.refund,
      method: method,
      occurredAt: occurredAt,
      note: note,
      merchant: original.merchant,
      refundOf: originalId,
      postings: {destinationAccountId: amountPaise, category: -amountPaise},
    );
  }

  /// Money received, such as salary, into a bank account or Cash in hand.
  /// Never mixed into spending.
  Future<String> recordIncome({
    required int amountPaise,
    required String toAccountId,
    required DateTime occurredAt,
    String incomeAccountId = SystemAccounts.income,
    String? source,
    String? note,
  }) {
    _positive(amountPaise);
    return _create(
      LedgerEntry(
        kind: TransactionKind.income,
        occurredAt: occurredAt,
        merchant: source,
        note: note,
        postings: {toAccountId: amountPaise, incomeAccountId: -amountPaise},
      ),
    );
  }

  /// Money moved between your own accounts. An ATM withdrawal is a transfer
  /// from a bank account to Cash in hand. Never spending.
  Future<String> recordTransfer({
    required int amountPaise,
    required String fromAccountId,
    required String toAccountId,
    required DateTime occurredAt,
    String? note,
  }) {
    _positive(amountPaise);
    if (fromAccountId == toAccountId) throw const LedgerException(LedgerFailure.wrongShape);
    return _create(
      LedgerEntry(
        kind: TransactionKind.transfer,
        occurredAt: occurredAt,
        note: note,
        postings: {toAccountId: amountPaise, fromAccountId: -amountPaise},
      ),
    );
  }

  /// Paying a credit card bill: a settlement, not an expense, because the
  /// purchases were counted when they were made.
  Future<String> recordCardPayment({
    required int amountPaise,
    required String fromBankId,
    required String cardId,
    required DateTime occurredAt,
    String? note,
  }) {
    _positive(amountPaise);
    return _create(
      LedgerEntry(
        kind: TransactionKind.cardPayment,
        occurredAt: occurredAt,
        note: note,
        postings: {cardId: amountPaise, fromBankId: -amountPaise},
      ),
    );
  }

  /// Update count: you type what is really in your wallet, and that is Cash
  /// in hand from then on. A new count replaces the last one.
  ///
  /// Anything dated after the count changes Cash in hand as usual. Anything
  /// dated before it is already in the count, even when it is recorded
  /// later, such as an ATM SMS read after you counted. A count is not
  /// spending or income, so it writes no money row: it is kept as a
  /// checkpoint ([CheckpointSource.count]), and ₹0 is a valid count.
  Future<void> countCash(int actualPaise, {DateTime? at}) async {
    if (actualPaise < 0) throw const LedgerException(LedgerFailure.invalidAmount);
    await _checkpoint(SystemAccounts.cash, actualPaise, asOf: at ?? _clock(), source: CheckpointSource.count);
  }

  /// An optional opening balance, as of a day you choose. The tracked
  /// balance is the opening balance plus everything dated after it.
  Future<String> setOpeningBalance(String accountId, int paise, {required DateTime asOf}) {
    if (paise == 0) throw const LedgerException(LedgerFailure.invalidAmount);
    return _create(
      LedgerEntry(
        kind: TransactionKind.openingBalance,
        occurredAt: asOf,
        postings: {accountId: paise, SystemAccounts.opening: -paise},
      ),
    );
  }

  /// A balance you checked in your bank or card app, in the ledger's sign:
  /// a card's amount owed is negative.
  Future<String> addCheckpoint(String accountId, int actualPaise, {required DateTime asOf, String? note}) =>
      _checkpoint(accountId, actualPaise, asOf: asOf, source: CheckpointSource.manual, note: note);

  Future<String> _checkpoint(
    String accountId,
    int actualPaise, {
    required DateTime asOf,
    required String source,
    String? note,
  }) async {
    final id = _newId();
    await _db
        .into(_db.balanceCheckpoints)
        .insert(
          BalanceCheckpointsCompanion.insert(
            id: id,
            accountId: accountId,
            asOf: asOf.toUtc().millisecondsSinceEpoch,
            actualPaise: actualPaise,
            source: source,
            note: Value(note),
            createdAt: _now,
          ),
        );
    return id;
  }

  // --- Delete and undo -------------------------------------------------------

  /// Soft-deletes a transaction. A purchase with live refunds is deleted only
  /// together with them, as an explicit choice ([withRefunds]). A split
  /// bill goes with its friends' shares, unless one of them has paid some
  /// back ([LedgerFailure.loanHasRepayments]). Returns its revision, for
  /// [undo].
  Future<int> delete(String id, {bool withRefunds = false}) => _db.transaction(() async {
    final row = await _dao.getTransaction(id) ?? (throw const LedgerException(LedgerFailure.notFound));
    if (row.deletedAt != null) return row.revision;
    final refunds = await _dao.activeRefunds(id);
    if (refunds.isNotEmpty && !withRefunds) throw const LedgerException(LedgerFailure.hasLiveRefunds);
    final operation = _newId();
    for (final refund in refunds) {
      await _setDeleted(refund, deleted: true, operation: operation);
    }
    await _setDeleted(row, deleted: true, operation: operation);
    for (final share in await _dao.splitLoans(id)) {
      await _setDeleted(share, deleted: true, operation: operation);
    }
    return row.revision + 1;
  });

  /// Undoes the latest change to a transaction by applying the snapshot
  /// before it, as a new revision. Works only while nothing has changed since
  /// [expectedRevision] (the revision the person saw).
  Future<void> undo(String id, {required int expectedRevision}) => _db.transaction(() async {
    final row = await _dao.getTransaction(id) ?? (throw const LedgerException(LedgerFailure.notFound));
    if (row.revision != expectedRevision) throw const LedgerException(LedgerFailure.changedSince);
    final operation = (await _dao.getRevision(id, expectedRevision))?.operationId;
    if (expectedRevision == 1) {
      // Undoing the creation removes it again, with a split bill's shares.
      if ((await _dao.activeRefunds(id)).isNotEmpty) throw const LedgerException(LedgerFailure.hasLiveRefunds);
      await _setDeleted(row, deleted: true, action: 'undo');
    } else {
      await _undoOne(row);
    }
    // A purchase deleted together with its refunds comes back with them, and
    // a split bill with its friends' shares. The purchase is first, because
    // a refund needs a live original.
    if (operation == null) return;
    for (final other in await _dao.revisionsOfOperation(operation)) {
      if (other.transactionId == id) continue;
      final refund = await _dao.getTransaction(other.transactionId);
      if (refund == null || refund.revision != other.revision) {
        throw const LedgerException(LedgerFailure.changedSince);
      }
      await _undoOne(refund);
    }
  });

  /// Applies the snapshot before [row]'s latest revision, as a new revision.
  /// One made by the change being undone is removed again.
  Future<void> _undoOne(LedgerTransaction row) async {
    if (row.revision == 1) return _setDeleted(row, deleted: true, action: 'undo');
    final previous =
        await _dao.getRevision(row.id, row.revision - 1) ?? (throw const LedgerException(LedgerFailure.notFound));
    final snapshot = _Snapshot.fromJson(previous.snapshotJson);
    if (snapshot.deleted) {
      await _setDeleted(row, deleted: true, action: 'undo');
    } else {
      await _write(row.id, snapshot.entry, action: 'undo', existing: row);
    }
  }

  // --- Reading ---------------------------------------------------------------

  /// The account's balance in the ledger's sign. From a starting point (the
  /// latest opening balance or Update count, whichever is later), only what
  /// is dated after it counts, so older history does not count twice.
  Future<AccountBalance> balanceOf(String accountId) async {
    DateTime utc(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    final opening = await _dao.getOpeningBalance(accountId);
    final count = await _dao.latestCount(accountId);
    if (count != null && (opening == null || count.asOf >= opening.occurredAt)) {
      final after = await _dao.accountTotal(accountId, after: count.asOf, createdFrom: count.createdAt);
      return AccountBalance(paise: count.actualPaise + after, openingAsOf: utc(count.asOf));
    }
    if (opening == null) return AccountBalance(paise: await _dao.accountTotal(accountId));
    final openingPaise = (await _dao.getPostings(opening.id))[accountId]!;
    final after = await _dao.accountTotal(
      accountId,
      after: opening.occurredAt,
      createdFrom: opening.createdAt,
      excluding: opening.id,
    );
    return AccountBalance(paise: openingPaise + after, openingAsOf: utc(opening.occurredAt));
  }

  /// The bank accounts or credit cards that are not removed, oldest first, as
  /// they change.
  Stream<List<LedgerAccount>> watchAccounts(AccountKind kind) =>
      _dao.watchActiveAccounts(kind).map((rows) => _accountsOf(kind, rows));

  /// The bank accounts or credit cards that are not removed, oldest first,
  /// read once.
  Future<List<LedgerAccount>> accounts(AccountKind kind) async => _accountsOf(kind, await _dao.activeAccounts(kind));

  static List<LedgerAccount> _accountsOf(AccountKind kind, List<Account> rows) => [
    for (final row in rows)
      LedgerAccount(
        id: row.id,
        kind: kind,
        nickname: row.name,
        bankName: row.bankName,
        bankCode: row.bankCode,
        last4: row.last4,
        billDueDay: row.billDueDay,
        billPayDays: row.billPayDays,
        alertEmail: row.alertEmail,
        isDefault: row.isDefault,
        forFamily: row.forFamily,
      ),
  ];

  /// The expense categories that are not removed, in their sheet order, as
  /// they change.
  Stream<List<LedgerCategory>> watchCategories() => _dao.watchActiveCategories().map(_categoriesOf);

  /// The same, read once.
  Future<List<LedgerCategory>> categories() async => _categoriesOf(await _dao.activeCategories());

  static List<LedgerCategory> _categoriesOf(List<(Account, Category)> rows) => [
    for (final (account, category) in rows)
      LedgerCategory(
        id: account.id,
        name: account.name,
        colour: category.colour,
        icon: category.icon,
        builtIn: defaultCategoryIds.contains(account.id),
      ),
  ];

  /// Those of [ids] that are saved and not deleted.
  Future<Set<String>> liveTransactions(Iterable<String> ids) => _dao.liveIds(ids);

  /// The bank account or card each of [ids] was paid from, by transaction id;
  /// cash is left out.
  Future<Map<String, String>> fundingOf(Iterable<String> ids) => _dao.fundingOf(ids);

  /// An expense to edit, or null when it is missing, deleted or not an
  /// expense.
  Future<ExpenseRecord?> getExpense(String id) async {
    final row = await _dao.getTransaction(id);
    if (row == null || row.deletedAt != null || row.kind != TransactionKind.expense.db) return null;
    final postings = await _dao.getPostings(id);
    final kinds = await _dao.accountKinds(postings.keys);
    String? accountWhere(bool Function(AccountKind kind) test) =>
        postings.keys.where((account) => test(kinds[account]!)).firstOrNull;
    final category = accountWhere((kind) => kind == AccountKind.category);
    final funding = accountWhere((kind) => kind.holdsMoney);
    if (category == null || funding == null) return null;
    return ExpenseRecord(
      shares: await _splitShares(id),
      id: id,
      revision: row.revision,
      amountPaise: postings[category]!,
      method: PaymentMethod.fromDb(row.paymentMethod!),
      fundingAccountId: funding,
      categoryId: category,
      occurredAt: DateTime.fromMillisecondsSinceEpoch(row.occurredAt, isUtc: true).toLocal(),
      channel: row.channel,
      merchant: row.merchant,
      note: row.note,
      notMine: row.notMine,
    );
  }

  /// A refund to edit, or null when it is missing, deleted or not a refund.
  Future<RefundRecord?> getRefund(String id) async {
    final row = await _dao.getTransaction(id);
    if (row == null || row.deletedAt != null || row.kind != TransactionKind.refund.db) return null;
    final postings = await _dao.getPostings(id);
    final kinds = await _dao.accountKinds(postings.keys);
    final destination = postings.keys.where((account) => kinds[account]!.holdsMoney).firstOrNull;
    if (destination == null) return null;
    return RefundRecord(
      id: id,
      revision: row.revision,
      originalId: row.refundOf!,
      amountPaise: postings[destination]!,
      method: PaymentMethod.fromDb(row.paymentMethod!),
      destinationAccountId: destination,
      occurredAt: DateTime.fromMillisecondsSinceEpoch(row.occurredAt, isUtc: true).toLocal(),
      note: row.note,
    );
  }

  /// What has already come back for the purchase [originalId], leaving out
  /// the refund [excluding] (the one being edited).
  Future<int> refundedPaise(String originalId, {String? excluding}) async {
    var total = 0;
    for (final refund in await _dao.activeRefunds(originalId, excluding: excluding)) {
      final postings = await _dao.getPostings(refund.id);
      total += refundAmount(postings, await _dao.accountKinds(postings.keys));
    }
    return total;
  }

  /// The live refunds of the purchase [originalId].
  Future<List<RefundRecord>> refundsOf(String originalId) async => [
    for (final row in await _dao.activeRefunds(originalId)) ?await getRefund(row.id),
  ];

  /// The same, as they change.
  Stream<List<RefundRecord>> watchRefunds(String originalId) =>
      _dao.watchLedgerChanges().asyncMap((_) => refundsOf(originalId));

  /// One bank account or card, removed or not, as screens show it. An
  /// expense can still point at a removed one.
  Future<LedgerAccount?> getAccount(String id) async {
    final row = await _dao.getAccount(id);
    if (row == null) return null;
    return LedgerAccount(
      id: row.id,
      kind: AccountKind.fromDb(row.kind),
      nickname: row.name,
      bankName: row.bankName,
      bankCode: row.bankCode,
      last4: row.last4,
      billDueDay: row.billDueDay,
      billPayDays: row.billPayDays,
      alertEmail: row.alertEmail,
      isDefault: row.isDefault,
      forFamily: row.forFamily,
    );
  }

  /// What was spent in each category in the calendar month of [month]
  /// (local time), net of refunds of those purchases: category id → paise.
  /// Categories with nothing spent are left out.
  Stream<Map<String, int>> watchCategorySpending(DateTime month) {
    final (from, to) = _monthRange(month);
    return _dao.watchLedgerChanges().asyncMap(
      (_) async => {for (final (id, paise) in SpendingReport(await _spendingEntries(from, to)).byCategory) id: paise},
    );
  }

  /// What each bank account, card and Cash in hand spent in the calendar
  /// month of [month] (local time), net of refunds of those purchases:
  /// account id → paise. Accounts with no spending are left out.
  Stream<Map<String, int>> watchMonthSpending(DateTime month) {
    final (from, to) = _monthRange(month);
    return _dao.watchLedgerChanges().asyncMap((_) => _dao.spendingByFunding(from, to));
  }

  /// Spending from the local day [from] up to [to] (end excluded), as it
  /// changes: purchases dated in it net of their refunds, and the refunds
  /// that came back in it, for the Money tab.
  Stream<SpendingReport> watchSpending(DateTime from, DateTime to) => _dao.watchLedgerChanges().asyncMap(
    (_) async => SpendingReport(await _spendingEntries(_localDate(from), _localDate(to))),
  );

  /// The same as [watchSpending], once: a card's bill (Phase 6, part 5).
  Future<SpendingReport> spending(DateTime from, DateTime to) async =>
      SpendingReport(await _spendingEntries(_localDate(from), _localDate(to)));

  /// Spending trends for [today] as they change (Phase 11, part 2): the
  /// last six months, the categories against the same days of last month
  /// and an average day of the week, from the same rows as [watchSpending].
  Stream<SpendingTrends> watchSpendingTrends(DateTime today) =>
      _dao.watchLedgerChanges().asyncMap((_) => spendingTrends(today));

  /// The same as [watchSpendingTrends], once.
  Future<SpendingTrends> spendingTrends(DateTime today) async {
    final day = DateTime(today.year, today.month, today.day);
    final entries = await _spendingEntries(
      SpendingTrends.dateKey(SpendingTrends.windowStart(day)),
      SpendingTrends.dateKey(DateTime(day.year, day.month, day.day + 1)),
    );
    return SpendingTrends.from(entries, today: day, firstDate: await _dao.firstExpenseDate());
  }

  /// Emits once now and again after every change to the accounts, the
  /// transactions or their postings.
  Stream<void> watchChanges() => _dao.watchLedgerChanges();

  /// The first local day of [month] and of the month after, as YYYY-MM-DD.
  static (String, String) _monthRange(DateTime month) {
    String day(int year, int m) => '${year + (m - 1) ~/ 12}-${((m - 1) % 12 + 1).toString().padLeft(2, '0')}-01';
    return (day(month.year, month.month), day(month.year, month.month + 1));
  }

  /// Cash in hand for the top of Accounts and cards, as it changes.
  Stream<CashInHand> watchCashInHand() => _dao.watchLedgerChanges().asyncMap((_) async {
    DateTime? time(int? ms) => ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    final withdrawal = await _dao.lastTransferInto(SystemAccounts.cash);
    return CashInHand(
      balance: await balanceOf(SystemAccounts.cash),
      lastInPaise: withdrawal?.$1,
      lastInAt: time(withdrawal?.$2),
    );
  });

  /// Checks every live transaction against the rules: shapes, sums, methods
  /// and refund limits. Returns one line per problem; empty when healthy.
  /// Runs in tests, on debug starts and after restores.
  Future<List<String>> healthCheck() async {
    final problems = <String>[];
    final kinds = await _dao.allAccountKinds();
    final postings = await _dao.allPostings();
    final live = await _dao.activeTransactions();
    final refunded = <String, int>{};
    for (final row in live) {
      final entry = _entryOf(row, postings[row.id] ?? const {});
      try {
        checkEntry(entry, kinds);
      } on LedgerException catch (error) {
        problems.add('${row.id} ${error.code}');
        continue;
      }
      if (entry.kind == TransactionKind.refund) {
        refunded.update(
          row.refundOf!,
          (sum) => sum + refundAmount(entry.postings, kinds),
          ifAbsent: () => refundAmount(entry.postings, kinds),
        );
      }
    }
    final byLoan = <String, List<LoanPosting>>{};
    for (final posting in await _dao.loanPostings()) {
      (byLoan[posting.loanId] ??= []).add(posting);
    }
    for (final MapEntry(key: loanId, value: loan) in byLoan.entries) {
      final problem = LedgerLending._loanProblem(loan);
      if (problem != null) problems.add('$loanId ${LedgerException(problem).code}');
    }
    final byId = {for (final row in live) row.id: row};
    for (final MapEntry(key: originalId, value: total) in refunded.entries) {
      final original = byId[originalId];
      if (original == null) {
        problems.add('$originalId ${const LedgerException(LedgerFailure.refundWithoutOriginal).code}');
      } else if (total > expenseAmount(postings[originalId]!, kinds)) {
        problems.add('$originalId ${const LedgerException(LedgerFailure.refundExceedsOriginal).code}');
      }
    }
    return problems;
  }

  // --- Writing ---------------------------------------------------------------

  void _positive(int paise) {
    if (paise <= 0) throw const LedgerException(LedgerFailure.invalidAmount);
  }

  Future<String> _create(LedgerEntry entry, {String? id, String? operation}) => _db.transaction(() async {
    if (id != null && await _dao.getTransaction(id) != null) {
      throw const LedgerException(LedgerFailure.alreadyRecorded);
    }
    final newId = id ?? _newId();
    await _write(newId, entry, action: 'create', operation: operation);
    return newId;
  });

  Future<void> _replace(String id, LedgerEntry entry, {required String action, String? operation}) =>
      _db.transaction(() async {
        final existing = await _dao.getTransaction(id) ?? (throw const LedgerException(LedgerFailure.notFound));
        if (existing.kind != entry.kind.db) throw const LedgerException(LedgerFailure.wrongShape);
        await _write(id, entry, action: action, existing: existing, operation: operation);
      });

  /// Checks [entry], then writes the transaction, its postings and a
  /// revision. The caller holds a database transaction.
  Future<void> _write(
    String id,
    LedgerEntry entry, {
    required String action,
    LedgerTransaction? existing,
    String? operation,
  }) async {
    final kinds = await _dao.accountKinds(entry.postings.keys);
    checkEntry(entry, kinds);
    if (existing == null) {
      // A refund may return to the account its purchase was paid from, even
      // if that account has been removed since.
      final own = entry.refundOf == null ? const <String>{} : (await _dao.getPostings(entry.refundOf!)).keys.toSet();
      for (final accountId in entry.postings.keys) {
        if (own.contains(accountId)) continue;
        if ((await _dao.getAccount(accountId))?.removedAt != null) {
          throw const LedgerException(LedgerFailure.accountRemoved);
        }
      }
    }
    if (entry.kind == TransactionKind.refund) await _checkRefundLimit(id, entry, kinds);
    if (entry.kind == TransactionKind.expense && existing != null) {
      // An edited purchase can never fall below what was already refunded.
      var refunded = 0;
      for (final refund in await _dao.activeRefunds(id)) {
        final postings = await _dao.getPostings(refund.id);
        refunded += refundAmount(postings, await _dao.accountKinds(postings.keys));
      }
      if (refunded > expenseAmount(entry.postings, kinds)) {
        throw const LedgerException(LedgerFailure.refundExceedsOriginal);
      }
    }
    final oldPostings = existing == null ? const <String, int>{} : await _dao.getPostings(id);

    final now = _now;
    final occurredAt = entry.occurredAt.toUtc().millisecondsSinceEpoch;
    final revision = (existing?.revision ?? 0) + 1;
    final companion = LedgerTransactionsCompanion(
      id: Value(id),
      kind: Value(entry.kind.db),
      paymentMethod: Value(entry.method?.db),
      channel: Value(entry.channel),
      occurredAt: Value(occurredAt),
      localDate: Value(_localDate(entry.occurredAt)),
      merchant: Value(entry.merchant),
      note: Value(entry.note),
      refundOf: Value(entry.refundOf),
      splitOf: Value(entry.splitOf),
      notMine: Value(entry.notMine),
      revision: Value(revision),
      createdAt: Value(existing?.createdAt ?? now),
      updatedAt: Value(now),
      deletedAt: const Value(null),
    );
    await _db.into(_db.ledgerTransactions).insertOnConflictUpdate(companion);
    await _dao.savePostings(id, entry.postings, _newId);
    await _checkLoans({...entry.postings.keys, ...oldPostings.keys});
    await _revision(id, revision, action, _Snapshot(entry, deleted: false), operation: operation);

    // Anything dated before a checked balance marks that check for a recheck.
    final earliest = existing == null ? occurredAt : min(occurredAt, existing.occurredAt);
    await _dao.markChecksStale({...entry.postings.keys, ...oldPostings.keys}, earliest);
  }

  Future<void> _checkRefundLimit(String id, LedgerEntry entry, Map<String, AccountKind> kinds) async {
    final original = await _dao.getTransaction(entry.refundOf!);
    if (original == null || original.deletedAt != null || original.kind != TransactionKind.expense.db) {
      throw const LedgerException(LedgerFailure.refundWithoutOriginal);
    }
    final originalPostings = await _dao.getPostings(original.id);
    final originalKinds = await _dao.accountKinds(originalPostings.keys);
    // The refund must reduce the original's own category.
    final category = originalKinds.entries.firstWhere((entry) => entry.value == AccountKind.category).key;
    if ((entry.postings[category] ?? 0) >= 0) throw const LedgerException(LedgerFailure.wrongShape);
    var total = refundAmount(entry.postings, kinds);
    for (final other in await _dao.activeRefunds(original.id, excluding: id)) {
      final postings = await _dao.getPostings(other.id);
      total += refundAmount(postings, await _dao.accountKinds(postings.keys));
    }
    if (total > expenseAmount(originalPostings, originalKinds)) {
      throw const LedgerException(LedgerFailure.refundExceedsOriginal);
    }
  }

  Future<void> _setDeleted(
    LedgerTransaction row, {
    required bool deleted,
    String action = 'delete',
    String? operation,
  }) async {
    final revision = row.revision + 1;
    await (_db.update(_db.ledgerTransactions)..where((t) => t.id.equals(row.id))).write(
      LedgerTransactionsCompanion(
        deletedAt: Value(deleted ? _now : null),
        revision: Value(revision),
        updatedAt: Value(_now),
      ),
    );
    final postings = await _dao.getPostings(row.id);
    await _checkLoans(postings.keys);
    await _revision(
      row.id,
      revision,
      action,
      _Snapshot(_entryOf(row, postings), deleted: deleted),
      operation: operation,
    );
    await _dao.markChecksStale(postings.keys, row.occurredAt);
  }

  Future<void> _revision(String id, int revision, String action, _Snapshot snapshot, {String? operation}) => _db
      .into(_db.transactionRevisions)
      .insert(
        TransactionRevisionsCompanion.insert(
          transactionId: id,
          revision: revision,
          action: action,
          snapshotJson: snapshot.toJson(),
          operationId: Value(operation),
          changedAt: _now,
        ),
      );

  LedgerEntry _entryOf(LedgerTransaction row, Map<String, int> postings) => LedgerEntry(
    kind: TransactionKind.fromDb(row.kind),
    method: row.paymentMethod == null ? null : PaymentMethod.fromDb(row.paymentMethod!),
    channel: row.channel,
    occurredAt: DateTime.fromMillisecondsSinceEpoch(row.occurredAt, isUtc: true),
    merchant: row.merchant,
    note: row.note,
    refundOf: row.refundOf,
    splitOf: row.splitOf,
    notMine: row.notMine,
    postings: postings,
  );

  static String _localDate(DateTime at) {
    final local = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }
}

/// A full snapshot of a transaction, kept with every revision.
class _Snapshot {
  _Snapshot(this.entry, {required this.deleted});

  factory _Snapshot.fromJson(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return _Snapshot(
      LedgerEntry(
        kind: TransactionKind.fromDb(json['kind'] as String),
        method: json['method'] == null ? null : PaymentMethod.fromDb(json['method'] as String),
        channel: json['channel'] as String?,
        occurredAt: DateTime.fromMillisecondsSinceEpoch(json['occurredAt'] as int, isUtc: true),
        merchant: json['merchant'] as String?,
        note: json['note'] as String?,
        refundOf: json['refundOf'] as String?,
        splitOf: json['splitOf'] as String?,
        notMine: json['notMine'] as bool? ?? false,
        postings: (json['postings'] as Map<String, dynamic>).map((key, value) => MapEntry(key, value as int)),
      ),
      deleted: json['deleted'] as bool,
    );
  }

  final LedgerEntry entry;
  final bool deleted;

  String toJson() => jsonEncode({
    'kind': entry.kind.db,
    'method': entry.method?.db,
    'channel': entry.channel,
    'occurredAt': entry.occurredAt.toUtc().millisecondsSinceEpoch,
    'merchant': entry.merchant,
    'note': entry.note,
    'refundOf': entry.refundOf,
    if (entry.splitOf != null) 'splitOf': entry.splitOf,
    if (entry.notMine) 'notMine': true,
    'postings': entry.postings,
    'deleted': deleted,
  });
}

/// The ledger engine, shared by every feature that moves money.
@Riverpod(keepAlive: true)
LedgerEngine ledgerEngine(Ref ref) => LedgerEngine(ref.watch(appDatabaseProvider));
