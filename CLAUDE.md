# CLAUDE.md

Rules for working on this repository. Read this before doing anything.

The app is called **Loopd**. It is an Android-first, fully offline personal app built on capture, confirm, remember.

## Source of truth

| File | What it holds |
| --- | --- |
| `Personal App — Product Proposal & Phased Roadmap.md` | The approved plan: modules, architecture, the 15 phases, 0 to 14 (Phase 6, bank email alerts, added 8 Dec 2026; Phase 12 chosen again and investments removed on 26 Dec 2026; Phase 15, widgets and the floating bubble, dropped on 30 Dec 2026) |
| `proposal-status.md` | Confirmed decisions and the open points still waiting on the owner |
| `TO-DO.md` | Postponed features, and removed features that must not come back |

If a request conflicts with these files, say so and ask before acting.

## Git workflow

The owner reviews and merges everything. Claude never merges its own work.

**Approval comes before git.** From 16 Nov 2026 onward (after the `docs/cash-and-owner-answers` branch), Claude makes changes in the working tree on a new branch and then stops. It does not commit, push or open a pull request until the owner has checked the changes and said they are approved. This covers all work, code and documents alike.

1. **One branch per feature or component.** Never commit to `production` or `develop` directly.
2. **Branch from the latest `develop`**, unless the owner says otherwise.
3. **Branch names:** `feat/<name>`, `fix/<name>`, `chore/<name>`, `docs/<name>`, `test/<name>`, `refactor/<name>`, `spike/<name>`. Use short kebab-case names, for example `feat/expense-entry` or `spike/sms-receiver`.
4. **Keep each branch small.** If a phase is large, split it into several branches. Each branch should be reviewable on its own. Exception: Phase 0B goes on one branch, `spike/phase0b`, with one pull request (owner's choice, 17 Nov 2026).
5. **Commits** follow Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`).
6. **Before asking for approval:** `flutter analyze` is clean, `flutter test` passes, and the Android build succeeds. Report failures as failures.
7. **When the work is ready:** leave it uncommitted on the branch and tell the owner:
   - what changed and why,
   - how to test it on the phone, step by step,
   - what was not tested or is Not Yet Verified.
   Then wait. No commit, push or pull request yet.
8. **After the owner approves:** commit, push the branch and open a pull request into `develop`. `gh` is not installed, so give the compare link: `https://github.com/Pursoth1815/ledgerly/compare/develop...<branch>`.
9. **The owner** verifies the PR, merges it into `develop`, tests on the device and reports the results.
10. **Feedback on an open PR** is fixed on the same branch, and the fix also waits for the owner's approval before it is committed and pushed. A problem found after merge gets a new `fix/` branch.
11. **Never** force-push to `production` or `develop`, rewrite their history, delete remote branches, or change branch protection.
12. `production` only receives merges from `develop`, at release points such as the end of a phase, and only the owner does that.

## Platform targets

- **Android is the only implementation target for now.** iOS only has to compile.
- **Android 15 (API 35) is the minimum.** Set `minSdk = 35`. `targetSdk` and `compileSdk` follow the latest stable Android SDK.
- Because the minimum is Android 15, these always apply and need no fallback for older versions:
  - The sideloaded build needs "Allow restricted settings" once for SMS and usage access.
  - Exact alarms are denied by default and must be requested.
  - Ongoing notifications can be swiped away while the phone is unlocked.
- **iOS** must keep compiling, but it is never tested. Mark every iOS behaviour **Not Yet Verified** or **Coming Soon**. Never claim anything on iOS is verified.

## Product guardrails

- **No network,** with one exception. The store build ships without the internet permission. The personal build may ask for it only to fetch bank alert emails from the owner's own Gmail, read-only, over IMAP to `imap.gmail.com` (Phase 6, ADR 0019, owner, 8 Dec 2026). The same check may read BookMyShow's and District's booking emails and download each show's movie picture, once, from that app's own picture server; for an email with no picture, from either app, it may read District's public movies page once to find the poster, never sending the movie's name (Phase 12, ADR 0023, owner, 28 Dec 2026). Nothing else may use the network, and Dart gets no networking package. Speech is turned into words by the phone's own speech app (Google's, online), only after a tap on the mic; Loopd sends it nothing but the language, never card or bank details (ADR 0028, owner, 1 Jan 2027).
- **No AI services** of any kind: no cloud APIs, no proxy, no keys. Speech above is the one exception. The assistant is rule-based and never called AI in the UI.
- **Nothing detected is saved silently.** Every detected item goes to the Review Inbox for the owner to confirm. One thing is not asked about: a self transfer that is sure, by the same bank reference on both sides or by the owner's own saved UPI ID. It is never spending and stays as a line there for a week, with Undo (owner, 31 Dec 2026).
- **Money rules** go only through the ledger engine. Loopd records spending only: no bank balances, no Cash in hand, and no income, own-transfer, ATM or card bill entries (owner, 23 Nov 2026). Those SMS come to the Review Inbox to dismiss or correct. Lending is never an expense or income: of a split bill only the owner's own share is their spending, whatever the friends pay back, while the card's bill counts it whole (owner, 31 Dec 2026, replacing 20 Dec 2026). A payment marked Not my spending (for family) leaves every spending total, but its card's bill still counts it (owner, 29 Dec 2026).
- **Removed features** (listed in `TO-DO.md`) must not come back under another name. **Postponed features** stay in `TO-DO.md` until the owner schedules them.
- **Do not add scope.** Suggest ideas instead, and add them to `TO-DO.md` only if the owner agrees.

## Privacy of test data

The repository is private, but treat it as if it might become public later.

- **Never commit raw SMS**, real account numbers, card numbers, phone numbers, names or reference numbers.
- The owner's real messages are in `private-sms/` on their Mac, ignored through `.git/info/exclude`. Don't ask for them again, don't copy them anywhere else, and don't run `git clean -x`, which would delete them.
- Fixtures are scrambled before they are committed: digits replaced, names and merchants kept only where they are needed for parsing.
- Raw exports stay outside git, in a gitignored folder.

## Current stage

- The plan is at revision 3.9. The architecture was agreed on 16 Nov 2026 (proposal section 13, `docs/adr/`), Phase 0A, the project foundations, was finished on 17 Nov 2026, and Phase 0B, the native spikes, was tested on the owner's phone and merged on 17 Nov 2026. Phase 1, the design system and Today shell, was finished on 17 Nov 2026. Phase 2, expenses with UPI, Credit Card and Cash, was finished and approved on 28 Nov 2026. Phase 3, SMS capture and Review Inbox, was finished and approved on 1 Dec 2026: `proposal-status.md` lists what was built and what is Not Yet Verified. Phase 4, lending, was finished and approved on 3 Dec 2026 (#58, with fixes in #59 and #60). Two notification problems from its test are still open (`proposal-status.md`). Phase 5, Travel tickets and reminders, was finished and approved on 8 Dec 2026 (#62 to #87), after the owner's phone tests. Phase 6, bank email alerts (added 8 Dec 2026, revision 3.4, because banks are stopping SMS for small payments), was finished and approved on 10 Dec 2026 (#93 to #104). It also brought the card bills on Today and their 9:00 am reminder (part 5). Reading Gmail's notifications (ADR 0018, #94) was not reliable on the owner's phone and is removed. Instead (revision 3.5, ADR 0019), the personal build fetches new bank alert emails from the owner's Gmail over IMAP with an app password, read-only, each time Loopd opens and on Check now. The store build stays offline. Planner and every later phase moved up by one. Phase 7, Planner (Notes and Tasks), was finished and approved on 11 Dec 2026 (#107 to #110), with task reminders, Save to Loopd for shared or selected text, and a note's line to a task. Phase 8, the Document Vault and backup completion, was finished and approved on 12 Dec 2026 (#112 to #116), with sharing a file into the Vault, Share, expiry reminders and the weekly automatic backup while charging. Phase 9, Digital Wellbeing, was finished and approved on 12 Dec 2026, with screen time from Android's usage events, saved daily summaries, tapping a day, and Today's Screen time card; the week-long comparison with Android's Digital Wellbeing is still to come (`proposal-status.md`, "Phase 9"). The owner's fixes before Phase 10, two rounds of fixes with drawing rounds 37 to 42 (the card due date, the toast, the ocean spending card and more), were merged on 13 Dec 2026 (#124; `proposal-status.md`, "Fixes before Phase 10"). Phase 10, the offline assistant, was finished and approved on 19 Dec 2026 (#126 to #131 and part 3): the capture line with live chips and forms opened filled in, typed questions and summaries, a payment's day and who was paid, the + sheet as six tiles with the line at the bottom, text tools on the copied text, and examples for a line it doesn't understand. The Ask rows were removed (owner, 19 Dec 2026; `proposal-status.md`, "Phase 10"). Phase 11, the owner's picks, was finished on 20 Dec 2026: a ticket from its PDF (#135, #136), spending trends (#137, #138), dues (#140, #141), split a bill (#142, #143) and shop history (#144); budgets were removed (`proposal-status.md`, "Phase 11"). The plan moved to revision 3.8 on 26 Dec 2026: Phase 12 is the owner's new picks, in this order: 1 repeating payments in the Planner's Agenda (three PRs: A the list, amounts, repeats, Paid, Skip, Stop, Today and reminders; B matching detected payments; C "Repeat?" questions and upcoming debits), 2 a profile sheet, 3 show tickets, 4 a background test, 5 job mail alerts, dropped by the owner on 29 Dec 2026 after part 4 failed (`proposal-status.md`, "Phase 12"). Investments are removed. Phase 12 was finished and closed on 29 Dec 2026 (#145 to #152), with card refunds from the inbox and Not my spending added. Phase 13, Where did I park (#161) and Decide for me (#162), was finished on 31 Dec 2026 (the hotspot card and One photo a day are dropped); Phase 14, hardening and release, has an approved plan in seven parts and started on 30 Dec 2026 with part 1, signing (`proposal-status.md`, "Phase 14"). Phase 15, widgets and the floating bubble, was dropped on 30 Dec 2026, and Add expense is in the icon's menu instead; what is left is Phase 14's full phone check (part 6, `docs/phone-check.md`) and release 1.0 (part 7). Each part starts with its purpose, each screen's use and what it carries, agreed with the owner before drawing; nothing extra is added. Screens are designed on the canvas and approved before code. One branch and pull request per part, merged one at a time.
- **Follow `docs/architecture.md`.** Run `dart run tool/check_architecture.dart` before handing anything over; it enforces the import rules and bans unsafe key APIs.
- Do not build anything that depends on a pending decision (proposal section 19); mark it pending instead.
- The owner's phone is a Tecno Pova Curve 5G on Android 16 with HiOS 16.3. HiOS freezes Loopd about 10 s after it leaves the screen: reminders use alarm clocks, and SMS capture also reads the inbox when Loopd wakes (ADRs 0007, 0008 and 0013).
- The mockups in `docs/mockups/` are the design reference. Build screens to match them, and record any change the owner asks for in `docs/mockups/README.md` and the proposal.
- Screens that share a pattern are one widget with a mode, as in the mockups: the expense form (add or review), the category sheet (expense or Vault), the settings page (backup, task reminders or logs), and the ticket details (train or bus).
- Every phase ends with the owner's approval before the next one starts.

## Design rules from the review

- Tabs: Today, Money, Tickets (called Travel until 28 Dec 2026) and Planner (Notes and Agenda), with the mic in the middle of the bar. More (Vault, Screen time, settings) opens from Today's top row as a full page with no bar (owner, 1 Jan 2027). The Agenda holds tasks and payments (a task with an amount); its filters are Today, Later and Completed, never "Upcoming".
- Colours: one accent per module. UPI is green, Credit Card is violet and Cash is sky blue everywhere. Red for overdue and delete; orange for "needs review"; green for Save and Looks Good.
- Type: Plus Jakarta Sans, tabular figures for amounts; JetBrains Mono for PNRs and the command line.
- Detected items are never saved silently. Unclear ones get one orange Review button, not half-filled pickers. The Review Inbox shows one card at a time: slide right to save, left to delete, tap to review; Today's stack has no buttons (owner, 28 Dec 2026).
- Reminders for tasks with a time, payments, card bills, documents and tickets to book ring for a minute, also on silent, with Snooze, Stop, and Done or Paid. Trains, buses, shows, payments to confirm and the daily summary stay notifications (owner, 2 Jan 2027, ADR 0008).
- One slide to delete everywhere (Tickets, Vault, Agenda): the row is thrown to the left, with Undo and no red button.
- A credit card paid by UPI QR is a Credit Card expense. SMS senders are matched on the six-letter bank code.
- Lending has no due dates. Notes have no folders. Accounts have no archived state.
- Payment methods are UPI, Credit Card and Cash. Cash records a spend and keeps no balance.
- Ticket notifications are counted from the start and have no time setting: a train or bus 15 minutes before it leaves, a show 30 minutes before (owner, 28 Dec 2026). The one exception is a planned trip's Book by reminder, which defaults to when booking opens (train 8:00, bus 10:00) or 10 minutes before Tatkal opens (AC 9:50, Non-AC 10:50; owner, 2 Jan 2027) and can be changed. Otherwise only task and payment reminders use times the owner picks (a payment: its due day, 09:00 unless changed, or none), and quiet hours apply to tasks only.
- Mockups and the repo use made-up names and digits only.
