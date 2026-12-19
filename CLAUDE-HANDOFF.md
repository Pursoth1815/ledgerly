# Claude handoff

Notes for Claude between chats. There is one handoff file, this one; the old private archive was removed at the owner's request (19 Dec 2026). It is in git (owner, 12 Dec 2026), so it never holds the phone's serial, the private SMS, their file names, or any real name, digit or amount. Keep only the current state and the rules that still apply: when a phase closes, replace START HERE instead of stacking new sections on top.

## START HERE (19 Dec 2026): Phase 11 started; the plan is at revision 3.6

- Phases 0 to 10 are done and merged; Phase 10 (the offline assistant) closed with #132 and #133.
- The owner's answers of 19 Dec 2026 are in `proposal-status.md`, "Phase 11", and the proposal's revision 3.6 table. In short:
  - **Phase 11, in this order:** 1 a ticket from its PDF or a photo (fills Add trip); 2 spending trends (month by month, categories this vs last, by weekday); 3 recurring items you add and confirm, and upcoming debits; 4 money you owe (mirror of Lent, no due dates, never spending); 5 split a bill (your share spending, friends' shares Lent); 6 shop history.
  - **Budgets are removed.** Exports as CSV or PDF and importing a bank statement are not wanted.
  - **Phase 12 is investments** (moved up from 14), with the other ideas to choose from when it starts. Hardening is Phase 13, widgets and the bubble Phase 14.
- `docs/phase11-plan` (from develop 655b528) holds these doc changes and More's "Export logs" label (Phase 13 now). Uncommitted until the owner approves.
- **Part 1, round 45 APPROVED** (19 Dec 2026) and committed on `docs/draw-ticket-pdf`: T10 to T12, the trip sheet's `pdf` mode. Owner: show a bus's operator and boarding point (two new bus fields); a train's berth is LB, MB, UB, SL or SU and the seat no. is the number ("S7/80/UPPER" is coach S7, seat 80, berth UB). The SMS reader and saved tickets put the number in Berth today: check with the owner before moving them. The owner's ticket PDFs are in `private-sms/` (mode 600); read them with pypdfium2 from a scratchpad venv, never copy them, and check new lines against their numbers too, since `compare.py` reads only the SMS files. Android 15's `PdfRenderer` has page text (API 35), so no library. Photos wait (owner). After approval: the reader in `packages/sms_parser` next to `ticket.dart`, a Kotlin page-text call through pigeon, and the sheet's PDF mode.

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
