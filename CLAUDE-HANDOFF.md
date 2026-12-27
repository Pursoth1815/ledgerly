# Claude handoff

Notes for Claude between chats. There is one handoff file, this one; the old private archive was removed at the owner's request (19 Dec 2026). It is in git (owner, 12 Dec 2026), so it never holds the phone's serial, the private SMS, their file names, or any real name, digit or amount. Keep only the current state and the rules that still apply: when a phase closes, replace START HERE instead of stacking new sections on top.

## START HERE (27 Dec 2026): Phase 12, part 1 (repeating payments in the Agenda) is done and merged (#145 to #147); part 2, the profile sheet, is built and approved on `feat/profile`, waiting for the owner to merge its pull request; the plan is at revision 3.8

- Phases 0 to 11 are done and merged (#144 was the last). How each was built: `proposal-status.md` and `docs/architecture.md`.
- **Phase 12 (owner, 26 Dec 2026):** 1 repeating payments (PRs A, B, C), 2 a profile sheet, 3 show tickets, 4 a background test, 5 job mail alerts only if 4 passes. Investments are removed. Phase 13 is later ideas, not scheduled; hardening is Phase 14, widgets Phase 15. The owner's answers, with those for PRs B and C, are in `proposal-status.md`, "Phase 12".
- **PR A:** a payment is a task with an amount (ADR 0021, database version 31), never money itself.
  - `core/planner/`: `tasks_engine.dart` (`linkExpense`, `pay`, `skip`, `reopen`, `stopRepeating`), `planner_types.dart` (`nextTaskDate`, `TaskLists`), `paid_expenses.dart` (closes a payment while its expense is saved, opens it when that is deleted; its row holds it back during the Paid moment).
  - `features/tasks/presentation/`: `payment_row.dart` (the row and the Paid moment), `payment_rows.dart` (Paid, Skip and Undo, shared by the Agenda and Today's card), `payments_total.dart` (the 30-day card), `task_sheet.dart`.
  - `app/shell/pay_task.dart` opens the expense form filled in; the reminder's Paid comes in through `journey_host.dart` as `pay:<id>`.
  - Built differently from the drawings: `docs/mockups/README.md`, "Phase 12, part 1".
- **PR B** (database version 32, ADR 0021): `core/planner/payment_matches.dart` holds the pure rules (`fitOf`, `planMatches`); `PaidExpenses` closes what is sure, gives the one question (`paymentQuestionProvider`), and `closedBy` gives the toast's words; `accept` and `undoAccept` are Yes and its Undo. `CaptureInboxEngine._savedAlready` makes `InboxView.same` ("Same payment?"), answered with `linkSame` or `keepSeparate`. The SMS reader's `_toldByReceiver` reads APY, SIP and PLI messages. Screens: `payment_question.dart`, `already_paid_sheet.dart`, `same_payment_card.dart`. `mailMayTellProvider` holds back "Not seen yet" until Gmail was read that day.
- **Don't run two `flutter test` commands at once,** nor a test and a build: they share `build/` and the plugin file, and one fails.
- **PR C** (database version 33, ADR 0021; the next is 34): `core/planner/repeat_questions.dart` (when "Repeat?" asks) and `bank_debits.dart` (where a debit from the bank shows) are pure rules. `TasksEngine` keeps the answers and the debits (`addRepeat`, `refuseRepeat`, `noteBankDebit`); `PaidExpenses.agenda` is what screens show. `CaptureInboxEngine._ingestOne` notes a debit when `parseUpcomingDebit` reads one; only ICICI's card wording is read. The question card is shared with PR B (`payment_question.dart`, shown by `payment_rows.dart`).
- **How to start a part (owner, 19 and 20 Dec 2026):** first send a short write-up of its purpose, each screen's use and what each screen carries, and what it is not, with examples. Ask the owner's choices; draw only after they agree, and draw nothing beyond those uses, and never redraw an existing screen. Then draw on the canvas; after the drawings are approved, build on a `feat/` branch and give one PR with the drawings and the code together, after the owner approves the code.
- **Part 2** (no database update, ADR 0022): `core/settings/profile_answers_setting.dart` keeps the links, job answers and the resume's Vault id as one value, and sets the icon's menu after each save. `app/shell/links_host.dart` sets it again at each start and asks for the links once. Screens: `features/profile/presentation/` (`profile_sheet`, `profile_edit_sheet`, `add_links_sheet`, `choose_resume_sheet`). `withVaultOpen` (Vault) is the gate for showing or sharing a document outside the Vault. Kotlin: `share/CopyLinks.kt`, `CopyLinkActivity.kt`. `pumpLoopdApp` marks the links as asked unless `askLinks: true`.
- **After the owner's first look:** Copy's tick is drawn (`copy_button.dart`), the sheets are as tall as their content, and Profile's top is 28f's option A, Cover (`profile_cover.dart`).
- **Next:** the owner merges part 2. Then part 3, show tickets, which waits for the owner's real messages in `private-sms/`.
- **Ticket PDFs:** the owner's four PDFs in `private-sms/` (mode 600) are read in place with pypdfium2 from the venv `private-sms/.pdfenv`, never copied. `private-sms/pdfcheck.py` checks new lines against their numbers (`/privacy-check`), as `compare.py` reads only the SMS files. Android's PDF text can differ from the Mac's: a tiny dex run with `app_process` on the phone prints `PdfRenderer` page text; remove it from `/data/local/tmp` after.
- **Canvas:** last updated as `1798393911-1a4a` (round 57). Group 25 is the Agenda (25 to 25i), group 26 is matching a payment (26 to 26e), group 27 is "Repeat?" and debits from the bank (27 to 27d), group 28 is Profile (28 to 28f). The next group is 29, below it.

## Rules that matter every time

- **Make changes on a new branch from the latest `develop`, then STOP.** No commit, push or PR until the owner says "approved", for code and docs alike. One branch and one PR per part. **Claude never merges.** Never force-push or rewrite `develop` or `production`, delete remote branches, or change branch protection.
- **After approval:** Conventional Commit ending with the Co-Authored-By line the system gives; `git push -u origin <branch>`; then the compare link from CLAUDE.md, rule 8. `gh` is not installed.
- **Every hand-over says** what changed and why, short numbered phone test steps with what the owner should see, and what was not tested. Report failures as failures.
- **Check earlier decisions before asking** (mockups README, status, proposal, this file). Simple, clear English and short messages. Explain Riverpod with an example. The owner types fast, so read for meaning. Use they/them.
- **Product:** no network (except the personal build's Gmail IMAP fetch), no AI, and nothing detected is saved silently. Spend only: no balances, income, transfers or card bill entries. Don't add scope: suggest it. Don't build on a pending decision.
- **Canvas:** https://claude.ai/artifact/LGbLMacN52Aq8mq8pi7bNa (slug `9c0af332-5133-4f4d-9d68-dc9f9434ae4b`). The owner edits it by hand: read the live files and compare with `docs/mockups/` before publishing. Publish with `publish_files`, `mode: "patch"`, `base_version`, each file as `project/<Name>.dc.html`, plus `project/canvas.json`. Groups are rows, dark on the left and light from x 3760; a light screen `dc-import`s the dark one with `theme="light"`. When committing `canvas.json`, rebuild it from HEAD with only the real changes (indent 2, no trailing newline) to keep the diff small. The canvas refuses a publish that changes lines its page saved (409): only add lines, inserting new boards after an existing one rather than at the end of a list.

## The owner's real SMS

- They are in `private-sms/` on the owner's Mac, ignored through `.git/info/exclude`. **Don't ask for them again**, don't copy them, never run `git clean -x`, and don't read the phone's SMS over adb.
- Never put their names, digits, amounts or links in git, tests, docs, the canvas or any outside service. Use made-up details.
- **Before committing, and before each push or canvas publish,** run `python3 -I private-sms/compare.py` from the repo root while the changes are **not committed yet**. Check that "added lines" is not 0. It stops on a number match: layout numbers (such as 500 from `w500`) and amounts already in the repo are accepted; a made-up number that collides is changed. Read its list of new private words. It skips PNGs, so look at new images yourself.

## Checks, builds and the phone

- **Use CI's Flutter, 3.47.9:** `~/fvm/versions/3.47.9/bin` (the Mac's default is newer).
- Before a hand-over: `dart format -l 120 --set-exit-if-changed lib test packages/command_parser packages/sms_parser`, `flutter analyze`, `dart run tool/check_architecture.dart`, the packages' `dart analyze` and `dart test`, `flutter test --exclude-tags golden`, `flutter test --tags golden` (look at changed goldens), `flutter build apk --flavor personal --profile` and `--flavor store --release`, then `tool/check_apk_permissions.sh` on the store APK with `ANDROID_HOME=~/Library/Android/sdk` (INTERNET, RECEIVE_SMS and READ_SMS must be absent).
- After `build_runner`, format the changed `.g.dart` files at width 120. Run CI in a fresh clone only when the owner asks.
- The schema is v33. Never edit earlier versions; the next change is v34, with `dart run drift_dev make-migrations`.
- **Phone:** the owner's Tecno only (its adb serial is in Claude's local memory, not here). Install the personal profile APK with `adb -s <serial> install -r`, then force-stop and launch `com.pursoth.loopd`. If adb sees no device, restart the adb server. Never uninstall or clear data. HiOS freezes Loopd about 10 s after it leaves the screen; Loopd catches up when it runs again.

## Where things are

- `docs/architecture.md` has the module map and import rules; the ADRs in `docs/adr/` hold the decisions (0007 capture and pairs, 0008 drawing and buttons, 0013 jobs, 0019 Gmail, 0020 screen time, 0021 repeating payments).
- **Parsers:** `packages/sms_parser` (bank SMS and emails) and `packages/command_parser` (the capture line: `parse.dart`, `ask.dart`, `when.dart`, `tools.dart`, with `test/fixtures.dart`).
- **Capture sheet:** `lib/features/capture/` (`capture_sheet.dart`, `domain/capture_reading.dart`, `domain/capture_answer.dart`); forms open through `lib/app/shell/open_draft.dart`.
- **Money:** `lib/core/ledger/` (the ledger engine, banks), `lib/core/capture_inbox/`, `lib/features/expenses/`, `lib/features/lending/`, `lib/features/review/`. **Travel:** `lib/core/travel/`, `lib/features/travel/`.
