# Claude handoff

Notes for Claude between chats: read the newest START HERE first. It is in git at the owner's request (12 Dec 2026), so it never holds the phone's serial, the private SMS, their file names, or any real name, digit or amount.

## START HERE (19 Dec 2026, latest): PHASE 10 DONE. Part 3 committed and pushed on `feat/assistant-tools`; the closing docs on `docs/phase10-done` (branched from it). The owner merges part 3 first, then the docs

- Phase 10 approved by the owner on 19 Dec 2026 after testing part 3 on the phone. Docs: proposal Phase 10 Status row (done) and a Phase 11 Status row (next), proposal-status line 3 and "Phase 10: done" with Still open, CLAUDE.md stage, this note.
- Next: Phase 11, optional enhancements (proposal "### Phase 11"): budgets with alerts, spending trends (three chart types at most), recurring items, upcoming debits, ticket text recognition. The owner starts it on 20 Dec 2026. Ask which items first (any can be dropped), check mockups and decisions, and draw the screens on the canvas for approval before code.
- Checks use Flutter 3.47.9 (`~/fvm/versions/3.47.9/bin`).

## Earlier (19 Dec 2026): Phase 10 PART 3 built on `feat/assistant-tools` (from develop beb2bea, #131); approved and committed as ea2c91d

- Merged so far: round 43 (#126), part 1 (#127), part 2 (#128), round 44 (#129), Phase 9 docs (#130), the + sheet as round 44 with the day and who was paid (#131).
- Package: `TextTool` and `ToolCommand` (model.dart), `tools.dart` (`toolOf` matches the whole line; `runTool`, `tidyLines`, `TextToolResult`), parseCommand checks tools after tasks and before questions. Tests: `tools_test.dart` and tool fixtures.
- App: `CaptureReading.of(..., copied:)` gives the tool chips, `answer` (count words), `result`, `copy` and the line under it; `captureExamples` (12b). The sheet reads the clipboard only once a tool is typed, and again on resume (`AppLifecycleListener`); Copy result sets the clipboard, toasts "Result copied" and closes. `_Result` and `_Examples` in capture_sheet.dart. `openDraft` ignores `ToolCommand`.
- Tests: sheet tests for tools, nothing copied, resume, examples; goldens `capture_{tool,words,unknown}_{dark,light}`.
- Docs: README "Phase 10, part 3", proposal-status Phase 10 table, proposal Status row, CLAUDE.md stage, this note.
- Committed as "feat: text tools and examples in the + sheet (Phase 10, part 3)" and pushed.

## Earlier (19 Dec 2026): Phase 10 in progress. `feat/capture-sheet-tiles` (from develop 634f049), tested and APPROVED by the owner, committed and pushed; the owner opens and merges the PR

- Merged so far: round 43 (#126), part 1 the capture line (#127), part 2 typed questions and summaries (#128), round 44 (#129), the Phase 9 docs (#130).
- The owner removed the Ask rows after trying part 2 (TO-DO.md, removed list). Typed questions stay.
- This branch builds round 44 (A with B's line): six tiles in two columns (`_Tile`), then what was understood (`_Understood`: chips, an answer, or the hint), then `_LineBar` at the bottom with the button inside it, showing `CaptureReading.short` ("Add ₹250", "Lend ₹600", "Received ₹2,000", "Add task", "Save note"); grey with an arrow when there is nothing to open. No Clear button, as drawn. Paste's hint is "Bank message" (the drawing's "A bank message" wrapped).
- Also on this branch (owner's test, 19 Dec 2026): a payment's day after "on" (`pastDayAt` in when.dart, never after today) and who was paid after "to" (`_payee`), both read before the amount and the account; `ExpenseCommand.date`, `ExpenseDraft.date`, and the Date and To chips. The category comes first from who was paid.
- Also on this branch: the Phase 10 status (proposal Status row, proposal-status "Phase 10", CLAUDE.md stage) and this note.
- Checks use Flutter 3.47.9 (`~/fvm/versions/3.47.9/bin`), not the Mac's default. After build_runner, format the `.g.dart` files at width 120.
- On "approved": commit "feat: the + sheet with tiles and the line at the bottom (Phase 10)" with this file, push, compare link.
- Next: part 3, `feat/assistant-tools`: text tools on the copied text (12d, sand colour) and the examples for a line it doesn't understand (12b).

## Earlier (13 Dec 2026): Phase 9 closed and the fixes before Phase 10 merged (#124). `docs/phase9-and-fixes-done` (from develop 7ccbd87), UNCOMMITTED, waiting for "approved"

- This branch carries the Phase 9 closing docs (first written on `docs/phase9-done`, never committed; that branch is left behind) and the record of #124.
- Changes: CLAUDE.md stage; proposal: Phase 9 Status row (done), a "Your fixes before Phase 10" item in section 1, and a Status row for Phase 10 (next); proposal-status: line 3, the "Phase 9: done" section with its Still open list, and a new "Fixes before Phase 10" section at the end; the mockups README heading of the fixes says merged as #124.
- #124 brought database version 27 (a card's optional due date), `loopd_card_chip.dart`, `loopd_ocean_card.dart` (the spending card on Today and Money), the frosted toast with `LoopdToastKind`, and `test/support/find_toast.dart` for toasts whose " · " splits into two lines.
- On "approved": commit "docs: close Phase 9 and record the fixes before Phase 10" with this file, push, compare link.
- Next: Phase 10, the offline assistant (proposal "### Phase 10" and section 10), only when the owner says. Draw any screens not drawn yet first. A problem found in #124 gets a new `fix/` branch. The `owner-bugs` worktree is no longer needed once this merges.

## Earlier (12 Dec 2026): Phase 9 CLOSED by the owner on `docs/phase9-done`, never committed (carried onto the branch above)
- Next: Phase 10, the offline assistant (proposal "### Phase 10" and section 10), only when the owner says. Check for screens not drawn yet and draw them first, as in Phase 9. When the owner reports the week of Screen time figures, record it in proposal-status "Phase 9" Still open.

## Earlier (12 Dec 2026): Phase 9 PART 4 APPROVED, committed and pushed on `feat/wellbeing-today` (from develop 4d03264, part 3 merged as #122); the owner opens and merges the PR

- Built: `ScreenTimeTodayCard` (features/wellbeing, exported; hides itself and brings its own bottom space; icons asked at 36 px like Screen time), `TodayScreen.screenTime` slot after Tasks and before Lent to friends (does not block All clear), passed in by `app_router` with `context.push(RoutePaths.screenTime)`.
- Tests: card 5, Today 2 more, goldens `screen_time_today_card_{dark,light}`. Docs: README "Phase 9, part 4", proposal-status part 3 merged + part 4 row and section, architecture.
- Committed as "feat: Screen time card on Today (Phase 9, part 4)" with this file and pushed. Next: after the merge, the week-long comparison, then close Phase 9.
- After that, Phase 9 is built. Left: the plan's test (a week of figures against Android's Digital Wellbeing on the owner's phone), then close Phase 9 (docs: CLAUDE.md stage, proposal Phase 9 Status row, proposal-status). Phase 10 is the offline assistant: only when the owner says.

## Earlier (12 Dec 2026): round 35 merged (#121). Phase 9 PART 3 DONE on `feat/wellbeing-day` (from develop 3f8edd7), UNCOMMITTED, handed to the owner: tap a day bar (WeekPanel picked/onPick, DayPanel replaces TodayPanel, ScreenTime.appsOn, AppsSpanSwitch dayLabel), label only on picked bar, "Average X / day" (wraps), unlocks top right, hour numbers in 24 columns. Tests: screen 11 (+4 W5), core +1, goldens updated + screen_time_day_{dark,light}. All checks pass (1651). Docs updated on the same branch (owner asked: no separate docs branch). This file is now in git (owner, 12 Dec 2026), without the phone serial, the private file names or numbers from the owner's messages: keep it that way. Fix after owner test: picking a day while This week shows switches Most used back to the day (screen + test + mockup, canvas 1797077115-2ff2). APPROVED: committed "feat: pick a day on Screen time (Phase 9, part 3)" with this file, pushed `feat/wellbeing-day`; owner opens and merges the PR. Then part 4 feat/wellbeing-today.

- Scope moved (told in status): screen 11 is in part 1; part 2 = `feat/wellbeing-days` daily summaries only; part 3 Today card.
- Built: Pigeon UsageApi (hasAccess/openUsageAccess/openAppInfo/read(days)/appInfo); Kotlin usage/UsageTally (pure, 8 JVM tests pass) + UsageReader + bridge/UsageApiImpl (registered in MainActivity); manifest PACKAGE_USAGE_STATS (main) + queries LAUNCHER/HOME. Dart core/platform/usage_platform.dart, core/wellbeing/screen_time.dart (11 tests), features/wellbeing (providers ScreenTimeData keepAlive + AppLabels; screen_time_screen, screen_time_parts, usage_access_sheet), setup_parts moved to design_system/components/loopd_setup_parts.dart, route /screen-time (top-level, push), More tile (today total / "Tap to set up", hidden on iOS), Today hourglass push. ADR 0020; architecture; README "Phase 9, part 1" + round 34 approved; status.
- Tests: screen_time_screen_test 7 pass (icon test uses a fixed base64 PNG: drawing a PNG in testWidgets hangs). Golden test written (screen_time_golden_test.dart), not yet generated. Full suite running.
- Next: full suite, update goldens (More/Today change), look at them, Kotlin full tests, format, architecture, privacy compare, build profile APK, install on Tecno, hand over.

## START HERE (12 Dec 2026, latest): round 34 APPROVED, committed (c492ba9) and pushed on `docs/draw-wellbeing`; owner opens and merges the PR. Next: part 1 `feat/usage-reader` from the new develop. In part 1, change README round 34 "Waiting for the owner's look" to "Approved by the owner on 12 Dec 2026" and the status table's part 0 row to "Approved and merged" (committed text still says waiting).

## START HERE (12 Dec 2026, latest): Phase 9 ROUND 34 DRAWN on `docs/draw-wellbeing` (from develop 3b14dc0), UNCOMMITTED, waiting for the owner's look

- Owner 12 Dec: keep 11 and Today's Screen time card; draw round 34. Drawn: W1 `UsageSetup` (allow, Open Usage access), W2 `UsageSetupBlocked` (still off: Open app info / Open Usage access), W3 `WellbeingNew` (Wellbeing history="new": 3 days, dashed empty bars, "comparison starts once Loopd has two weeks"), W4 `WellbeingWeek` (apps="week"; screen 11 now has a Today | This week switch, interactive). New canvas group 15 at y 34454/34734. Screen 11 average now computed: 3 h 47 m.
- Docs: README round 34 + rows W1-W4 + group 15; proposal-status line 3 (Phase 8 done, Phase 9 started) + "Phase 9" section with parts; CLAUDE.md stage; proposal Phase 9 Status row + section 9 line. Privacy compare clean (a week figure in the mockup changed to avoid a match).
- Canvas published as `1797071823-6de2`.
- Next: owner looks; on "approved": commit "docs: draw the Screen time screens (round 34)", push, compare link. Then part 1 feat/usage-reader.

## START HERE (12 Dec 2026, latest): Phase 9 (Digital Wellbeing) STARTED by the owner. Phase 8 docs merged (#117, develop 3b14dc0). Checked out: develop.

- Asked the owner (one message): keep mockup 11 (Wellbeing.dc.html) and Today's Screen time card (Main.dc.html) as they are? OK to draw round 34: W1 allow usage access (sheet, like S1), W2 restricted settings (like S2), W3 first day / no history, and a Today | This week switch on the apps list (section 9 asks for the week's most-used apps; mockup 11 shows only today)?
- Proposed parts: 0 docs/draw-wellbeing (round 34); 1 feat/usage-reader (Kotlin usage/ from foreground events as in the 0B spike UsageSpike.kt, unlocks, hours, opens; launcher <queries> for names and icons; setup sheets; More tile + Today hourglass open it); 2 feat/wellbeing-screen (daily snapshots, schema v26, daily job + catch-up on open, screen 11); 3 feat/wellbeing-today (Today card, after Tasks, before Lent to friends). Then a week compared with Android's own Digital Wellbeing.
- Known from 0B: count foreground events, not totalTimeVisible (off up to 2.5x); home screen left out; iOS hidden.

## START HERE (12 Dec 2026, latest): Phase 8 DONE (#112 to #116, develop a9d9c46). `docs/phase8-done` COMMITTED (842b6b9) and PUSHED, owner opens and merges the PR (CLAUDE.md stage, proposal Phase 8 Status row, proposal-status "Phase 8: done" + Still open list); waiting for "approved", then commit "docs: close Phase 8", push, compare link. Phase 9 (Digital Wellbeing) only when the owner says.

## START HERE (12 Dec 2026, latest): Phase 8 PART 4 APPROVED, committed (1c93ab0) and pushed on `feat/weekly-backup`; owner opens and merges the PR. Then Phase 8 is complete: close it (docs/phase8-done) when the owner says

- Parts 1 to 3 merged (#113, #114, #115; develop 0a7b07e). Part 4 = weekly automatic backup, while charging, resumable.
- Built: Kotlin `backup/ResumableBackup.kt` (state in noBackupFilesDir/backup/weekly-run.json, no keys) + `BackupPlan`/`EntryReader`/`writePart`/`writeIndex` split out of `BackupWriter` (Back up now uses the same plan); `BackupKeys.keyId()`; failure `run_lost`; Pigeon `startRun/writeNextPart/finishRun/endRun/abandonRun(runId)/scheduleWeekly`; `BackgroundJobWorker.enqueueDaily` (periodic 1 day, requiresCharging, KEEP) + `cancel`; BackupApi registered in the headless engine. Dart: `WeeklyBackupSettingStore` (core/settings: `backup.weekly`, `backup.weekly_run` with copy key, `backup.weekly_failure`), `BackupEngine.backUpWeekly/setWeekly/syncWeekly/watchWeekly` (static busy flag; due = 7 calendar days after newest verified; give up after 7 days, folder changed, newer Back up now, or switch off; run_lost restarts once; recorded 'written' + checking stage before read-back), `WeeklyBackupJob` (`backup.weekly`) in app_jobs, bootstrap syncs schedule, 10f switch live + red box for weekly failure.
- Checks: analyze clean, architecture passed, format clean, flutter test and Kotlin tests passed, profile APK built and installed (Tecno, --user 0 -r), privacy compare CLEAN (a test literal changed to avoid a match).
- Docs: ADR 0011 "The weekly backup, as built", ADR 0013 periodic work, architecture.md, mockups README "Phase 8, part 4", proposal-status (part 3 merged #115, part 4 row + section, open point: no failure notification).
- Next: owner tests; on "approved": commit "feat: the weekly automatic backup (Phase 8, part 4)", push, compare link.

## START HERE (11 Dec 2026, latest): Phase 8 PART 1 APPROVED, committed (ab7ef59) and pushed on `feat/vault`; owner opens and merges the PR, then part 2 (Vault files in backup)

- Owner changes while testing: picked file's name fills the Name box; swipe a document row left to delete (Undo). Both recorded in mockups README round 33 and proposal-status.

- Round 33 merged (#112). Part 1 = core/vault (tables v25, engine, DAO, tests), Vault lock setting, VaultFiles (Pigeon takePhoto + FileProvider camera, no permission), shared LoopdCategoryForm (expense sheet refactored onto it), features/vault (VaultScreen, VaultCategoryScreen, DocumentScreen, DocumentSheet add/details, VaultCategorySheet, VaultGate + VaultUnlock), routes /more/vault[/category/:c[/document/:d]] and /more/vault/document/:d (navigate with context.go so the shell location listener locks/unlocks and sets the private window), More tile + Vault lock switch, SharedFileHost sweep keeps travel ∪ vault file ids, bootstrap ensureDefaults.
- Checks done: flutter analyze clean, architecture check passed, format clean, flutter test passed (Vault goldens added; More and App lock goldens updated for the new row), Kotlin unit tests pass, profile APK built and installed on the Tecno (--user 0 -r). Privacy compare: the only number hits were code (generated column names, a hash, layout sizes).
- Next: owner tests on the phone; after "approved": commit (feat: the Document Vault (Phase 8, part 1)), push, compare link. Then part 2 (Vault files in backup).

# Claude handoff (older notes)

## START HERE (11 Dec 2026, later): Phase 8 STARTED, part 0 (round 33) APPROVED with both suggestions, committed and pushed; next part 1 after the owner merges it

- Branch `docs/draw-vault` (from develop 162c674), UNCOMMITTED: round 33 mockups V1 to V10 (Vault locked/empty/category/add/details/edit/open/export/shared file/expiry), More gets a Vault lock switch, 10f weekly row says "while charging", README round 33, TO-DO item 11 (PDF reading, Phase 11), proposal section 19 (weekly = charging only; no test restore), ADR 0011 note, proposal-status "Phase 8", CLAUDE.md stage. Privacy compare clean (1186 lines).
- Canvas published as `1797003113-b0fd` (also brought CategorySheet, PasteSms, TripSheet up to the repo: the canvas had been behind since 8 and 9 Dec).
- Owner answers 11 Dec: keep 10b/10e/10f; weekly backup only while charging; share asks Ticket or Document (Ticket = Add trip with file attached, fill by hand); expiry reminder once, 9:00 am, 14 days before; PDF reading postponed.
- Waiting on: the owner's look at round 33, and the two *Suggested* points in it (Vault lock off only while App lock is on; default Vault category names fixed, own ones deletable only when empty). Then commit/push `docs/draw-vault`, then part 1 on `feat/vault`.

## Earlier: Phase 7 CLOSED (11 Dec 2026, night)

The owner is starting a new chat for Phase 8. Read this section, then sections 1, 2 and 5. Check git first (`git fetch`, then look).

**Where things stand**
- Phase 7, Planner (Notes and Tasks), is done and approved (11 Dec 2026): #107 notes, part 2 tasks (03ae627, pushed straight to `develop` without a PR, cause never found; the owner kept it), #108 task reminders, #109 round 32 mockups (8c, 8d), #110 Save to Loopd and a note line to a task.
- `docs/phase7-done` (3891768, "docs: close Phase 7") is COMMITTED and PUSHED. The owner opens and merges its PR (compare link: develop...docs/phase7-done). It changes CLAUDE.md "Current stage", proposal-status (Phase 7 done, "Still open (Phase 7)" list) and the proposal's Phase 7 Status row. Check it is merged before branching for Phase 8.
- `develop` before that merge: `11a9231` (#110). Schema v24.

**Phase 7 decisions to keep (all recorded in the repo):**
- Today: Tasks card shows only while a task is open (overdue or today), and sits AFTER Spending, before Lent to friends.
- Task reminders (10g): leads At the time, 10 min or 1 hour before (30 min dropped); snooze 10/30/60 min; daily summary 07:00/08:00/09:00/21:00, asked once after the first reminder; quiet hours 22:00–07:00 hold task reminders and snoozes to 07:00 with sound (tasks only). Done needs unlock and ticks through the `task.act` background job. Kotlin `tasks/TaskKeeper` (ADR 0008 "Task reminders").
- Save to Loopd (8c): shared text, or "Save to Loopd" in any text-selection menu (ShareActivity takes PROCESS_TEXT), asks Note / Task / Bank message; a found payment puts Bank message first in green. A note from it is kept only once changed or Save note is tapped.
- Make a task (8d): first item in a note's text menu (else hidden behind ⋮); the whole line becomes a task due today; the line stays in the note (owner).

**Still open from the owner's phone (in proposal-status):** Phase 7 steps were approved after installs but not reported one by one (reminder sound, Done while locked, Snooze, quiet hours, summary, restart on HiOS, Save to Loopd in other apps' menus). Phase 6 list and the two Phase 4 notification problems are still open too.

**Phase 8: Document Vault and backup completion (proposal "### Phase 8", about line 1159; Vault rules in section 8 "### Document Vault", about line 476)**
- Scope: the Vault (inside More; category icons and the new category sheet, 10e shares `CategorySheet` with expense categories 10d), vault files added to the backup, the optional weekly automatic backup (resumable), the full backup and restore round-trip test, document expiry reminders through the reminder engine.
- Mockups to re-check with the owner BEFORE code: 10b `Vault.dc.html`, 10e `VaultCategoryNew.dc.html` (in `CategorySheet.dc.html`), the backup sheet 10f (`BackupSheet.dc.html`; its weekly switch says "Comes in Phase 8"). Restore and change/forgot passphrase sheets (10i to 10l) are already built (`lib/features/backup/presentation/`).
- **Pending decision (proposal section 19): the weekly backup's conditions** (battery, charging, Wi-Fi none since offline). Ask the owner; don't build on it until answered. Also pending: "an in-app test restore" is new scope; only suggest it.
- iOS: Vault encryption is Coming Soon; file import Not Yet Verified.
- Suggested first step: propose a split into parts (one branch and PR each), show the owner 10b/10e/10f on the canvas, record answers in `docs/mockups/README.md`, then build part 1.

**How part work went in Phase 7 (keep doing it):** design on the canvas first if any screen is not drawn (a `docs/draw-...` branch, its own PR); build on `feat/...` from latest develop; full checks; install on the Tecno; short report with numbered phone steps and Not Yet Verified; wait for "approved"; commit, push the branch only (`git push -u origin <branch>`), give the compare link; after merge, `git fetch` and check develop really has it before saying so.

## 1. Git state when this was written (11 Dec 2026, night): check it first (`git fetch`, then look)

| What | State |
| --- | --- |
| `origin/develop` | `11a9231` (#110, Phase 7 part 4). `docs/phase7-done` (3891768) pushed, PR to be opened and merged by the owner |
| Checked out | `docs/phase7-done` in the main folder. Switch to `develop` and pull before new work |
| Phone | Tecno, profile 0: part 4 build installed 11 Dec 20:32 (profile APK, data kept, schema 24) |
| Old worktrees | Many under `../ledgerly-worktrees/` from Phases 2 to 5, all merged long ago. `../ledgerly-approved` (`docs/phase2-approved`): old, ask before removing. Remove worktrees only if the owner asks |
| Two `superseded: ...` stashes | **Never apply them.** Drop them only if the owner asks |

## 2. What to do next

1. Check the `docs/phase7-done` PR is merged (`git fetch`; `git log origin/develop`). If not, tell the owner the link above.
2. Phase 8 starts only when the owner says. Then: read proposal "### Phase 8" and section 8 "### Document Vault", the README rows 10b, 10e, 10f, and ask the owner to re-check those screens on the canvas (one short message, the screen links, the weekly-backup conditions question). Propose the parts.
3. Older notes (lending, SMS formats, notification problems) are history now: what is still open is in `proposal-status.md` (each phase's "Still open") and section 4 below. The previous long version of this file is kept outside git at `/private/tmp/claude-502/s/262341191843/scratchpad/CLAUDE-HANDOFF.before-phase8.md` until the scratchpad is cleared.

## 3. The owner's real SMS

- They are saved word for word in two files in `private-sms/` on the owner's Mac (mode 600, ignored through `.git/info/exclude`). **Don't ask for them again.**
- The ICICI messages the owner sent on 1 Dec are in the second file too. A message they paste in chat is private as well: add it there before writing tests, so the check covers it.
- The formats, without personal details, are in the `owner-accounts-and-sms` memory. Sender IDs are not in the files.
- Never put their names, digits, amounts or links in git, tests, docs, the canvas or any outside service. Never open their links. Use made-up details, such as Asha Kumar or a card ending 4417.
- Never run `git clean -x`. Don't read the phone's SMS over adb; the owner has not allowed it.
- **Before committing, and before each push or canvas publish,** compare the new lines with both private files: run `python3 -I private-sms/compare.py` from the repo root while the changes are **not committed yet**, joined to the next command with `&&`.
  - **A clean tree is not a pass.** It compares uncommitted changes (staged or not) and new untracked files with `HEAD`. After a commit it compares nothing and still exits 0, so check that "added lines" is not 0 and fits the change. Canvas files must match repo files it has checked, because it doesn't read the scratchpad.
  - It stops on a number match or a name in its fixed list. A planted number proved the first; the second was not tested that way. **New private words are printed but don't stop it, so read that list:** other names appear only there. Bank template words, such as "Cardmember", are fine.
  - It reads `private-sms/` from the folder it runs in, so it can't run as it is in another worktree. Work in the main folder, or run the same script with full paths to the private files. Never copy those files.
  - Layout and maths numbers can match too. Change the number and run it again; never skip the check.
  - It skips new PNGs, so look at them yourself. It also skips 2026 and numbers with fewer than three whole-number digits and ignores the app's package name when checking names.
  - **Don't rely on `set -e`: it does not stop commands run from here.** Earlier automatic checks on 30 Nov could not stop, but their printed results had no matches apart from 2026.
  - **Stop if a file can't be read: an empty comparison is not a pass.** Check for the owner's name separately.
  - The script has names in it, so it stays in `private-sms/` (mode 600).

## 4. Open with the owner

**No answer yet. Don't assume one.**
- **Did step 8 of the paste test work?** That is sharing from a real app, with only one Loopd in recent apps. They approved and merged it, but did not report each step or answer this. Two made-up shares over adb, with Loopd open and then in the background, kept one process and one `MainActivity`. The text was not in Loopd's own log.
- **Suggested, not approved and not built:** ignore SIP and PLI confirmations until Phase 13, but never the bank's own debit; and ask "loan or expense?" when a payee's name looks like a person's.
- "From Unknown" is approved and merged in #52. The owner's first word was "Unknown". They were offered it alone and did not ask for it.
- **Answered (1 Dec):** for that ICICI standing instruction payment, the owner got only the "successfully processed" SMS and no "spent" SMS. It isn't counted twice, so there is nothing to fix. Don't ask again.
- The old questions about the YES refund and the three Kiwi bills in Money were about data that the fresh install removed from profile 0.
- **Found in #55, not fixed:** the Add account card preview is 17 px too wide at 320 px with 1.5x text. The owner was told.
- **Closing Loopd's process by itself**, to avoid late notifications (ADR 0007): not built. Risks: a half-typed form is lost, App lock asks every time, and a running backup stops. Suggested: a separate branch, and only when SMS detection is on, nothing is open or running, and App lock is off or set to Now. Activity open time measured on the phone: about 0.09 s while running, 0.36 s from closed (not the full load).
- Remove the eight old images in `test/app/shell/failures/`? Show a list of ignored messages? Remove the Loopd Spikes launcher icon?
- The tab bar is 16 px too wide at 320 px with 1.5x text (an older problem). The owner was told and has not asked for a fix.

**Checked on the phone by the owner:** all the steps for #55; the mandate name on its real SMS (#56, through the check); both ICICI messages by pasting (#57); and notifications show on the lock screen once HiOS's own setting is on, and a self transfer shows one notification. They also approved `fix/payment-notifications`, but did not report each test step. **Not Yet Verified:** the ICICI paid notice and account debits arriving as real SMS; sharing from a real app, including while locked; new real SMS in the Kiwi, sender name, card digit, `RSP*` and APY formats, and their notifications; every notification button with real SMS, the lock screen with sensitive content hidden, N6 on a new install, a real refund SMS on the new build, and the integration test. Nothing on iOS is ever verified.

## 5. Rules that matter every time

- **Make changes on a new branch from the latest `develop`, then STOP.** No commit, push or PR until the owner says "approved", for code and docs alike. One branch and one PR per part. **Claude never merges.** Never force-push or rewrite `develop` or `production`, delete remote branches, or change branch protection. Don't offer to recreate `production`.
- **After approval:** Conventional Commit with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`; `git push -u origin x:x`; then give the compare link and a PR description that ends with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. `gh` is not installed. If the system gives newer attribution lines, use those. Start the hand-over message with the audience line ("Written for: ...").
- **Every hand-over says** what changed and why, how to test it on the phone (short steps, each with what they should see), and what was not tested. Report failures and unproven causes as they are.
- **Check earlier decisions before asking** (README, status, proposal, this file). Use simple, clear English. Explain Riverpod with an example. The owner types fast, so read for meaning. Use they/them.
- **Product:** no network, no AI, and nothing detected is saved silently. Spend only: no balances, income, transfers or card bill entries. Don't add scope: suggest it. Don't build on a pending decision.
- **Canvas:** https://claude.ai/artifact/LGbLMacN52Aq8mq8pi7bNa (slug `9c0af332-5133-4f4d-9d68-dc9f9434ae4b`), last published as version `1797003554-37b5` (11 Dec 2026, round 33, Vault header Add removed by the owner: Vault V1 to V10; group 13 now has a second row at y 31450, group 14 moved to y 32614/32894). It is an artifact made from the Design type: read `SKILL.md` with `read_file` first, `list_files` for the live version, then `publish_files` with `mode: "patch"`, `base_version`, and each file as `project/<Name>.dc.html` from `docs/mockups/` (plus `project/canvas.json`). Local `docs/mockups/` matched the canvas then.
  - Groups are rows: dark on the left, light from x 3760, 470 px apart, 8 screens a row. Group 12 (Planner) is now full (8 screens). Put a new screen at the end of its group, both themes; check overlaps; keep `canvas.json` indent 2 and no trailing newline. A light screen is a small file that `dc-import`s the dark one with `theme="light"`.
  - **The owner can edit it: read the live file before replacing it.** Read each comment's exact words; automatic replies are not the owner's approval.

## 6. Checks, builds and the phone

- **Run both CI jobs in a fresh clone only when the owner asks** (memory `check-ci-in-a-fresh-copy`, 6 Dec): clone into the scratchpad, copy in only `git ls-files -mo --exclude-standard`, check that `private-sms` was **not** copied, and make a throwaway commit there. Follow `.github/workflows/ci.yml` with `TZ=UTC CI=true`, including `dart pub get` in `packages/sms_parser`. Set `ANDROID_HOME=$HOME/Library/Android/sdk`, or the permission checks stop without checking. Check each step's exit code, not just the script's. GitHub's run is the final check.
- Last results (11 Dec 2026, part 4): 1462 app tests with goldens, Kotlin unit tests (`cd android && ./gradlew :app:testPersonalDebugUnitTest -q`), `flutter analyze`, `dart run tool/check_architecture.dart` and the CI format check (`dart format --output=none --set-exit-if-changed lib test tool integration_test pigeons`) all clean. Every Lending rule that was turned off (23 checks) was caught by a test. Turn each new rule off on its own to check that a test catches it. Debug and profile builds have the internet permission for Flutter's tools; release builds must not.
- **A CI script must return its own exit code**, and each step must be read: a background job once showed 0 only because `cat` worked. Use a new folder for each run, and check that the files it tested are the ones being committed. A new folder's first build downloads a file from GitHub, so it needs the network.
- Parser changes: compare readings of the private files before and after by hash, printing nothing from them. Run both versions on the same copy of the files, because adding a message changes how a script splits them.
- The comparison caught a real bill amount used in a test. Choose made-up amounts first, then compare.
- Look at changed goldens. After a failed golden run, delete only the images that run made. The eight older ones in `test/app/shell/failures/` stay unless the owner asks. For a bug fix, make sure its test fails without the fix. Delete temporary test folders and scripts afterwards.
- Code generation: `dart run pigeon --input pigeons/platform_api.dart` and `dart run build_runner build`, then `dart format`. Riverpod drops "Notifier" from provider names, so the provider is `paymentNoticesProvider`.
- **The schema is v24 and has run on the phone. Never edit earlier versions: the next change is v25.** Run `dart run drift_dev make-migrations` as well. Each `customSelect` watcher needs its own SQL.
- **Phone:** the owner's Tecno only (its adb serial is in Claude's local memory `install-build-on-phone`, kept out of git), never the Pixel. Use `flutter build apk --profile --flavor personal`, then `adb -s <serial> install --user 0 -r ...` (keeps the data), then force-stop and start it, both with `--user 0`. **The phone has profiles 0 and 10, and Loopd is in both: check that `am get-current-user` is 0, and never uninstall or clear anything without `--user 0` and the owner's own request.** Wait for a steady USB connection, run each step only if the one before worked, and check the app's update time: one install on 30 Nov failed when USB dropped. Never leave it force-stopped, because SMS won't arrive. In zsh, write the `-s` value out in full. `am kill` does not end Loopd there. Look only at Loopd's own logs and entries, and take no screenshots that could show private content. Don't answer permission questions for the owner. Spike lab button 18 shows made-up notifications that save nothing.
- HiOS freezes Loopd about 5 to 12 s after it leaves the screen, and a frozen app misses the SMS broadcast. Loopd catches up the next time it runs.

## 7. Where the SMS, paste and notification code is

- **Parser:** `packages/sms_parser/lib/src/parse.dart` (`parsePasted`, `_sender`, `_billPaid`, `_cardBank`) and `model.dart`. Fixtures and tests are in `test/` there. `_isUpcoming`, `_digits` and `_payeePatterns` are there too.
- **`lib/core/capture_inbox/`:** `capture_inbox_engine` (SMS and pasted messages share `_detailsOf`, `_hasReference` and `_keep`; it also has `readPasted` and `addPasted`), `capture_dao`, `capture_types`, `bill_copies`, `pairing`, `own_name`, `sms_scanner`, `payment_notices` (what one says and its version), `payment_notifier` (announce, `markSeen`, refresh, act). Bank names and sender codes are in `lib/core/ledger/banks.dart`.
- **Screens:** `lib/features/review/presentation/` (`paste_sheet`, `review_parts`, `review_look`, `review_stack`, `pair_card`), `lib/features/capture/presentation/capture_sheet.dart`, and `lib/features/expenses/presentation/expense_sheet.dart`.
- **App:** `lib/app/shell/` (`shared_text_host`, `open_review`, `payment_notice_host`, `app_shell`) and `lib/app/sms_auto_scan.dart`. `lib/core/platform/shared_text.dart` has `shareApiProvider`, and `pigeons/platform_api.dart` defines `ShareApi`.
- **Android:** `share/` (`ShareActivity`, `SharedText`), `bridge/ShareApiImpl.kt`, `notices/`, `bridge/NoticeApiImpl.kt`, `background/`.
- The decisions are in ADR 0007 (capture, pairs, notifications), 0008 (drawing and buttons) and 0013 (jobs), and `docs/architecture.md` has the module map.
- Section numbers elsewhere that mention this handoff's old sections (code map, ledger, earlier phases) refer to the archive.


## Phase 8 part 2 (11 Dec 2026): merged as #114
Vault files go in the backup (entry kind `stored_file`; restore also takes the old `ticket_file`). Kotlin helper `backup/StoredFiles.kt` with a round-trip test `StoredFilesTest`; Dart test for travel ∪ vault ids. ADR 0011 and proposal-status updated. All checks pass; installed on the Tecno. Waiting for the owner's approval, then commit, push, compare link.

## Phase 8 part 3 (11 Dec 2026), on `feat/vault-share`, committed and pushed; waiting for the owner to merge
V9 share sheet (Save to Loopd file mode in `capture`; app/shared_file_host asks Ticket or Document), Share in place of Export (owner): vault `share_sheet.dart`, Kotlin `FileApi.shareFile` (cache/shared + FileProvider + ACTION_SEND chooser), `vault.share_asked` setting, V10 expiry reminders (Kotlin `documents/DocumentKeeper`, Dart `core/reminders/document_reminders.dart`, tap `document:<id>` in journey_host). Docs: README "Phase 8, part 3", ADR 0008/0010, architecture, status. All checks pass; installed on the Tecno. Waiting for approval.

Also in part 3 (owner, 11 Dec): Vault default Travel replaced by Other (vault-other, dots icon, last); ensureDefaults moves vault-travel docs to Other and deletes Travel.
