/// The Review Inbox and SMS capture (proposal section 5, mockups
/// `SmsSetup.dc.html`, `ReviewImport.dc.html` and Today's review stack in
/// `Main.dc.html`). Public file of the feature.
///
/// The Transaction details form belongs to Expenses, the lending sheet to
/// Lending and the trip sheet to Tickets, so `app/` passes them in as an
/// [OpenReviewItem], an [OpenLending] and an [OpenTicketReview]
/// (architecture rule 3).
library;

export 'presentation/bank_email_sheet.dart' show BankEmailResult, BankEmailSheet, showBankEmailSheet;
export 'presentation/clear_waiting.dart' show clearWaiting;
export 'presentation/found_in_text.dart' show foundInText;
export 'presentation/lending_card.dart' show LendingCard, OpenLending;
export 'presentation/lent_or_expense_sheet.dart' show PersonPayment, showLentOrExpenseSheet;
export 'presentation/lock_screen_sheet.dart' show LockScreenSheet, showLockScreenSheet;
export 'presentation/open_inbox_item.dart' show openInboxItem;
export 'presentation/paste_sheet.dart' show PasteResult, PasteSheet, showPasteSheet;
export 'presentation/providers/review_providers.dart' show smsCaptureOnProvider;
export 'presentation/review_deck.dart' show SpokenReview;
export 'presentation/review_inbox_screen.dart' show ReviewInboxScreen;
export 'presentation/review_parts.dart' show OpenReviewItem;
export 'presentation/review_stack.dart' show ReviewStack;
export 'presentation/sms_setup_sheet.dart' show SmsSetupResult, SmsSetupSheet, showSmsSetupSheet;
export 'presentation/spoken_cards.dart' show SpokenCard, findSpokenCards;
export 'presentation/ticket_cards.dart' show OpenTicketReview, TicketCard;
