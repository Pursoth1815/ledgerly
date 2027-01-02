/// The Document Vault's records (proposal section 8, mockups 10b and V1 to
/// V7). The files are in the encrypted file store (ADR 0010); these hold
/// only their ids.
library;

/// A stored file is a PDF or a photo.
enum VaultFileKind {
  pdf('pdf'),
  image('image');

  const VaultFileKind(this.db);

  final String db;

  static VaultFileKind fromDb(String value) => value == 'pdf' ? pdf : image;
}

/// A file already encrypted into the store, not yet saved as a document:
/// what the file picker or the camera gives the Add sheet (V5).
class VaultFile {
  const VaultFile({required this.id, required this.kind, required this.pages, required this.bytes});

  /// The encrypted file's id.
  final String id;
  final VaultFileKind kind;

  /// A PDF's pages; 1 for a photo.
  final int pages;

  /// The original file's size.
  final int bytes;
}

/// A Vault category, with how many documents it holds.
class VaultCategory {
  const VaultCategory({
    required this.id,
    required this.name,
    required this.colour,
    required this.icon,
    required this.builtIn,
    this.documents = 0,
  });

  final String id;
  final String name;

  /// An index into the Vault's eight colours.
  final int colour;

  /// A glyph key.
  final String icon;

  /// One of the seven defaults: its name is fixed and it can't be deleted
  /// (owner, 11 Dec 2026).
  final bool builtIn;

  final int documents;
}

/// One document in the Vault.
class VaultDocument {
  const VaultDocument({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.file,
    required this.createdAt,
    required this.updatedAt,
    this.expiresOn,
  });

  final String id;
  final String name;
  final String categoryId;
  final VaultFile file;

  /// The day it expires, as a local date at midnight; null when it doesn't.
  final DateTime? expiresOn;

  /// Local time.
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Days from [today] to the expiry date: 0 on the day, negative once it
  /// has passed; null without an expiry date.
  int? daysLeft(DateTime today) {
    final expires = expiresOn;
    if (expires == null) return null;
    final day = DateTime(today.year, today.month, today.day);
    return DateTime.utc(
      expires.year,
      expires.month,
      expires.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  }

  /// Shown under Expiring soon (10b) and with a chip (V3): it expires within
  /// [VaultRules.soonDays] days, or has expired.
  bool expiringSoon(DateTime today) {
    final days = daysLeft(today);
    return days != null && days <= VaultRules.soonDays;
  }
}

/// What the Add and details sheets save (V5, V6).
class DocumentInput {
  const DocumentInput({required this.name, required this.categoryId, this.expiresOn});

  final String name;
  final String categoryId;

  /// A local date; the time of day is ignored.
  final DateTime? expiresOn;
}

abstract final class VaultRules {
  /// A document name's longest length.
  static const nameMax = 60;

  /// A category name's longest length, as for expense categories.
  static const categoryNameMax = 20;

  /// How many colours a Vault category can have (the mockup's eight deep
  /// colours).
  static const colours = 8;

  /// Documents expiring within this many days are "Expiring soon" (10b).
  static const soonDays = 30;

  /// The day the expiry reminder comes, at 9:00 am: a month before [expires]
  /// (owner, 1 Jan 2027), or that month's last day when it is shorter.
  static DateTime remindDay(DateTime expires) {
    final day = DateTime(expires.year, expires.month - 1, expires.day);
    return day.day == expires.day ? day : DateTime(expires.year, expires.month, 0);
  }
}

/// The seven default categories (proposal section 8, mockup 10b): id, name,
/// colour and icon. Their ids never change. Other replaced Travel (owner, 11
/// Dec 2026): tickets live in the Tickets tab, and a passport in Identity.
const defaultVaultCategories = <(String, String, int, String)>[
  ('vault-identity', 'Identity', 0, 'id'),
  ('vault-finance', 'Finance', 1, 'rupee'),
  ('vault-insurance', 'Insurance', 2, 'shield'),
  ('vault-vehicle', 'Vehicle', 4, 'car'),
  ('vault-medical', 'Medical', 5, 'health'),
  ('vault-education', 'Education', 6, 'cap'),
  ('vault-other', 'Other', 3, 'dots'),
];

/// The default Travel category, before Other replaced it (owner, 11 Dec
/// 2026). Still found in data from before, and in older backups.
const oldVaultTravelId = 'vault-travel';
