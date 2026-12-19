# 0010 Encrypted file store and temporary files

Status: Accepted; built in Phase 5 (16 Nov 2026)

## Context

Vault documents and ticket files can be large and are sensitive.

## Decision

- Files are encrypted with Tink streaming (ADR 0009), one segment at a time, written to `.part` and then renamed.
- Images are decrypted in memory. PDFs are decrypted to `cache/vault_tmp/<random>`, because Android's PDF renderer needs a file. That file is deleted on close, on lock and at every start.
- Each file row records `crypto_format`. Fixture files from every format version must still decrypt.
- Files referenced by an unfinished backup are not removed until the backup ends.

## Alternatives considered

- Storing files inside the database: bloats backups and memory.

## Consequences

- Sharing a document out hands over a readable copy; the app warns once.

## Note (Phase 8, part 1, 11 Dec 2026)

- Tickets and the Vault share one store (`FileStore` in Kotlin). At every start Loopd keeps only the files that a trip or a Vault document names, so the tidy-up gets both lists; if either cannot be read, nothing is deleted. A deleted document's file stays until the next start, so Undo can put it back.
- Take a photo uses the phone's camera app through a private `FileProvider` link to `cache/camera/`; Loopd needs no camera permission. The photo is encrypted into the store at once and the plain copy deleted, and the folder is cleared at every start.

## Note (Phase 11, part 1, 19 Dec 2026)

- **A ticket PDF's text** is read on the phone to fill in the ticket (`FileApi.readPdfText`). The file is decrypted to the same temporary folder, read with Android's own `PdfRenderer.Page.getTextContents()` (Android 15, S extension 13; no library and no network) and deleted at once. Only the text goes back to Dart, which reads it with `parseTicketPdf()` in `packages/sms_parser` and keeps nothing but the ticket's fields. A scan has no text and is typed in.

## Note (Phase 8, part 3, 11 Dec 2026)

- **Sharing a file into Loopd** asks Ticket or Document (mockup V9). The file is encrypted into the store as soon as it arrives, as before; its own name is kept in memory only, to show it and fill in a document's name. A file shared and then not saved is deleted at the next start.
- **Share** (owner, 11 Dec 2026, in place of Export a copy, V8) is the one way a readable copy leaves the store. It asks once (kept in the settings as `vault.share_asked`), then decrypts the file to `cache/shared/<random>/<name>` and opens Android's share sheet with a private `FileProvider` link that only the app picked may read. Loopd sends it nowhere itself. The file's type is read from its first bytes, so a photo keeps its own format. That one copy is deleted at the next share and at every start, so the picked app has time to read it.
