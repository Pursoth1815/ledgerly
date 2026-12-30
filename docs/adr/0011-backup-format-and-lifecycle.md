# 0011 Backup format, lifecycle and retention

Status: Accepted; built in Phases 2 and 8 (16 Nov 2026)

## Context

Backups go to a folder chosen in the system picker, possibly a cloud provider. Android may stop long background work. A failed backup must never harm the last good one.

## Decision

- **Format version 1:**
  - an index file `loopd-<run>.lpdb`: a header ("LPDB", version, Argon2id settings, salt, backup key id, backup key wrapped by the passphrase), then a Tink stream with the header as associated data, holding the manifest (versions, parts and their SHA-256, entries)
  - part files `loopd-<run>-pNNNN.lpdp`: Tink streams with associated data of run id and part number, each holding a tar of whole entries; large files are split across numbered members
- The database entry is a `sqlcipher_export` copy under a fresh random key. Vault files are decrypted and sealed straight into the stream, so no unencrypted copy is ever written.
- **Ticket files (8 Dec 2026):** each saved ticket's PDF or photo is an entry `file-<id>`, read through the file store and sealed straight into the part, as Vault files will be. A file missing or unreadable on the phone is left out, and the backup still counts. On restore, after the database passes its checks and before the swap, each one is encrypted again under the new phone's key (ADR 0010). Backups made before this have none: those tickets say their file is not on this phone.
- **Vault files (11 Dec 2026, Phase 8 part 2):** each Vault document's file goes in the same way, as `file-<id>`. Ticket and Vault files are now one entry kind, `stored_file`, with `id` in the entry's meta; a file both use goes in once. Restore also accepts the older kind `ticket_file`, so earlier backups still put their ticket files back. Backups made before this have no Vault files: those documents say their file is not on this phone.
- **The profile picture (30 Dec 2026):** goes in the same way. It was left out until the restore drill (Phase 14, part 2) showed it missing. A backup made before this restores without it.
- **Lifecycle:**
  1. Setup creates a random backup key, wrapped by the Keystore and by the passphrase (Argon2id).
  2. Weekly runs use normal WorkManager jobs, with no foreground service and so no Android 15 foreground-service limit.
  3. The snapshot and the part plan are taken once per run. Each execution writes whole parts and records them.
  4. When Android stops a job, the part being written is discarded and the next execution resumes after the last finished part. If a foreground service is ever used, `onTimeout` saves progress and stops within seconds.
  5. A run that has not finished in 7 days is abandoned and its files removed.
  6. Verification: the index is written last, then everything is read back (hashes and authentication).
  7. Retention: nothing is overwritten. Old backups are removed only after a new one is verified, and only files the app created. The last three successful backups are kept, and no older ones (owner's decision, 17 Nov 2026).
  8. Restore: staging folder, integrity and ledger health checks, migrations, new device keys, then a swap.
- **Failures:**
  - folder access lost: stop and ask
  - out of space: stop and notify
  - provider errors: three retries in a day
  - read-back failure: retry once, then notify
- **Passphrase (owner's decisions, 17 Nov 2026):** at least 12 characters. Every restore asks for it, on the same phone too. A forgotten passphrase can be replaced on the same phone after a fingerprint, face or PIN check: the backup key is re-wrapped with the new passphrase, so new backups use it, while older backup files still need the old one.
- Android's own backup and phone-to-phone transfer are off (`allowBackup=false`, data-extraction rules exclude everything; done in Phase 0A).

## The weekly backup, as built (Phase 8, part 4, 12 Dec 2026)

- **Schedule:** the switch on Backup & restore (off until turned on) schedules a WorkManager periodic job, `backup.weekly`, about once a day, only while the phone is charging (`BackgroundJobWorker.enqueueDaily`). Loopd schedules it again each time it opens, so a restore brings it back. It runs in the headless engine when Loopd is closed (ADR 0013).
- **Due:** once the newest good backup is 7 calendar days old, so it comes on the same weekday. A Back up now counts.
- **A run:** Dart takes the `sqlcipher_export` copy under a fresh key, in `files/backup-work/`, and records the run in the encrypted database (setting `backup.weekly_run`, with the copy's key). Kotlin's `ResumableBackup` plans the parts once (`BackupPlan`, the same split as Back up now) and records each finished part in `noBackupFilesDir/backup/weekly-run.json`: names, sizes, hashes and file ids, never keys. Each execution writes the next part, discarding any half-written one first, and Dart checks between parts whether to stop. The index goes last, with the copy's key inside it. The run is then recorded with its files before the read-back, so a stop during the read-back only reads it back again.
- **Given up** (its parts and index removed, its copy deleted): after 7 days, when the folder changed, when a newer Back up now exists, or when the switch is turned off. When it can't carry on (its copy or record is gone, or a new passphrase made a new backup key, `run_lost`), it starts again at once.
- **Failures:** a failure ends that day's try, and the next carries on from the last part. The reason is shown on Backup & restore until a backup succeeds. Not built: a notification for a full folder or a failed read-back (no design yet).

## Alternatives considered

- One archive file: cannot resume after interruption.
- Appending to one file: many providers do not support it.
- A foreground service per backup: a visible notification and Android 15's 6-hour daily limit.

## Consequences

- Restore round trips are tested before every release. Committed fixture backups must always open.
- Cloud providers only accept the files; Phase 0B tests the providers on the phone.

## Phase 0B results (17 Nov 2026, owner's phone)

Each test wrote 20 MB through the file picker, read it back, compared SHA-256 and deleted the file.

- **Phone folder** (`com.android.externalstorage.documents`): permanent access kept; written in about 155 ms, read in about 40 ms; matches. PASS. Android does not let the top of Download be picked, so the owner created a `Loopd` folder inside it.
- **Google Drive folder** (`com.google.android.apps.docs.storage`, through the folder picker): permanent access kept; written in about 200 ms, read in about 360 ms; matches. PASS.
- **Google Drive single file** (save dialog): written in 330 ms, read in 297 ms; matches. PASS.
- Loopd needs no internet for any of these: the Drive app does the upload.
- Pending: a fourth, older backup kept or not; the weekly conditions; restore without the passphrase; resetting a forgotten passphrase; minimum length; an in-app test restore (new scope).
- Decided since (owner): the last three backups are kept, every restore asks for the passphrase, a forgotten one can be reset on this phone, and it has at least 12 characters (17 Nov 2026); the weekly backup runs only while the phone is charging, and there is no in-app test restore (11 Dec 2026).
