# Architecture

How the Loopd code is organised and the rules every change follows. The reasons are in [docs/adr](adr/), and the product side is in section 13 of the proposal.

Android is the only implementation target for now. iOS has to keep compiling, and nothing on it is claimed as verified.

## Layers

```text
app/                 start-up, flavour config, router, four-tab shell, More page,
 │                   background entry point (from Phase 0B)
 ▼
features/            one folder per business module; each exposes one public file
 │         ╲
 ▼          ▼
core engines         design_system/   (generic UI only, from Phase 1)
(ledger, capture_inbox, reminders, backup)
 │
 ▼
core infrastructure  (database, security, platform, logging, errors, routing, …)
 │                         │
 ▼                         ▼
packages/ (pure Dart)  Kotlin in android/app (reached only through core/platform)
```

Code depends downward only, and there are no cycles. `app/` is the only place that knows every feature; it wires routes, providers and capture handlers together.

## Folders

`[0A]` exists now. The others are created in the phase that first needs them; empty folders are never created.

| Folder | Holds | Must not hold | Phase |
| --- | --- | --- | --- |
| `lib/main.dart` | The entry point; calls `bootstrap()` | Anything else | [0A] |
| `lib/app/` | Start-up (`bootstrap.dart`, which also holds Loopd in portrait), flavour config, router, shell, the start-up failure screen. `shell/tab_reset.dart` puts a tab you leave back to its start while it is hidden (owner, 12 Dec 2026): the tab's root page is rebuilt under a new key, and a page opened inside a tab (`TabPage`) is closed without its animation. Screen time and the Vault's pages go on the root navigator, over the tab bar | Business rules, queries | [0A] |
| `lib/app/opening/` | A festival's opening screen: the scene player and the screen that fades to the app (ADR 0027). Its scenes, `assets/openings/`, are made from the mockup by `tool/opening_scenes.py` | The drawings themselves | [14] |
| `lib/app/background/` | The headless engine's start-up (`backgroundMain()` in `main.dart` calls it) and the list of every background job | Job logic | [0B] |
| `lib/core/database/` | `AppDatabase`, encrypted opening, migrations; later `tables/<owner>.dart` | Queries for one feature (those go in that owner's DAO) | [0A] |
| `lib/core/security/` | Access to Keystore-protected keys; later the crypto calls | Key material stored in Dart | [0A] |
| `lib/core/platform/` | The Pigeon-generated interface; small services, such as `ContactPicker` (one contact's name, with no contacts permission), `TicketFiles`, `VaultFiles` (the same encrypted file store, with the camera; ADR 0010) and `JourneyPlatform` (the journey notifications' Kotlin half) and `UsagePlatform` (Screen time from Android's usage events, ADR 0020) and `PlaceFinder` (this place, read once on Parked here, and the maps app, ADR 0025) | Business rules | [0A] |
| `lib/core/logging/` | Logger set-up and redaction | Message text, amounts, digits, names | [0A] |
| `lib/core/errors/` | The sealed `AppException` family | Feature-specific error text | [0A] |
| `lib/core/routing/` | Route path constants | Screens | [0A] |
| `lib/core/background/` | The job runner, the `BackgroundJob` interface and job checkpoints (ADR 0013) | Feature rules | [0B] |
| `lib/core/settings/` | App settings in the `app_settings` table, starting with the theme; later lock timeout and switches; each Gmail mailbox's position (`mail.box.<address>`, never its app password); Task reminders (`task_reminders.*`); Vault lock (`privacy.vault_lock`); the profile picture (`profile.photo`, a pointer to an encrypted file kept with the Vault's files, not in the backup yet); Profile's links, job answers and the resume's Vault id (`profile.answers`, ADR 0022); where the owner parked (`parking.spot`, with a pointer to its photo, ADR 0025) | | [1] |
| `lib/core/ledger/` | Accounts, cards, Cash, categories, transactions, postings, money rules: `LedgerEngine` (the only writer of money), `ledger_lending.dart` (its Dues part: money lent and borrowed, set against each other per person only when read; borrowing is a `debt` account with `borrow` and `pay_back` entries, database version 29), `ledger_split.dart` (Phase 11: a split bill, the owner's share as the expense and each friend's share a loan linked to it by `split_of`, database version 30; spending rows count only the owner's share, a card's bill the whole bill), `upi_ids.dart` (`UpiIdBook`: each bank account's own UPI IDs, and what their QR says; database version 38), `ledger_rules.dart` (posting shapes), `ledger_types.dart` also adds up Money's rows by shop, a shop being its Paid to name with capitals and spaces ignored (Phase 11, never saved), `spending_trends.dart` (Phase 11: the last six months, each category against the same days of last month, an average weekday and this month's top three shops, worked out from Money's rows and never saved), `LedgerDao` (used only here) | Screens | [2] |
| `lib/core/backup/` | `BackupEngine`: setup, Back up now (an encrypted `sqlcipher_export` copy of the database), the read-back check, keeping the last three; restore from Phase 2, part 6b. The weekly automatic backup (Phase 8, part 4): `backUpWeekly`, one part at a time and resumable, run by `WeeklyBackupJob` (`backup.weekly`, ADR 0013), its switch and run kept by `WeeklyBackupSettingStore` in `core/settings`. `BackupPlatform` is the bridge to the Kotlin half (`android/.../backup/`: the backup key, Argon2id, the format and the folder); `BackupDao` (used only here) | Crypto internals | Phase 2, completed in 7 |
| `lib/core/capture_inbox/` | `CaptureInboxEngine`: detected items (drafts), the SMS identity, transaction sources, merchant memory and ignored message patterns; `PaymentNotifier` announces what was found, keeps notifications the same as the inbox, and acts on their buttons; `pairUp()` shows the two messages of a card bill or self transfer as one, and `matchOwnName()` spots a payment to the owner's own name; a self transfer that is sure is closed without asking and shown as a line (`InboxView.ownTransfers`, `undoOwnTransfer`, ADR 0007); a message that may tell of a payment saved already is asked about (`InboxView.same`, `linkSame`, `keepSeparate`; it reads the Agenda's links through `TasksEngine`, and notes there a debit still to come); confirming writes the expense through the ledger engine in the same transaction. `readPasted()` and `addPasted()` do the same for a pasted or shared message. `TicketInbox` keeps ticket SMS (Phase 5) in the `ticket_drafts` table until they are saved through the travel engine or deleted; a bus's journey-day SMS whose PNR matches a saved ticket is added to it at once (owner, 3 Dec 2026), or to the booking with that PNR still waiting in the Review Inbox; its `readPasted()` and `addPasted()` take a pasted ticket message, which the paste sheet asks for when the text holds no payment (owner, 9 Dec 2026). `bankEmailsAvailable` says whether this build can read bank emails (Android's personal build only; Phase 6). `ingestEmails()` adds bank alert emails like a pasted message, as source `email`, only when sent to a saved alert email; they are never announced as payment notifications. `BankMailboxes` fetches them from the owner's Gmail over IMAP (ADR 0019): each alert email is a mailbox connected once with an app password, checked when Loopd opens or comes back (not within 30 s of the last check) and on Check now, from the last UID read; Kotlin does the network work, and Dart only gets the email text. (Reading Gmail's notifications was removed on 8 Dec 2026.) `SmsScanner` reads the SMS inbox from its checkpoint, page by page (its `findExample()` only looks for an example SMS for a new account and saves nothing), and `SmsScanJob` runs it in the background. `CaptureDao` (used only here) | Saving anything without the owner's confirmation | [3] |
| `lib/core/travel/` | `TravelEngine`: train and bus trips, a ticket or a planned trip with a book-by day; the booking-open times; `TravelDao` (used only here). Ticket SMS are saved through it (`ticketWithReference()`, `addExtras()`) | Screens, reminders | Phase 5 |
| `lib/core/shows/` | `ShowsEngine`: show tickets from BookMyShow's and District's emails (Phase 12, part 3, ADR 0023): one for each booking ID, waiting in the Review Inbox until saved or deleted, never money; the pictures still to download, and `fileIds()` for the start-up tidy. `ShowsDao` (used only here) | Screens, reading the email (`packages/sms_parser`) | Phase 12 |
| `lib/core/reminders/` | The schedule worked out from records: `journey_reminders.dart` says what each ticket's two journey notifications show and when they come, and `JourneyReminders` sends every saved ticket to Kotlin whenever the trips change (ADR 0008). `task_reminders.dart` does the same for tasks: what each task reminder and daily summary says and when it comes, `TaskReminders` sends them whenever the tasks or Task reminders change, and `TaskActionJob` ticks a task from its notification's Done; a payment's reminder has Paid instead, which opens Loopd at the expense form (Phase 12). `document_reminders.dart` sends each Vault document's expiry reminder (Phase 8, part 3) | Drawing notifications, alarms | Phase 5, Phase 7, Phase 8 |
| `lib/core/card_bills/` | `CardBills`: each credit card's bill, worked out when needed and never saved (Phase 6, part 5): its expenses from the last due date to the day before the next, refunds taken off (one that comes while the last bill is still owed comes off that bill), and what its "payment received" messages since the last due date paid. `BillReminders` sends each card's next due-day notification (A8) to Kotlin's `bills/BillKeeper` whenever the ledger, the Review Inbox or a bill marked as paid changes. `todayBills()` and `watchTodayBills()` say which bills Today shows and in what state (B1 to B4): due tomorrow, due today, overdue or part paid. A late payment pays the last bill first. `syncAdjustments()` keeps a card bill adjustment in the Review Inbox (source `bill`) for a bill paid more than its expenses (B5); it runs when the bills are refreshed and after the SMS job's scan (`afterScan`), so B6 can be sent with Loopd closed | Saving a bill, or a payment as money | [6] |
| `lib/core/planner/` | `NotesEngine`: saves, changes and lists notes (Phase 7): a text note or a checklist, one of six colours, pinned or not; listed pinned first, then by last edit (pinning is not an edit); delete returns the note so Undo can put it back in its place. The note sheet saves through it as you type, and the capture sheet and shared text will in part 4. `TasksEngine`: saves, changes, ticks and lists tasks (Phase 7, part 2); ticking a repeating task keeps a done copy and moves the task to `nextTaskDate`, and `TaskLists` sorts them for the Agenda (overdue, today, later and completed, with payments not seen yet, to pay and ahead) and for Today's card. A task with an amount is a payment (Phase 12, part 1, database version 31, ADR 0021): `linkExpense`, `pay`, `skip`, `reopen` and `stopRepeating`; it is never ticked. `PaidExpenses` closes a payment once its linked expense is saved and opens it when that expense is deleted, reading the ledger only through `LedgerEngine`. It also matches saved expenses with open payments by the rules of `planMatches` (PR B, database version 32): it closes the sure ones and gives the one question to ask. `repeatQuestions` finds what is paid regularly, to ask "Repeat?", and `placeBankDebits` puts a debit the bank says is still to come on its payment or on a row of its own (PR C, database version 33); `PaidExpenses.agenda` is every task and payment with those rows, for the screens. `PlannerDao` (used only here) | Screens, reminders | Phase 7 |
| `lib/core/vault/` | `VaultEngine`: the Document Vault's categories (the seven defaults, set up at start, keep their names, and Other takes the place of the old Travel; your own can be renamed, and deleted while empty) and documents (a file in the shared encrypted store, a name, a category and an optional expiry date); delete returns the document so Undo can put it back; `fileIds()` for the start-up tidy. `VaultDao` (used only here) | Screens, the file store's crypto | Phase 8 |
| `lib/core/wellbeing/` | `ScreenTime`: Screen time's rules, worked out from what Android reads and the saved days (Phase 9, ADR 0020): today, the seven days and which have figures, the average, the heaviest day, the last seven days against the seven before cut at the same time of day, and the most-used apps today and this week (Monday to today). `WellbeingEngine` reads Android and saves each finished day once (part 2, the `usage_days` and `usage_app_days` tables, schema 26), when Loopd opens, when Screen time reads and from `WellbeingDailyJob` (`wellbeing.daily`). `UsageDaysDao` (used only here) | Screens | Phase 9 |
| `lib/core/file_store/` | Encrypted vault and ticket files | | Phase 5 |
| `lib/design_system/` | Tokens (`loopd_colors`, `loopd_typography`, `loopd_spacing`, `loopd_motion`), the theme, and generic components | Domain types, providers, data access | [1] |
| `assets/fonts/` | Bundled Plus Jakarta Sans 2.7.1 and JetBrains Mono 2.304, with their OFL licences | Fonts fetched at run time | [1] |
| `lib/features/<name>/` | One module: `<name>.dart` (public API) plus `domain/`, `data/`, `presentation/` only where needed. So far `today`, `capture` (the capture sheet, whose line is read by `packages/command_parser` with chips from `domain/capture_reading.dart`, and a question answered by `domain/capture_answer.dart` from the ledger, travel, tasks and card bill engines and Screen time's public file, Decide for me's cards in `presentation/decide_deck.dart`, and Save to Loopd for shared text or a shared file; `app/` passes in what each shortcut and draft opens, `app/shell/open_draft.dart`), `accounts` (accounts, cards and Cash), `expenses` (the Money tab's Expenses segment with its Show all sheet, the expense form, to add or edit, and the expense categories sheet; `app/` passes in what opens Accounts and cards) `backup` (the Backup & restore page and its sheets, over the `core/backup` engine), `app_lock` (the App lock sheet, the lock screen, and `AppLockGate`, which `app/` puts over the whole app) and `review` (the SMS setup sheet, the Review Inbox by bank, Today's review stack and the paste sheet; `app/` passes in the Transaction details form, which is the expense form in review mode), `lending` (the Money tab's Lending segment, a person's page, Today's card, and one sheet for loans and repayments; `app/` passes them to Money, Today, the + sheet and the Review Inbox) `travel` (the Travel tab, the trip sheet for a ticket or a planned trip, and a planned trip's page; `app/` puts the sheet behind the + sheet's Trip shortcut) `profile` (the owner's name: asked on the first open by `NameGate`, which `app/` puts inside App lock; the Profile sheet, from More and Today's picture, with links and job answers to copy and the resume from the Vault, through the Vault's public file and its lock; `app/shell/links_host.dart` asks for the links once and sets the icon's menu at each start, ADR 0022) `notes` (the Planner tab with its Notes and Agenda switch, the note cards and the note sheet; `app/` passes in the Tasks view and + Task, as it passes Lending to Money) `tasks` (the Agenda view with its payment rows, the task sheet and Today's Agenda card; `app/` passes them to the Planner and Today, and passes in what Paid opens, `app/shell/pay_task.dart`, the expense form filled in) and `vault` (the Document Vault, a category and a document, the add and details sheet, the Vault category sheet and the Vault lock; `app/` puts them under More, tells the Vault when Loopd goes in and out of it, keeps its files in the start-up tidy, and opens Add a document for a shared file and a document for its expiry reminder) and `wellbeing` (Screen time, where a day's bar can be tapped to show that day, and its usage access sheet; `app/` puts it over the tabs, opened from More's tile, which shows today's total, and Today's hourglass, both hidden on iOS, and passes Today its Screen time card, and wraps the app in `ScreenTimeCatchUp`, which saves the finished days each time Loopd opens) and `parking` (Where did I park, Phase 13: the Parked here sheet, which `app/` opens from the + sheet's tile, and Today's card with the car to slide) | Another feature's internals; writes to another owner's tables | [1] |
| `packages/sms_parser/` | `parseTicketSms()` and `parsePastedTicket()` read the railway's ticket SMS and the bus operator's booking and journey-day SMS (only the IRCTC and TNSTC wording seen so far). `parseTicketPdf()` reads the text of a ticket PDF (IRCTC, SETC and TNSTC, AbhiBus and redBus layouts, Phase 11); Android gives the text, `core/travel/ticket_pdf.dart` asks for it. Reads one bank SMS into a payment's details: kind, amount, method, the last digits it shows, shop or person, date, reference; the sender code, the message identity and the pattern behind "messages like this". `parseUpcomingDebit()` reads a debit still to come, in ICICI's card wording only. `parseShowEmail()` reads BookMyShow's booking email from the schema.org data inside it and District's from its labels, and `findPoster()` finds a movie's poster on District's movies page (Phase 12). Pure Dart with fixture tests (`dart test` in the package) | Flutter, the database, app imports, real message text | [3] |
| `packages/command_parser/` | `parseCommand()` reads one line of the capture sheet into a draft (an expense, a loan, a repayment, a task or a note) or a question (who owes me, next trip, spending over a period, tasks today, screen time, and the summaries week ahead, month so far and lending by person) or choices to pick from (`ChoiceCommand`, Decide for me), matched against the owner's accounts, categories, people and shops given to it as `CommandWords`; everyday words for the fourteen default categories. Pure Dart with a fixture file of phrases (`dart test` in the package) | Flutter, the database, app imports | Phase 10 |
| `pigeons/` | The Pigeon interface definition | | [0A] |
| `tool/` | `check_architecture.dart`, `check_apk_permissions.sh` | App code | [0A] |
| `drift_schemas/` | Committed schema snapshots, one per version | Hand edits | [0A] |
| `android/app/src/main/kotlin/…/` | `bridge/` (Pigeon host code), `security/` (Keystore), `background/` (WorkManager worker, headless engine, single-writer gate); `notices/` (payment notifications); `bills/` (a card's 11:30 am due-day notification, alarm clocks like the journeys'); `ring/` (the alarm that rings for a reminder, its screen and strip, ADR 0008); `share/` (text shared from another app, or chosen with "Save to Loopd" in a text-selection menu; Copy LinkedIn and Copy GitHub in the icon's menu, ADR 0022; Loopd's own share sheet and the contact picker are in `bridge/`); `usage/` (Screen time from usage events, read when asked, ADR 0020); `icon/` (Loopd's icon by the day, ADR 0026); later `alarms/` | Business rules | [0A], `background/` [0B] |
| `android/app/src/profile/` | The Phase 0B spike lab ("Loopd Spikes"), in profile builds only | Anything the release app needs | [0B] |
| `android/app/src/personal/` | Personal-only code and manifest entries: the SMS permissions; the INTERNET permission and `mail/`, the read-only Gmail IMAP reader (TLS to `imap.gmail.com` only, EXAMINE and BODY.PEEK, bank, BookMyShow and District senders only, with `ShowPictures` for a show's movie picture and District's movies page, ADR 0023; app passwords sealed with a Keystore key in `noBackupFilesDir`; ADR 0019) | Anything the store build needs; any other host | [3], `mail/` [6] |
| `android/app/src/sms/` | `SmsReceiver`, for the personal and tester builds | Anything the store build needs | [14] |
| `android/app/src/loopdtester/` | The tester build's manifest: SMS, no internet. Its mail stand-in is the store build's | Network code | [14] |
| `android/app/src/store/` | The store build's stand-ins: `mail/MailFlavor` has no reader, so every mail call answers "unavailable" | Network code | [6] |
| `android/app/src/test/` | Kotlin JVM tests | | [0A] |
| `android/app/src/testPersonal/` | Kotlin JVM tests of personal-only code, such as the IMAP reader against a fake server | | [6] |
| `test/` | Tests mirroring `lib/`, plus `tool/`; later `support/` for shared fakes | Production code | [0A] |
| `integration_test/` | On-device tests | | [0A] |

## Import rules (checked by `dart run tool/check_architecture.dart`)

1. `core` never imports `app`, `features` or `design_system`.
2. `design_system` imports nothing from the app outside itself.
3. A feature never imports `app`. It imports another feature only through that feature's public file `lib/features/<name>/<name>.dart`, and only for reads.
4. A `*_dao.dart` file is imported only inside the folder of the module that owns it. For example, only `core/ledger` may use the ledger DAO.
5. `packages/` never import the app.
6. Kotlin never uses Tink APIs that can store keys unencrypted (`AndroidKeysetManager`, `CleartextKeysetHandle`, unencrypted keyset serialisation, `InsecureSecretKeyAccess`).
7. `pubspec.yaml` has no networking, analytics or font-download packages. The two network uses, Gmail over IMAP and a show's movie picture, both in the personal build only (ADRs 0019 and 0023), are Kotlin in `android/app/src/personal/`; Dart never opens a connection.

How features talk to each other:

- Writes that cross modules go through core engines.
- Reads go through small read-model providers in a feature's public file.
- Live updates come from Drift's watched queries; there is no event bus.
- Navigation uses the paths in `core/routing`.

## Riverpod

- Riverpod 3 with code generation (`@riverpod`).
- Providers are declared next to the class they provide; the class itself takes its dependencies in its constructor and never sees `ref`.
- Infrastructure is `keepAlive`. The database and the config are opened in `bootstrap()` and injected with `overrideWithValue`.
- Screen state uses auto-dispose providers, with a family for anything looked up by id.
- A feature's screen providers (the read models its screens watch) go in `lib/features/<name>/presentation/providers/`, one file per feature or per screen, such as `accounts/presentation/providers/accounts_providers.dart` (owner, 18 Nov 2026).
- Live queries are stream providers.
- Business rules live in the domain or in an engine, never in a widget or a notifier.
- Tests use `ProviderScope` or a `ProviderContainer` with overrides.

## Database

- One SQLCipher database, `loopd.db`, in the app's private support folder.
- Its key comes from Kotlin, wrapped by the Android Keystore. A new key is created only when no database file exists.
- The SQLCipher library is the build bundled by the `sqlite3` package (`hooks: user_defines: sqlite3: source: sqlcipher` in `pubspec.yaml`).
- Every connection sets the key first, refuses to continue if `cipher_version` is empty, then sets WAL and a busy timeout. Foreign keys are switched on before the database is used.
- One schema version for the whole file. To change the schema:
  1. Add or change tables in `core/database/tables/<owner>.dart` and raise `schemaVersion`.
  2. Run `dart run drift_dev make-migrations`. It writes the new snapshot to `drift_schemas/` and generates migration tests in `test/drift/`.
  3. Write the step, run the generated tests, and never edit a released step.
- Only one engine writes at a time (ADR 0013). The app's engine takes the writer gate before it opens the database; background jobs run inside it while it exists, and otherwise in the headless engine.

## Native code

- Kotlin lives in the app's own Android project, not in a plugin.
- The interface is defined once in `pigeons/platform_api.dart`. After editing it, run `dart run pigeon --input pigeons/platform_api.dart` and commit the generated files.
- Key work runs on Pigeon's serial background queue, so Keystore calls never overlap.

## Errors and logs

- Raw exceptions are turned into an `AppException` at the data and platform edges.
- Log events carry safe fields only (`open_failed code=database.key_mismatch`). Errors are logged as their type, and every line passes through `redactSensitive`.
- The log on the phone (ADR 0014) is `core/logging/log_store.dart` for Dart and `background/BackgroundRunLog.kt` for Kotlin: one file a day each, 30 days, outside the database and the backup. A logger's name decides its part (SMS, REMIND, BACKUP or APP), so a new logger outside `app.`, `core.`, `features.`, `profile.` and `wellbeing.` is not stored. `features/logs/` is the Export logs sheet.

## Commands

```sh
flutter pub get
dart run pigeon --input pigeons/platform_api.dart   # after editing pigeons/
dart run build_runner build                         # Drift and Riverpod code
dart run drift_dev make-migrations                  # after a schema change
dart format lib test tool integration_test pigeons
flutter analyze
dart run tool/check_architecture.dart
flutter test --exclude-tags golden                 # what CI runs
flutter test --tags golden                         # visual tests, on the Mac before handing over
flutter test --tags golden --update-goldens        # after an intended visual change; look at the pictures
(cd android && ./gradlew :app:testPersonalDebugUnitTest :app:testStoreDebugUnitTest)
flutter run --flavor personal                       # Android needs a flavour
flutter build apk --release --flavor personal       # or --flavor store
tool/check_apk_permissions.sh build/app/outputs/flutter-apk/app-store-release.apk \
  android.permission.INTERNET android.permission.RECEIVE_SMS android.permission.READ_SMS
flutter test integration_test --flavor personal     # needs a device or emulator
```

Generated files (`*.g.dart`, `PlatformApi.g.kt`) are committed, formatted with `dart format`, and CI fails if regenerating and formatting them changes anything.

## Naming

- Files are snake_case, with role suffixes: `_screen`, `_sheet`, `_notifier`, `_repository`, `_dao`, `_engine`, `_service`.
- Classes use the same roles: `TravelRepository`, `LedgerEngine`, `NotificationService`.
- Drift tables are plural; their row classes are singular.
- Doc comments go on public APIs of engines and packages; comments explain why, not what.
