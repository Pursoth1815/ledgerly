/// The banks offered in the Add account sheet (mockup `AddAccount.dc.html`).
///
/// [Bank.code] is the six-letter SMS sender code an account is linked to,
/// whatever the two-letter prefix (review decision, 15 Nov 2026). These codes
/// are the mockup's examples; Phase 3 checks them against real messages and
/// completes the list. A bank that is missing can be typed by name; it then
/// has no code.
library;

class Bank {
  const Bank(this.name, this.code, this.colour);

  final String name;
  final String code;

  /// The card colour, as 0xAARRGGBB. Fixed in both themes, like a real card.
  final int colour;
}

const banks = <Bank>[
  Bank('HDFC Bank', 'HDFCBK', 0xFF1E3A8A),
  Bank('ICICI Bank', 'ICICIT', 0xFF9A3412),
  Bank('State Bank of India (SBI)', 'SBIINB', 0xFF155E75),
  Bank('Federal Bank', 'FEDBNK', 0xFFA16207),
  Bank('Indian Bank', 'INDBNK', 0xFF0F766E),
  Bank('YES BANK', 'YESBNK', 0xFF1D4ED8),
  Bank('RBL Bank', 'RBLBNK', 0xFF7C2D12),
  Bank('Axis Bank', 'AXISBK', 0xFF831843),
  Bank('Kotak Mahindra Bank', 'KOTAKB', 0xFFB91C1C),
  Bank('IDFC FIRST Bank', 'IDFCFB', 0xFF7F1D1D),
  Bank('IndusInd Bank', 'INDUSB', 0xFF78350F),
  Bank('Bank of Baroda', 'BOBTXN', 0xFFC2410C),
  Bank('Canara Bank', 'CANBNK', 0xFF1E40AF),
  Bank('Punjab National Bank', 'PNBSMS', 0xFF9F1239),
];

/// A name that used to be listed, and the bank it is. It had the same sender
/// code, so it did nothing of its own (owner, 1 Dec 2026). A card saved with
/// it keeps its name and its colour.
const _oldNames = {'hdfc bank credit cards': 'hdfc bank'};

/// The listed bank called [name], ignoring case; null for a bank typed by
/// hand.
Bank? bankNamed(String? name) {
  if (name == null) return null;
  final typed = name.trim().toLowerCase();
  final wanted = _oldNames[typed] ?? typed;
  for (final bank in banks) {
    if (bank.name.toLowerCase() == wanted) return bank;
  }
  return null;
}

/// The listed bank a message calls [name], such as "YES Bank", "HDFC" or
/// "SBI": with or without "Bank", or by the short name in brackets.
Bank? bankCalled(String name) {
  String plain(String text) => text.trim().toLowerCase().replaceFirst(RegExp(r'\s+bank$'), '');
  final wanted = plain(name);
  for (final bank in banks) {
    final short = RegExp(r'\((.+)\)$').firstMatch(bank.name)?.group(1);
    if (plain(bank.name) == wanted || short?.toLowerCase() == wanted) return bank;
  }
  return null;
}

/// The one listed bank that [text] names in full, such as "HDFC Bank", or by
/// the short name in brackets, such as "SBI". Null when it names none, or
/// more than one. A UPI id, such as asha@sbi, names no bank.
Bank? bankNamedIn(String text) {
  final found = <String, Bank>{};
  for (final bank in banks) {
    final short = RegExp(r'^(.+) \((.+)\)$').firstMatch(bank.name);
    for (final name in short == null ? [bank.name] : [short[1]!, short[2]!]) {
      // South Indian Bank is another bank.
      final named = RegExp('(?<![@.\\w])(?<!south )${RegExp.escape(name)}(?!\\w)', caseSensitive: false);
      if (named.hasMatch(text.replaceAll(RegExp(r'\s+'), ' '))) found[bank.code] = bank;
    }
  }
  return found.length == 1 ? found.values.single : null;
}

/// Every code a listed bank is known to send from.
Set<String> get knownSenderCodes => {for (final bank in banks) bank.code, ..._senderAliases.keys};

/// Other six-letter codes a listed bank sends SMS from, such as a card
/// division, mapped to the code its accounts are saved with. RBLCRD is from
/// the owner's phone (29 Dec 2026); the others are Not Yet Verified.
const _senderAliases = {'SBICRD': 'SBIINB', 'ICICIB': 'ICICIT', 'RBLCRD': 'RBLBNK'};

/// The code accounts are saved with for messages from [senderCode].
String bankCodeOfSender(String senderCode) => _senderAliases[senderCode] ?? senderCode;

/// The listed bank that sends from [code]; null for a code that is not
/// listed.
Bank? bankOfCode(String code) {
  final wanted = bankCodeOfSender(code);
  return banks.where((bank) => bank.code == wanted).firstOrNull;
}
