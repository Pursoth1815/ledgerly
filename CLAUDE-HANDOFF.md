# Claude handoff

Notes for Claude between chats. There is one handoff file, this one; the old private archive was removed at the owner's request (19 Dec 2026). It is in git (owner, 12 Dec 2026), so it never holds the phone's serial, the private SMS, their file names, or any real name, digit or amount. Keep only the current state and the rules that still apply: when a phase closes, replace START HERE instead of stacking new sections on top.

## START HERE (19 Dec 2026): Phase 11 started; the plan is at revision 3.6

- Phases 0 to 10 are done and merged; Phase 10 (the offline assistant) closed with #132 and #133.
- The owner's answers of 19 Dec 2026 are in `proposal-status.md`, "Phase 11", and the proposal's revision 3.6 table. In short:
  - **Phase 11, in this order:** 1 a ticket from its PDF or a photo (fills Add trip); 2 spending trends (month by month, categories this vs last, by weekday); 3 recurring items you add and confirm, and upcoming debits; 4 money you owe (mirror of Lent, no due dates, never spending); 5 split a bill (your share spending, friends' shares Lent); 6 shop history.
  - **Budgets are removed.** Exports as CSV or PDF and importing a bank statement are not wanted.
  - **Phase 12 is investments** (moved up from 14), with the other ideas to choose from when it starts. Hardening is Phase 13, widgets and the bubble Phase 14.
- `docs/phase11-plan` was merged as #134. Round 45 (T10 to T12) is committed and pushed on `docs/draw-ticket-pdf`, for the owner to merge first.
- **Part 1 is approved (19 Dec 2026) and pushed on `feat/ticket-from-pdf`** (branched from `docs/draw-ticket-pdf`; merge round 45 first). A separate `fix/marked-bill-payment` branch, from develop, holds two fixes from that phone test: a card bill marked as paid keeps the payments made by its pay-by day, and Today keeps its cards while their data is read again:
  - `packages/sms_parser/lib/src/ticket_pdf.dart`: `parseTicketPdf()` for IRCTC, SETC/TNSTC, AbhiBus and redBus text. The owner's four PDFs in `private-sms/` (mode 600) all read right on the Mac; read them only through pipes from a scratchpad venv with pypdfium2, never copy them, and check new lines against their numbers too, since `compare.py` reads only the SMS files.
  - Kotlin `FileStore.text()` and pigeon `FileApi.readPdfText` (Android 15 page text, S extension 13); `TicketFiles.readText`; `core/travel/ticket_pdf.dart`.
  - The trip sheet reads a shared or attached PDF (T10), adds it to a ticket already saved with its PNR (T11), or says it could not (T12). A bus has Operator and Boarding point (`TripInput.boardingPoint`, kept in `trips.boarding_from` for a bus).
  - Seat and berth (owner, 19 Dec 2026): the number is the seat, the berth is LB, MB, UB, SL or SU, in the SMS reader too. Database version 28 moves a saved train's number-only berth to its seat.
  - Android's text differs from PDFium's on the Mac ("Booked From", "CNF /S7/42/MIDDLE", places broken after a hyphen). To see it, a tiny dex run with `app_process` on the phone prints `PdfRenderer` page text to the terminal; nothing is written to the phone or the Mac. Remove the dex from `/data/local/tmp` after.
- Part 1 and the fixes are merged (#135, #136). **Part 2, spending trends, is drawn as round 46** (5d, and 5e as story cards, option A of three, chosen by the owner on 19 Dec, a new group 21 at the end of the canvas, as group 7's row was full; the Money tab's Ocean card stays as built) and merged as #137 (canvas version 1797676914-7ac7). **Part 2 is built on `feat/spending-trends`, uncommitted, waiting for the owner's phone test:** `core/ledger/spending_trends.dart` works the trends out from the same rows as Money (`LedgerEngine.watchSpendingTrends`, `LedgerDao.firstExpenseDate`); the row on Money and the page are `features/expenses/presentation/trends_page.dart`, at `/money/trends`. What was settled while building is in `docs/mockups/README.md`, "Phase 11, part 2". After seeing it the owner kept Categories on Money, had the trends page open over the tabs (done), and asked for a new trends card: the owner picked B of round 47's three and asked for more like it: B1 to B4 were drawn (canvas version 1797686487-dbd5) and the owner chose B4, story rings, now built in `SpendingTrendsRow`.

## Rules that matter every time

- **Make changes on a new branch from the latest `develop`, then STOP.** No commit, push or PR until the owner says "approved", for code and docs alike. One branch and one PR per part. **Claude never merges.** Never force-push or rewrite `develop` or `production`, delete remote branches, or change branch protection.
- **After approval:** Conventional Commit ending with the Co-Authored-By line the system gives; `git push -u origin <branch>`; then the compare link from CLAUDE.md, rule 8. `gh` is not installed.
- **Every hand-over says** what changed and why, short numbered phone test steps with what the owner should see, and what was not tested. Report failures as failures.
- **Check earlier decisions before asking** (mockups README, status, proposal, this file). Simple, clear English and short messages. Explain Riverpod with an example. The owner types fast, so read for meaning. Use they/them.
- **Product:** no network (except the personal build's Gmail IMAP fetch), no AI, and nothing detected is saved silently. Spend only: no balances, income, transfers or card bill entries. Don't add scope: suggest it. Don't build on a pending decision.
- **Canvas:** https://claude.ai/artifact/LGbLMacN52Aq8mq8pi7bNa (slug `9c0af332-5133-4f4d-9d68-dc9f9434ae4b`), last updated as `1797668552-cfb0` (round 45). The owner edits it by hand: read the live files and compare with `docs/mockups/` before publishing. Publish with `publish_files`, `mode: "patch"`, `base_version`, each file as `project/<Name>.dc.html`, plus `project/canvas.json`. Groups are rows, dark on the left and light from x 3760; a light screen `dc-import`s the dark one with `theme="light"`. When committing `canvas.json`, rebuild it from HEAD with only the real changes (indent 2, no trailing newline) to keep the diff small. The canvas refuses a publish that changes lines its page saved (409): only add lines, inserting new boards after an existing one rather than at the end of a list.

## The owner's real SMS

- They are in `private-sms/` on the owner's Mac, ignored through `.git/info/exclude`. **Don't ask for them again**, don't copy them, never run `git clean -x`, and don't read the phone's SMS over adb.
- Never put their names, digits, amounts or links in git, tests, docs, the canvas or any outside service. Use made-up details.
- **Before committing, and before each push or canvas publish,** run `python3 -I private-sms/compare.py` from the repo root while the changes are **not committed yet**. Check that "added lines" is not 0. It stops on a number match: layout numbers (such as 500 from `w500`) and amounts already in the repo are accepted; a made-up number that collides is changed. Read its list of new private words. It skips PNGs, so look at new images yourself.

## Checks, builds and the phone

- **Use CI's Flutter, 3.47.9:** `~/fvm/versions/3.47.9/bin` (the Mac's default is newer).
- Before a hand-over: `dart format -l 120 --set-exit-if-changed lib test packages/command_parser`, `flutter analyze`, `dart run tool/check_architecture.dart`, the packages' `dart analyze` and `dart test`, `flutter test --exclude-tags golden`, `flutter test --tags golden` (look at changed goldens), `flutter build apk --flavor personal --profile` and `--flavor store --release`, then `tool/check_apk_permissions.sh` on the store APK with `ANDROID_HOME=~/Library/Android/sdk` (INTERNET, RECEIVE_SMS and READ_SMS must be absent).
- After `build_runner`, format the changed `.g.dart` files at width 120. Run CI in a fresh clone only when the owner asks.
- The schema is v27. Never edit earlier versions; the next change is v28, with `dart run drift_dev make-migrations`.
- **Phone:** the owner's Tecno only (its adb serial is in Claude's local memory, not here). Install the personal profile APK with `adb -s <serial> install -r`, then force-stop and launch `com.pursoth.loopd`. If adb sees no device, restart the adb server. Never uninstall or clear data. HiOS freezes Loopd about 10 s after it leaves the screen; Loopd catches up when it runs again.

## Where things are

- `docs/architecture.md` has the module map and import rules; the ADRs in `docs/adr/` hold the decisions (0007 capture and pairs, 0008 drawing and buttons, 0013 jobs, 0019 Gmail, 0020 screen time).
- **Parsers:** `packages/sms_parser` (bank SMS and emails) and `packages/command_parser` (the capture line: `parse.dart`, `ask.dart`, `when.dart`, `tools.dart`, with `test/fixtures.dart`).
- **Capture sheet:** `lib/features/capture/` (`capture_sheet.dart`, `domain/capture_reading.dart`, `domain/capture_answer.dart`); forms open through `lib/app/shell/open_draft.dart`.
- **Money:** `lib/core/ledger/` (the ledger engine, banks), `lib/core/capture_inbox/`, `lib/features/expenses/`, `lib/features/lending/`, `lib/features/review/`. **Travel:** `lib/core/travel/`, `lib/features/travel/`.
