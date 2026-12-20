# Claude handoff

Notes for Claude between chats. There is one handoff file, this one; the old private archive was removed at the owner's request (19 Dec 2026). It is in git (owner, 12 Dec 2026), so it never holds the phone's serial, the private SMS, their file names, or any real name, digit or amount. Keep only the current state and the rules that still apply: when a phase closes, replace START HERE instead of stacking new sections on top.

## START HERE (20 Dec 2026): Phase 11, parts 1 to 3 done; part 4, split a bill, built and waiting for approval; the plan is at revision 3.7

- Phases 0 to 10 are done and merged. Phase 11 (the owner's picks, `proposal-status.md`, "Phase 11") is now five parts:
  1. **A ticket from its PDF:** done (#135, with fixes in #136). Photos wait.
  2. **Spending trends:** done (#137 drawings, #138 code). `core/ledger/spending_trends.dart` (from Money's rows, `LedgerEngine.watchSpendingTrends`); `features/expenses/presentation/trends_page.dart`: the B4 story-rings card under Money's Ocean card, and the story-cards page at `/money/trends`, over the tabs. Categories stay on Money (owner).
  3. **Dues (money you owe):** done (#140 drawings, round 48; code on `feat/dues`). The Money segment Lending is now Dues. `AccountKind.debt` with `borrow` and `pay_back` entries (database version 29) in `core/ledger/ledger_lending.dart`; lent and borrowed are set against each other per person only when read (`LendingPerson.offsetPaise`), never saved. "You owe" is pink (`owe`, `oweTint`). The person page has one list, each row opening its edit sheet. Built differently from the drawings: `docs/mockups/README.md`, "Phase 11, part 3".
  4. **Split a bill:** built on `feat/split-bill` (#142 drawings, round 49), waiting for the owner's approval. `core/ledger/ledger_split.dart` (`recordSplit`, `editSplit`): the expense is the owner's share, each friend's share a `loan` with `split_of` set to the expense (database version 30), from the same bank, Cash or card (a card loan is allowed only for a split). The whole bill is spending until paid back (owner, 20 Dec 2026, an exception to "lending is never spending" now in CLAUDE.md): `LedgerSplit._spendingEntries` adds each split bill's `splitBackPaise` and `splitLeftPaise` from Dues (repaid or offset counts as back; a write-off stays spending), and paid back comes off the bill's month. `SpendingReport.paidPaise` is the whole bill for card bills; category spending now comes from the same rows (the old SQL was removed). Create, edit, delete and Undo work on the whole operation. `features/expenses/presentation/split_sheet.dart` (its own Add someone, as lending imports expenses); the person page opens a share's bill through `onOpenSplit` from the router. Built differently from the drawings: `docs/mockups/README.md`, "Phase 11, part 4".
  5. **Shop history:** tap a shop or person you paid to see every payment to them, with this month's and this year's total.
- **Recurring payments and upcoming debits moved to Phase 12 (revision 3.7, owner, 19 Dec 2026).** They go in the section under More beside the Vault and Screen time, with Investments, never on the Money tab. Useful for rent, bills and recharges; repeats need every N days (a prepaid SIM recharge is often 81 to 84 days). The one upcoming-debit SMS seen so far is an ICICI card standing instruction for a subscription ("to be debited … due by"); the SMS reader skips it now (`_isUpcoming` in `packages/sms_parser/lib/src/parse.dart`).
- **How to start a part (owner, 19 Dec 2026):** first send a short write-up of its purpose, each screen's use and what each screen carries, and what it is not, with examples. Ask the owner's choices; draw only after they agree, and draw nothing beyond those uses. Then draw on the canvas, build after approval, one branch and PR per part.
- **Next:** the owner tests `feat/split-bill` on the phone; after approval, commit and give the link. Then part 5, shop history: write-up first.
- **Ticket PDFs:** the owner's four PDFs in `private-sms/` (mode 600) are read only through pipes from a scratchpad venv with pypdfium2, never copied. Check new lines against their numbers as well as with `compare.py`, which reads only the SMS files. Android's PDF text can differ from the Mac's: a tiny dex run with `app_process` on the phone prints `PdfRenderer` page text; remove it from `/data/local/tmp` after.
- **Canvas:** last updated as `1797694079-eb88` (round 49). Group 21 is spending trends, group 22 is Dues, group 23 is split a bill.

## Rules that matter every time

- **Make changes on a new branch from the latest `develop`, then STOP.** No commit, push or PR until the owner says "approved", for code and docs alike. One branch and one PR per part. **Claude never merges.** Never force-push or rewrite `develop` or `production`, delete remote branches, or change branch protection.
- **After approval:** Conventional Commit ending with the Co-Authored-By line the system gives; `git push -u origin <branch>`; then the compare link from CLAUDE.md, rule 8. `gh` is not installed.
- **Every hand-over says** what changed and why, short numbered phone test steps with what the owner should see, and what was not tested. Report failures as failures.
- **Check earlier decisions before asking** (mockups README, status, proposal, this file). Simple, clear English and short messages. Explain Riverpod with an example. The owner types fast, so read for meaning. Use they/them.
- **Product:** no network (except the personal build's Gmail IMAP fetch), no AI, and nothing detected is saved silently. Spend only: no balances, income, transfers or card bill entries. Don't add scope: suggest it. Don't build on a pending decision.
- **Canvas:** https://claude.ai/artifact/LGbLMacN52Aq8mq8pi7bNa (slug `9c0af332-5133-4f4d-9d68-dc9f9434ae4b`), last updated as `1797686487-dbd5` (round 47). The owner edits it by hand: read the live files and compare with `docs/mockups/` before publishing. Publish with `publish_files`, `mode: "patch"`, `base_version`, each file as `project/<Name>.dc.html`, plus `project/canvas.json`. Groups are rows, dark on the left and light from x 3760; a light screen `dc-import`s the dark one with `theme="light"`. When committing `canvas.json`, rebuild it from HEAD with only the real changes (indent 2, no trailing newline) to keep the diff small. The canvas refuses a publish that changes lines its page saved (409): only add lines, inserting new boards after an existing one rather than at the end of a list.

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
