/// The Document Vault (proposal section 8, mockups 10b, 10e and V1 to V8).
/// Public file of the feature.
///
/// `app/` puts the Vault, a category and a document under More, tells the
/// Vault when Loopd goes in and out of it (to lock it and to hide the
/// screen), shows the summary on More's Vault tile, keeps the Vault's files
/// when the file store is tidied, and opens Add a document for a file shared
/// into Loopd (V9).
library;

export 'presentation/document_screen.dart' show DocumentScreen;
export 'presentation/document_sheet.dart' show showAddDocumentSheet;
export 'presentation/providers/vault_providers.dart'
    show
        VaultSummary,
        vaultCategoriesProvider,
        vaultClockProvider,
        vaultDate,
        vaultDocumentProvider,
        vaultDocumentsProvider,
        vaultOpenProvider,
        vaultSummaryProvider,
        vaultUnlockProvider;
export 'presentation/share_sheet.dart' show shareVaultDocument;
export 'presentation/vault_category_screen.dart' show VaultCategoryScreen;
export 'presentation/vault_lock_sheet.dart' show openVault, withVaultOpen;
export 'presentation/vault_screen.dart' show VaultScreen;
