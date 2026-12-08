import 'dart:convert';

import '../database/app_database.dart';
import 'settings_dao.dart';

/// Why the last check of a mailbox didn't work (screens E9 and E10).
enum MailboxTrouble {
  /// Gmail refused the app password, or none is kept on this phone (after a
  /// restore): it needs a new one.
  password,

  /// No internet, or Gmail didn't answer.
  offline,

  /// Anything else.
  failed,
}

/// One connected Gmail mailbox (Phase 6, ADR 0019): where its next check
/// starts and how the last one went. Its app password is never here: Kotlin
/// keeps it, encrypted, outside the database and its backups.
class BankMailbox {
  const BankMailbox({
    required this.address,
    required this.uidValidity,
    required this.lastUid,
    required this.connectedAt,
    this.checkedAt,
    this.trouble,
    this.lastFound = 0,
  });

  /// The alert email, in lower case.
  final String address;

  /// All Mail's UIDVALIDITY, and the last UID read: only emails after it are
  /// read (owner, 8 Dec 2026).
  final int uidValidity;
  final int lastUid;
  final DateTime connectedAt;

  /// When a check last worked; null before the first.
  final DateTime? checkedAt;

  /// Why the last check didn't work; null when it did.
  final MailboxTrouble? trouble;

  /// How many cards the last check that worked added.
  final int lastFound;

  BankMailbox copyWith({
    int? uidValidity,
    int? lastUid,
    DateTime? checkedAt,
    MailboxTrouble? trouble,
    int? lastFound,
  }) => BankMailbox(
    address: address,
    uidValidity: uidValidity ?? this.uidValidity,
    lastUid: lastUid ?? this.lastUid,
    connectedAt: connectedAt,
    checkedAt: checkedAt ?? this.checkedAt,
    trouble: trouble,
    lastFound: lastFound ?? this.lastFound,
  );

  Map<String, Object?> toJson() => {
    'v': uidValidity,
    'uid': lastUid,
    'connected': connectedAt.millisecondsSinceEpoch,
    'checked': checkedAt?.millisecondsSinceEpoch,
    'trouble': trouble?.name,
    'found': lastFound,
  };

  static BankMailbox? fromJson(String address, Object? json) {
    if (json is! Map<String, Object?>) return null;
    final validity = json['v'];
    final uid = json['uid'];
    final connected = json['connected'];
    if (validity is! int || uid is! int || connected is! int) return null;
    final checked = json['checked'];
    final trouble = json['trouble'];
    final found = json['found'];
    return BankMailbox(
      address: address,
      uidValidity: validity,
      lastUid: uid,
      connectedAt: DateTime.fromMillisecondsSinceEpoch(connected),
      checkedAt: checked is int ? DateTime.fromMillisecondsSinceEpoch(checked) : null,
      trouble: MailboxTrouble.values.where((value) => value.name == trouble).firstOrNull,
      lastFound: found is int ? found : 0,
    );
  }
}

/// The connected mailboxes, one setting each.
class BankMailboxStore {
  BankMailboxStore(AppDatabase database) : _dao = SettingsDao(database);

  static const prefix = 'mail.box.';

  final SettingsDao _dao;

  Future<List<BankMailbox>> all() async {
    final saved = await _dao.readAll(prefix);
    return [
      for (final MapEntry(:key, :value) in saved.entries)
        ?BankMailbox.fromJson(key.substring(prefix.length), _decode(value)),
    ]..sort((a, b) => a.connectedAt.compareTo(b.connectedAt));
  }

  Future<BankMailbox?> find(String address) async {
    final value = await _dao.read('$prefix$address');
    return value == null ? null : BankMailbox.fromJson(address, _decode(value));
  }

  Future<void> save(BankMailbox mailbox) => _dao.write('$prefix${mailbox.address}', jsonEncode(mailbox.toJson()));

  Future<void> remove(String address) => _dao.remove('$prefix$address');

  static Object? _decode(String value) {
    try {
      return jsonDecode(value);
    } on FormatException {
      return null;
    }
  }
}
