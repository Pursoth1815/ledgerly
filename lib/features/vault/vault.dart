/// The Document Vault (proposal section 8, mockups 10b, 10e and V1 to V7).
/// Public file of the feature.
///
/// `app/` puts the Vault, a category and a document under More, tells the
/// Vault when Loopd goes in and out of it (to lock it and to hide the
/// screen), shows the summary on More's Vault tile, and keeps the Vault's
/// files when the file store is tidied.
library;

export 'presentation/document_screen.dart' show DocumentScreen;
export 'presentation/providers/vault_providers.dart' show VaultSummary, vaultSummaryProvider, vaultUnlockProvider;
export 'presentation/vault_category_screen.dart' show VaultCategoryScreen;
export 'presentation/vault_screen.dart' show VaultScreen;
