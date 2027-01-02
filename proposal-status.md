# Personal App: proposal status

As of 2026-12-31. Stage reached: revision 3.9 of the proposal (Phase 15, widgets and the floating bubble, dropped, 30 Dec 2026). **Phase 0A, the project foundations, is done** (approved and tested on the owner's phone on 17 Nov 2026). **Phase 0B, the native spikes, is done** (tested on the owner's phone and merged on 17 Nov 2026). **Phase 1, the design system and Today shell, is done** (three parts, merged 17 Nov 2026). **Phase 2, expenses with UPI, Credit Card and Cash, is done** (PRs #29 to #43, approved by the owner on 28 Nov 2026). **Phase 3, SMS capture and Review Inbox, is done** (PRs #44 to #57, approved by the owner on 1 Dec 2026); see "Phase 3" at the end. **Phase 4, lending, is done** (#58, with fixes in #59 and #60, approved by the owner on 3 Dec 2026); see "Phase 4" at the end. **Phase 5, Travel tickets and reminders, is done** (#62 to #87, approved by the owner on 8 Dec 2026 after their phone tests); see "Phase 5" at the end. **Phase 6, bank email alerts, is done** (#93 to #104, with the card bills on Today; approved by the owner on 10 Dec 2026); see "Phase 6" at the end. **Phase 7, Planner (Notes and Tasks), is done** (#107 to #110, approved by the owner on 11 Dec 2026); see "Phase 7" at the end. **Phase 8, the Document Vault and backup completion, is done** (#112 to #116, approved by the owner on 12 Dec 2026); see "Phase 8" at the end. **Phase 9, Digital Wellbeing, is done** (approved by the owner on 12 Dec 2026; the week-long comparison with Android's Digital Wellbeing is still to come); see "Phase 9" at the end. **The owner's fixes before Phase 10 are merged** (#124, 13 Dec 2026); see "Fixes before Phase 10" at the end. **Phase 10, the offline assistant, is done** (#126 to #131 and part 3, approved by the owner on 19 Dec 2026); see "Phase 10" at the end. **Phase 11, the owner's picks, is done** (#135 to #144, 20 Dec 2026); see "Phase 11". **Phase 12, the owner's new picks, is done** (#145 to #152, closed by the owner on 29 Dec 2026), with the plan at revision 3.8: investments are removed, later ideas are Phase 13, hardening 14 and widgets 15; see "Phase 12". **Phase 14, hardening and release, is next**: its plan is approved; see "Phase 14" at the end.

- Full proposal: `Personal App — Product Proposal & Phased Roadmap.md` in this repository, mirrored in the Claude Doc at https://claude.ai/artifact/5E9r7cyk2nPgheaf7iyGmj (the repository file is at revision 3.3; the Claude Doc is still at revision 3.1 and is synced only if the owner asks).
- Mockups and the review record: `docs/mockups/README.md`; canvas at https://claude.ai/artifact/LGbLMacN52Aq8mq8pi7bNa
- Postponed features: `TO-DO.md`.

## Confirmed decisions (from the user's final instructions, 2026-11-13)

- Concept: capture, confirm, remember. Home screen is Today. Android-first, fully offline. Name: Loopd (chosen 16 Nov 2026).
- Core modules: Today, Expenses, Lending, Travel tickets, Notes, Tasks, Document Vault, Digital Wellbeing, offline assistant. Notes, Tasks and Vault are core, not deferred.
- Expenses: record only, never initiate payments. Three payment methods in the UI: UPI (then which bank account), Credit Card (then which bank's card) and Cash. Cash was added on 16 Nov 2026; before that there were exactly two. Multiple accounts and cards, nicknames, last four digits, a default each, per-account and per-card tracking, manual correction.
- Lending: money lent is a transfer out, not an expense; a repayment is a transfer in, not income. No interest calculations.
- SMS detection (Android): every detected transaction becomes a card to confirm. Nothing is saved without confirmation. Review Inbox holds unconfirmed items. Play approval is not assumed; personal/sideloaded build is primary; paste or share of message text is the alternative. No iOS SMS detection. No paid parsing services.
- Travel: manual entry plus SMS detection; no paid booking APIs, no PNR scraping. One journey notification, counted from departure (owner, 12 Dec 2026; from 7 Dec 2026 also a reminder with a countdown 2 hours before, and until then four stages at 24 hours, 12 hours, 3 hours and 15 minutes): the ticket notification 15 minutes before, which shows on the lock screen, stays until Done, and is never cleared by the clock.
- Digital Wellbeing replaces the Parser Health and Reminder Health screens. Android priority; no promise on iOS.
- Assistant: strictly offline and rule-based. No AI service of any kind. Never present rules as AI.
- Home-screen widgets are postponed and the floating bubble is removed (owner, 30 Dec 2026; until then both were the final phase). Multi-device sync is postponed in TO-DO.md.
- iOS: keep the build compiling; mark unverified features Coming Soon or Not Yet Verified; never claim iOS verification.

## Decisions from the design review (2026-11-14 to 16)

- Minimum Android 15 (API 35).
- Tabs: Today, Money, Tickets (Travel until 28 Dec 2026), Planner (Notes and Tasks), More (Vault, Screen time, settings). Today header has Wellbeing and a theme switch.
- Review cards: stacked on Today, opening the Review Inbox; red delete with Undo; unclear items get one orange Review button.
- A credit card paid by UPI QR is a Credit Card expense. SMS senders are matched on the six-letter bank code.
- Add expense and transaction details are one shared form with a single green Save button.
- Accounts: no archived state; added from a sheet with a searchable bank list. A family-shared card counts as the owner's spending.
- Lending: no due dates or overdue state.
- Travel: a trip list with All, Train and Bus tabs; train and bus ticket details match the IRCTC and TNSTC SMS.
- Notes: colour cards, no folders, tap for Pin, Edit and Delete. Tasks: Today shows only overdue and today. Add sheets for both.
- Settings screens: Backup & restore, Task reminders (snooze, morning summary, quiet hours), Export logs. About screen postponed.
- Default categories (owner, 8 Dec 2026): Fun is now Movies (film icon), and Insurance and Investments are new defaults, fourteen in all. A default category's name cannot be changed, only its colour and icon; only categories the owner added can be renamed. Misc is always last. Tested on the owner's phone and approved on 8 Dec 2026 (`feat/default-categories`).

## Answers from the owner (2026-11-16)

- Capture sheet: stays on every tab (option a). Confirmed on 17 Nov 2026 after trying the Phase 1 sheet on the phone.
- Phone: Tecno Pova Curve 5G on Android 16, HiOS 16.3 (confirmed 17 Nov 2026). The minimum stays Android 15.
- Spend only (owner, 23 Nov 2026): Loopd records spending only. It keeps no bank balances and no Cash in hand, and does not record income, own transfers, ATM withdrawals or card bill payments. Cash is a payment method for recording spends. Other bank SMS come to the Review Inbox, where you dismiss them or correct them into an expense. Debit-card, net-banking and auto-debit messages go to the Review Inbox under their bank account.
- On-device AI text features (ML Kit GenAI): not built. Listed as removed.
- Reminder times: travel stages follow the departure time, with no clock times and no travel setting. Only task reminders use times the owner picks: the lead, the snooze, the daily summary of overdue and today's tasks, and quiet hours. Payment cards, travel stages and other alerts follow their own rules; quiet hours apply to tasks only.
- Time: no limit. The day estimates size the work and are not a schedule.
- Ticket notification (17 Nov 2026): posted once. It cannot be swiped away on the lock screen and survives Clear all; if it is swiped away while the phone is unlocked, it stays gone (asked again and kept on 7 Dec 2026: Android 15 and 16 let any notification be swiped while unlocked). Re-posting it after a swipe was tried in Phase 0B and dropped: HiOS freezes Loopd about 10 s after it leaves the screen, and a frozen app is not told about the swipe.
- SMS capture (17 Nov 2026): the SMS receiver is the fast path. Each time Loopd runs, it also reads the inbox for any messages it missed, because HiOS hides new-SMS signals from a frozen Loopd (ADR 0007).
- Screen time (17 Nov 2026): counted from apps' foreground events, which matched Digital Wellbeing to within a few minutes for the top apps. Android's daily `totalTimeVisible` was off by up to 2.5 times, so it is not used. App names need a launcher `<queries>` entry in the manifest (Phase 9). The home screen is left out of the totals.
- Phase 2 decisions (17 Nov 2026): debit-card, net-banking and auto-debit payments count as UPI (only UPI, Credit Card and Cash exist); refunds are reported in the purchase month, with no cash-flow switch (owner, 18 Nov 2026, replacing the switch chosen on 17 Nov); the last three backups are kept; every restore asks for the passphrase; a forgotten passphrase can be reset on this phone after a fingerprint, face or PIN check; the passphrase is at least 12 characters.
- Phase 3 decisions (21 Nov 2026): a card bill or own transfer pairs its two SMS when they arrive within ±3 days of each other; the original SMS text is deleted once you confirm the transaction, and only the details read from it are kept.
- Your name (30 Nov 2026): Loopd asks for your real name on the first open, over the lock screen's rising icons, and Today greets you with it. A payment SMS that shares at least one word of it is shown as "Self transfer?". It is never saved with one tap, and only you can confirm it. Change it in More. Self transfers are in their own section above the banks in the Review Inbox.
- Where the money went (30 Nov 2026; changed 3 Dec 2026): when a bank's SMS names only you, or says card bill but not which card, Yes works at once. You used to pick one of your saved banks or cards first, but the pick was never saved, so it was removed (owner, 3 Dec 2026). "I lent it" keeps a self transfer question in the inbox as Lent, never as spending, until Lending (Phase 4).
- Today header (30 Nov 2026): "Hi", a waving hand and your name are the large title, with a smaller "Today", the month and this week below it. The hand is the title's colour, so it is white in dark mode. Today's date is in the logo's blue, and no day can be tapped. It moves to the new day at midnight and when Loopd is opened again.
- Payment notifications (30 Nov 2026): a big circle and no coloured background. Orange ! needs Review, and a new shop's category is picked in Loopd, with no picker in the notification. Green ✓ is for a shop whose category is known, with Looks Good (one tap, no message after), Review and Delete. Money in, ATM cash, and sure self transfers and card bills also notify, with Dismiss and Review. On an unlocked phone, the details and buttons work even with App lock on; Review asks for the lock. The lock screen shows the amount and shop, with a smaller circle. Android's permission is asked once, when SMS detection is on. Right after Allow is tapped on that question, Loopd explains once that the phone may keep notifications off the lock screen (HiOS does), and can open the phone's settings. It does not ask someone who had already allowed them. Opening and unlocking Loopd clears its payment notifications; the payments still wait in the inbox. Misc never counts as a known category.
- Logo (30 Nov 2026): one line that loops into a handwritten l and ends in a green dot, on a blue tile. It is on the name screen, the Android app icon and Android's opening screen.
- Part 8 decisions (23 Nov 2026): Accounts and cards is an animated wallet (screens A1 to A12): a soft periwinkle banner, credit cards with soft circles, bank accounts with a dot grid. Each credit card has an optional bill due day, with one reminder at 9:00 am on the due date every month, built in Phase 5. Delete is a labelled red button at the end of an edit form. Email is not used, because Loopd has no internet permission. (Changed on 8 Dec 2026: Phase 6 reads bank alert emails, first from the mail app's notification, then, in revision 3.5, fetched from Gmail by the personal build.)
- Reminder alarms (17 Nov 2026): task reminders, travel stages and the final ticket use alarm-clock alarms (`setAlarmClock`). In Phase 0B they were the only kind that HiOS let through on time while Loopd was frozen; exact and normal alarms were held back until Loopd woke. Android shows the ⏰ icon and lists Loopd's next reminder as the next alarm.
- Workflow: once coding starts, Claude does not commit, push or open a pull request until the owner has checked the changes and approved them (see CLAUDE.md).

## Architecture decisions (2026-11-16)

Approved by the owner. Details in section 13 of the proposal, `docs/architecture.md` and `docs/adr/`.

- Feature-first folders with layers only where needed; one public file per feature; cross-module writes through core engines; imports checked in CI.
- Riverpod 3 with code generation; go_router with a five-tab shell; no interface-plus-implementation pairs.
- Drift on SQLCipher (the build bundled by the `sqlite3` package); one schema, a DAO per owner; one writer at a time.
- Double-entry ledger: signed postings in paise, stored payment method, refunds linked to originals (both reporting modes), many-SMS-to-one-transaction sources, edit history and undo.
- Keys: Android Keystore through Tink's `AndroidKeystore` helper; `AndroidKeysetManager` is not used; Tink streaming encryption for files, with 256 KiB segments; Argon2id (Bouncy Castle) for the backup passphrase, at m = 128 MiB, t = 4, p = 1 (both chosen 17 Nov 2026 from the Phase 0B results). Pinned: tink-android 1.24.0, bcprov-jdk18on 1.86.
- Kotlin in the app's own Android project, with one Pigeon interface; own Kotlin alarms and notifications; a headless background engine started by WorkManager.
- Backup: an index file plus encrypted parts, resumable, read back before it counts, never overwriting the last good backup.
- The encryption design counts as verified only after the Phase 0B tests and benchmarks on the owner's phone. Done on 17 Nov 2026: the Keystore stress test with a restart, the streaming benchmark and the Argon2id tuning all passed (ADR 0009). The Keystore test while the phone is locked also passed (ADR 0013).

## Plan in brief

- Architecture: as above. Event-driven background work only, no backend, no internet permission. Shared screens are one widget with a mode.
- Roadmap in focused days of about 6 hours: P0 architecture, foundations and spikes 9 (0A 4, 0B 5); P1 design system and shell 8; P2 expenses with cash 12; P3 SMS capture and Review Inbox 10 (day 39); P4 lending 6; P5 travel and reminders 11; P6 bank email alerts about 8 (sized again after its spike); P7 Planner 9; P8 vault and backup 7; P9 wellbeing 6; P10 offline assistant 5 (core complete, day 91); P11 optional enhancements 6; P12 hardening and release 7 (v1.0 Android, day 104); P13 widgets and floating bubble 7 (day 111); P14 investments, not sized. Sizes only, not deadlines.

## Open points awaiting the user

1. Decided on 18 Dec 2026: the text tools in section 10 are commands typed in the capture line, working on the copied text (drawing round 43).
2. Decided on 1 Dec 2026: a loan and a repayment show the bank or Cash, only as a label. Loopd never tracks or works out a bank balance.
3. Decided on 29 Dec 2026: exact alarms, the iOS compile check, the store build's own app id, and what happens if the Keystore fails (see "Phase 14").
4. How the personal build is installed (found in Phase 0B, 17 Nov 2026): Google Play Protect blocks installing it from a file (Files app, browser, messaging app) because it asks for SMS permissions. In India this is Google's anti-fraud rule for sideloaded apps. Installing from the Mac over USB (`adb`) works. Options: install and update over USB, or turn Play Protect scanning off while installing.

## Next steps

Phase 0B was tested on the owner's phone (Android 16, HiOS 16.3) on 17 Nov 2026. The results are in ADRs 0007, 0008, 0009, 0011 and 0013. It goes on one branch, `spike/phase0b`, and one pull request (owner's choice, 17 Nov 2026). Not working yet: the ticket coming back after a restart, which is revisited in Phase 5. Open point 4 (how the personal build is installed) waits on the owner. Phase 0B was approved and merged on 17 Nov 2026.

Phase 1 is built in three parts, each on its own branch and pull request, merged one at a time (owner's choice, 17 Nov 2026): design tokens and themes; shared components with a gallery; then the five-tab shell, Today, More and the capture sheet shell.

Phase 1 was finished on 17 Nov 2026 (PRs #26, #27, #28). Phase 2 is built in seven parts, each on its own branch and pull request, merged one at a time: the ledger engine; accounts and cards with Cash in hand; the expense form with editing and undo; categories; the Money tab with totals and refunds (its screen is designed on the canvas first); encrypted backup and restore; app lock and app-switcher privacy.

Parts 1 to 7 were merged by 21 Nov 2026 (PRs #29 to #38). Before Phase 2 closes, an eighth part builds what is left, to the approved mockups (owner, 23 Nov 2026): Today's Spending and Backup cards; the Accounts and cards wallet with bill due dates; adding and editing refunds; and removing Cash in hand and Update cash. Part 8 was merged on 24 Nov 2026 (PRs #40 and #41), with the closing docs in #39.

The fixes found while closing Phase 2 were merged as #42 and #43, and the owner approved Phase 2 on 28 Nov 2026.

## Phase 3: done (1 Dec 2026)

The owner approved closing Phase 3 on 1 Dec 2026.

**Merged**

| PR | What |
| --- | --- |
| #44 | SMS setup, the first import, the SMS parser, and the Review Inbox by bank and by shop |
| #45 | Self transfers and card bills, Lent, "Not a payment", the owner's name, the logo, and Today's header |
| #46, #47 | The mockup canvas arranged by feature; CI gets the SMS parser's packages and runs its tests |
| #48 | Payment notifications, and what a shop's category remembers |
| #49 | Opening and unlocking Loopd clears its payment notifications; refunds that have already happened are read as money in; the lock screen is explained only after Allow is tapped in Loopd |
| #50 | The Phase 2 completion and Phase 3 progress updates |
| #51 | A card bill "paid via Kiwi" is never spending, for any bank, and matching messages about one bill show as one (ADR 0007) |
| #52 | Who sent money in, or "From Unknown"; more card digits; shops after a code such as `RSP*`; APY left out |
| #53 | The design for pasting or sharing a bank message |
| #54 | Pasting or sharing a bank message |
| #55 | Bank accounts with 3 digits, with an optional example SMS |
| #56 | The name after "towards mandate for" is read (ADR 0007) |
| #57 | ICICI's paid standing instructions are spending, and debits still to come are skipped (ADR 0007). Showing upcoming debits is Phase 11 |

**How the last parts ended**

1. **SMS formats**: built and merged (#51, #52, #56 and #57). Every fixture uses made-up names, numbers and amounts, so a tool to export scrambled messages was not needed or built.
   - The owner saw the mandate name on its real SMS (#56, in the 95% check), and tested both ICICI messages by pasting them (#57). For that ICICI payment, only the "successfully processed" SMS came, so it is not counted twice.
   - Money in shows the sender only where the SMS names them. Otherwise it shows "From Unknown" (owner).
   - Card digits in brackets, and written like `4xxx####`, are read. Missing digits are never filled in. A shop after a code such as `RSP*` is read.
   - APY is left out completely (owner). Changed on 12 Dec 2026 (owner): the pension's contribution message is read again, as an auto-debit with the Investments category; a bank's own APY debit stays ignored.
   - *Suggested, not confirmed by the owner, and not built:* ignore SIP and PLI confirmations until investments (removed on 26 Dec 2026; matching them to a repeating payment is Phase 12, part 1, PR B), but not the bank's own debit; and ask "loan or expense?" when a payee's name looks like a person's.
2. **Paste or share a bank message** into Loopd: built and merged (#53 and #54). The owner has not reported each test step, and sharing from a real app is Not Yet Verified. See round 15 in `docs/mockups/README.md`.
3. **Bank accounts with 3 digits** (owner, 1 Dec 2026): built and merged (#55). **The owner tested it on the phone and said all the steps work (1 Dec 2026).** See ADR 0007 and round 16 in `docs/mockups/README.md`.
4. **The 95% check: done, and the target is reached (1 Dec 2026).** The owner checked 161 transaction messages from 1 to 30 November on their phone, and shared only totals. First run: 156 complete, 2 wrong, 3 missed, 2 extra, 1 risky (96.8%). After the fix in #56: 157 complete, 1 wrong, 3 missed, 2 extra, 0 risky (97.5%). It used the same messages, so it is not a fresh test. Both scores are from before #57, and scores are never rounded up. The check was a temporary tool, never committed and now removed.
5. **The owner's approval** to close Phase 3: given on 1 Dec 2026.

**Not Yet Verified**

- New real SMS in the Kiwi, sender name, card digit, `RSP*` and APY formats, and their notifications.
- The ICICI paid standing instruction and account debits, arriving as real SMS.
- Sharing from a real app, including while Loopd is locked.
- Every notification button with real SMS, the lock screen with sensitive content hidden, the lock screen explanation (N6) on a new install, a real refund SMS, and the integration test.
- Everything on iOS.

**Not decided by the owner**

- Whether to try closing Loopd's own process after it leaves the screen, so that HiOS does not freeze it and make notifications late (ADR 0007). It is not built. It could lose a half-typed form, make App lock ask every time, or stop a backup. The suggestion is a separate branch that closes it only when SMS detection is on, nothing is open or running, and App lock is off or set to Now.
- Whether to remove the eight old images in `test/app/shell/failures/`.
- Whether to have a list of ignored messages, and whether to remove the Loopd Spikes icon.

**Known problems**

- Items already in the inbox or Money keep their old reading after a parser fix, so wrong entries are removed by hand.
- HiOS can make notifications late.
- The tab bar is 16 px too wide on a 320 px screen with 1.5x text, and the Add account card preview is 17 px too wide.
- Why a refund was announced together with a later payment on 30 Nov 2026 is likely, but not proven (ADR 0007).

## Phase 4: done (approved by the owner on 3 Dec 2026)

The owner approved the screens on 1 Dec 2026 (round 17 in `docs/mockups/README.md`), with L4 redesigned. They asked for simple code, and for one final pull request with the Phase 3 closing documents, the design and all the code, instead of one for each part.

- **The bank is only a label** (owner). Each loan shows which bank the money went from, and each repayment which bank got it, or Cash. The only amount worked out is what each person still owes. Lending never changes spending totals.
- **Built:** the loan rules and saved data (schema v14, ADR 0006); the Lending segment, a person's page, the lend and received sheet, write-off and the statement; the Review Inbox cards (ADR 0007); Today's card; and Lent on the + sheet.
- **Contacts and sharing:** Android's contact picker gives only the name of the contact picked, with no contacts permission. The statement opens Android's share screen, has no bank details or notes, and Loopd sends nothing itself.

**Tested by the owner** (2 Dec 2026): the phone steps for lending, including the contact picker, sharing a statement, a write-off and its Undo, on their own data upgraded to schema v14. They said "all good", without a result for each step.

**Fixes after the test, merged in #59 (2 Dec 2026)**

- Accounts and cards: Add account or card is a floating + at the bottom right. It rises from the bottom once the cards have dealt in, with 30 px of space below it and 15 px on its right. The top edge of the cards stays rounded while they scroll (round 18 in `docs/mockups/README.md`).
- The bank list has HDFC Bank once. "HDFC Bank Credit Cards" had the same SMS code and did nothing of its own. A card saved with it keeps its name and colour.
- Gifts is no longer a default category. It is removed on start if no expense or refund uses it, and otherwise stays as the owner's own (ADR 0006).
- A NEFT between the owner's own banks: ICICI's `InfoBIL*NEFT` (and IMPS, RTGS or INFT) is money out, not a card bill, and "Acc" is read like "Acct". The two messages now show as one "Self transfer?" (ADR 0007). Self transfers are not recorded, and the owner dismisses or deletes a wrong one by hand (owner, 2 Dec 2026).
- With two payment notifications, answering one no longer removes the other (ADR 0008).

**Asked for after the test, merged in #60 and tested on the phone (3 Dec 2026)**

- "Is this you?" notifications have **Yes, self transfer** before Review. It does what the app's Yes does, without a bank pick and without opening Loopd. Other questions keep Review alone (round 19 in `docs/mockups/README.md`, ADR 0008).
- **No bank or card pick before Yes** (owner, 3 Dec 2026; built after #60, waiting for the owner's test): in Loopd too, Yes on "Is this you?" and on an unclear card bill works at once, because the pick was never saved. The sheet keeps No, a payment and No, I lent it. Adding a bank or card from that sheet is gone with it (round 20 in `docs/mockups/README.md`).

**Problems from the owner's test** (the first is fixed; the other two are open)

- **Notifications missed while Loopd is closed.** The first SMS starts Loopd and is announced; the next ones were not. The likely cause is that HiOS freezes Loopd once it has started, and a frozen Loopd never receives the SMS (ADR 0007). It is not proven for these messages. **Fixed in #60 and tested on the phone (3 Dec 2026):** Loopd closes its own process about 1 s after background work, but only when no Loopd screen was opened since it started (ADR 0013, idle exit). In the test, three SMS and one notification button started Loopd, and it closed itself each time, 2 to 4 s later. HiOS never froze it.
- **A debit SMS that names the owner's other saved account** is "Pick a category" until the credit SMS comes. The owner wants it shown as a self transfer straight away.
- **Tapping a notification** opened the expense form, although Today then showed the right self transfer. Loopd most likely opens the item before it reads the new SMS. Not reproduced yet.

**Not Yet Verified**

- Money back? and Lent or expense? with real SMS, and Review from their notifications.
- The #59 notification fix with real notifications, including how HiOS shows the last one left in a group, and a new NEFT read from real SMS.
- Everything on iOS. The contact picker and sharing a statement are Coming Soon there.

**Known problems**

- With 1.3x text, the Expenses tab's Spent from cards are 8 px too short. This was there before Lending and is not changed.
- A person can't be renamed, and a loan or repayment can't move to another person: delete it and add it again.

## Phase 5: done (approved by the owner on 8 Dec 2026)

The owner approved the Travel screens (T1 to T8) on 3 Dec 2026, and T9 (Book by) later. The code was built in small parts, each on its own branch and pull request.

**Merged**

| PR | What |
| --- | --- |
| #62 | The Travel screens (docs) |
| #63, #70 | Trips, the Travel list with All, Train and Bus, and planned trips |
| #74 | Ticket pages, Show ticket, ticket files (encrypted, ADR 0010) and sharing a ticket into Loopd |
| #75 | The design of the two journey notifications (docs) |
| #77 | Reading IRCTC and TNSTC ticket SMS |
| #78 | The two journey notifications: a reminder with a countdown 2 hours before, then the ticket 15 minutes before, with Show ticket and Done; put back after a restart; the exact-alarm ask (T7) |
| #81 | Show ticket readable in HiOS dark mode |
| #82 | Swipe to delete upcoming tickets |
| #84 | Ticket SMS checked in the Review Inbox before saving (T4, T5); the TNSTC travel-day SMS updates the saved ticket |
| #86 | A planned trip's Book by reminder (T9); chart status, boarding station, bus number, platform and Call conductor on the ticket page and the bus reminder; button words drawn so HiOS can't hide them |
| #87 | Today's Trips this week card, with the Backup nudge now last on Today; ticket files in backups |

**Tested by the owner on their phone** (8 Dec 2026, "all phone tests passed"): the reminders came on time while HiOS froze Loopd; the ticket came back after a restart; Call conductor with a real TNSTC travel-day SMS; a backup and restore kept the ticket PDF; and Trips this week on Today.

**On hold or later**

- **The card bill reminder** (9:00 am on each card's due day) was on hold, and is now Phase 6, part 5 (owner, 8 Dec 2026). The owner approved its screens on 8 Dec 2026 (round 29 in `docs/mockups/README.md`): a Due badge on each card in the wallet (A1), the 9:00 am notification on the due day (A8), and the bill on Today from 1 day before the due date until it is paid (B1 to B6). The bill is that card's expenses from the last due date to the day before this one, worked out for Today only. A card-side payment SMS or email marks it paid; paying more becomes a card bill adjustment spend under Bills, only after the owner confirms it. Built in three branches; see Part 5 below.
- Pasted ticket SMS came on 9 Dec 2026 (`fix/bus-ticket-sms`, below). Notifications for ticket SMS come later (`docs/mockups/README.md`, Travel part 4b).

**Fix after Phase 5 (9 Dec 2026, `fix/bus-ticket-sms`, approved by the owner on 9 Dec 2026):** a pasted TNSTC booking SMS was not read as a bus ticket. Now TNSTC's booking SMS ("PNR NO.", places, Journey Date, Time, Seat No., Class) is read, by SMS or pasted in the paste sheet, and waits in the Review Inbox as a bus ticket. The bus form asks only for the seat and the **PNR** (was "Ticket ref"); Operator and Route are gone, because the journey-day SMS brings the route, bus number and conductor's phone, joined by the PNR to the saved ticket, or to the booking still waiting in the Review Inbox. See "Changed 9 Dec 2026" in `docs/mockups/README.md`. **Tested by the owner on their phone:** pasting the booking SMS and checking it in Review work. **Results to come:** the journey-day SMS adding the conductor's phone and bus number to the ticket.

**Not Yet Verified**

- The journey notifications on one other phone brand (proposal Phase 5 test plan).
- Ticket SMS from other wording: only three real ticket SMS were seen (one IRCTC, a TNSTC journey-day SMS and a pasted TNSTC booking, 9 Dec 2026). The booking SMS's sender code is not known, so a booking that comes by SMS rather than pasted is Not Yet Verified.
- A backup made before 8 Dec 2026 has no ticket files: after restoring it, a ticket says its file is not on this phone.
- Everything on iOS. Reminders are Not Yet Verified there, and sharing into Loopd is Coming Soon.

**Still open**

- Exact alarms in the personal build (decided on 29 Dec 2026: stays as it is): Loopd asks for the permission (T7); without it, reminders come 10 minutes earlier.
- The two notification problems from Phase 4's test (see "Phase 4").

## Phase 6: done (approved by the owner on 10 Dec 2026)

Bank email alerts, added by the owner on 8 Dec 2026. Merged as #93 to #104. What is still to come from the owner's phone tests is listed under **Still open** at the end of this section.

**Why.** Banks are stopping SMS for small payments. The owner reported an RBI change: no SMS below ₹500, already at some banks and at others from January 2027. This was not checked against the RBI's own text. The banks still send an email for each payment.

**Decided (owner, 8 Dec 2026)**

- Loopd reads the notification the mail app shows for a bank alert email, on the phone and with no internet. The owner's plan with Firebase, Gmail and Outlook APIs and a cloud server was not used: Loopd has no internet permission, and it would put a key to the whole mailbox on a server.
- Reading notifications is allowed for bank alert emails only, in the personal build only. SMS are never read that way (proposal section 12, `TO-DO.md`).
- Each bank account and credit card gets an optional alert email.
- This is Phase 6, the phase after Travel. Planner and every later phase moved up by one.
- **A proof of concept in Loopd Spikes comes first.** The rest of the phase is built only if it passes; if it fails, the choice returns to the owner.

**Spike (8 Dec 2026, on the owner's phone; ADR 0018):** branch `spike/mail-notifications`, buttons 19 to 24 in Loopd Spikes.

- Passed: Gmail's notification holds the whole YES Bank alert email (amount, card ending, shop, time), for a forwarded alert and one sent by the bank; the address it went to is in the notification; 15 at once were each read; the reader reconnects after a restart, and when Loopd opens it reconnects and reads the emails still in the tray.
- Failed: catching an email while Loopd is in the background. HiOS freezes Loopd about 5 s after it leaves the screen, even with battery Unrestricted or Loopd locked in Recent apps. The emails were held and arrived when Loopd opened (up to 197 s late).
- Found: a connected reader keeps Loopd running, and a frozen Loopd misses SMS (ADR 0007). The spike's reader was turned off after the test so live SMS work as before.
- **Owner's decision (8 Dec 2026): cards when Loopd opens.** No live notification for an email; payments of ₹500 and more still get one from their SMS. Rejected: an alarm every 30 minutes (a ⏰ icon all the time) and battery Unrestricted (it doesn't stop the freeze).

**Changed (owner, 8 Dec 2026; revision 3.5, ADR 0019): Loopd fetches bank emails from Gmail.**

- Why: in the owner's phone test of part 2, an email became a card with the phone unlocked, but not with the phone locked, and not when Gmail had another account open: Gmail showed no notification. HiOS kills Gmail when it is swiped from Recent apps. Turning off "Manage app if unused" and pinning Gmail helped only some of the time.
- The notification reader, its setup sheet (E1 to E5), the Bank emails switch and the spike listener are removed (`chore/remove-mail-notifications`). The email parsing (parts 3 and 4), schema 21's `email` source and the alert emails stay.
- Sign-in: a **Gmail app password** for each alert email (owner's choice). It needs 2-Step Verification. Kept encrypted on the phone with a Keystore key, never in a backup or a log. OAuth was not chosen: an unverified app's Gmail sign-in expires every 7 days.
- When: **each time Loopd opens or comes back, and on Check now** (owner's choice). Nothing in the background. Changed on 13 Dec 2026 (owner): only when Loopd starts, by pulling Today down, and on Check now.
- What: **only emails that arrive after the mailbox is connected** (owner's choice: fetching older ones could bring payments already caught by SMS). Only mail from the banks' alert addresses, opened read-only (never marked read, moved or deleted).
- The personal build asks for the internet permission and connects only to `imap.gmail.com`. The store build stays offline. `CLAUDE.md`'s guardrail was changed to say so.

**Still needed from the owner:** alert emails from Indian Bank and Federal Bank once they start sending them, kept only in `private-sms/`.

**Designed (round 28, approved by the owner on 8 Dec 2026, #91):** the bank email setup sheet (E1 to E5), the alert email picker (E6), a Bank emails switch on More, and an Alert email row on the account and card sheets.

**The build, in five parts, each its own pull request (8 Dec 2026; part 5 added the same day):**

| Part | What | State |
| --- | --- | --- |
| 1 · `feat/alert-email` | The optional alert email on each bank account and card (schema 20), the E6 picker, the row on Add and Details, in the personal build only | Done (#93) |
| 2 · `feat/bank-email-reader` | The notification reader: setup (E1 to E5), the Bank emails switch, reading the tray when Loopd opens | Merged (#94), then removed on 8 Dec 2026 (`chore/remove-mail-notifications`, #96): not reliable in the owner's phone test (ADR 0019) |
| 3 · `feat/bank-email-templates` | Reading each bank's alert email, and one card when the SMS and the email describe the same payment | Built with part 4, approved by the owner on 8 Dec 2026 |
| 4 · `feat/bank-email-templates` | Paste or share an email's text, as the fallback | Built with part 3 (same branch: it is the same reader), approved by the owner on 8 Dec 2026 |
| 6 · `feat/bank-email-imap` | Fetching bank emails from Gmail (ADR 0019): the Bank emails row on More, the mailboxes sheet, connecting with an app password and its errors (round 30), the fetch when Loopd opens and on Check now, and the internet permission in the personal build only | Done (#99). The owner's phone test passed on 9 Dec 2026: a Kiwi card email with no SMS came in when Loopd opened |
| 5 | Card bills: the Due badge (A1), the 9:00 am due-day notification (A8) and the bill on Today (B1 to B6), from round 29. Three branches: `feat/card-bill-due` (the bill, A1, A8), `feat/card-bill-today` (B1 to B4), `feat/card-bill-adjust` (B5, B6) | Done: `feat/card-bill-due` (#100), `feat/card-bill-today` (#102), `feat/card-bill-adjust` (#103). Phone tests still to come, below |

**Part 2, as built (8 Dec 2026; removed the same day, ADR 0019):**

- Android: `BankMailReader`, a notification listener in the personal build only. It reads nothing by itself: while Loopd is on screen a mail notification only tells Loopd to read the tray. When Loopd leaves the screen it lets go of the reader (`requestUnbind`), and when Android connects it with no Loopd screen open (after a restart) it lets go at once, so HiOS can close Loopd and SMS still arrive (ADR 0007). The store build has a stand-in that reads nothing, and no reader in its manifest.
- Only a mail app's notification, not Gmail's summary copy, sent to a saved alert email (Gmail's sub-text), with an amount in it, reaches Dart. Others are dropped at once; no email text is logged.
- When Loopd opens or comes back, and when a mail notification arrives while it is open, Loopd connects the reader if needed (waiting up to 12 s), reads the tray and adds each email to the Review Inbox by the same rules as a pasted message. Its bank is the bank of the accounts and cards that use that address, and the address picks the account when the digits fit two at one bank. Read twice, it is kept once. Emails are never announced as payment notifications.
- Schema 21: a waiting payment's source can be `email`. An email's card says "Detected from email", and its original message says "email".
- More › Bank emails, a switch under SMS detection. Its name opens E1 before setup, E4 when on, or E5 when the reader did not connect.
- Until part 3, an email is read only by the general rules, so a bank's email may come as an unclear card, and a payment of ₹500 or more can come twice, once by SMS and once by email.

**Not Yet Verified (part 2, no longer needed since it was removed):** on the phone: that a payment SMS still arrives live while bank emails are on (ADR 0007); that the reader lets go when Loopd leaves the screen and connects again within 12 s when it opens; E2 on this phone (Android may skip it if restricted settings were allowed for SMS); Open Gmail; E5's fix. iOS: not possible, never built.

**Parts 3 and 4, as built (8 Dec 2026):**

- The owner's alert emails from ICICI Bank (NEFT, IMPS and credit card), HDFC Bank (UPI and credit card), SBI Card, RBL Bank and YES Bank were read, scrambled and added as tests (`packages/sms_parser/test/email_fixtures.dart`). Indian Bank and Federal Bank send no alert emails yet; they are added when they start.
- An email is read by the SMS rules, but only the part about the payment (`parseEmail`): the greeting ("Dear Customer", "Greetings from …") is dropped and everything from the first piece of advice ("If you have not …", "Never share your OTP …", "In case of suspicious …", ICICI's credit limits) is cut off. Read whole, the advice made four of the eight unreadable (it names an OTP) and gave wrong shop names.
- New wording read, for emails and SMS alike: ICICI's "made an online NEFT/IMPS payment of … towards NAME" (a payment to a person), its "The Transaction ID is …", and dates written "Dec 01, 2026 at 09:13 p.m."; HDFC's "towards VPA ****@ybl (NAME)" (the name shown), "towards SHOP on" and "27 Nov, 2026"; YES Bank's "at UPI_SHOP" (the shop without UPI_).
- **One payment, one card:** an SMS and an email (or something pasted) with the same kind and amount, on the same saved account or card (or, before one is saved, the same bank and four digits), within 30 minutes, are one payment. The second is kept closed as a copy of the first (`settledWith`), keeps no text and is never announced; whichever came first waits. When two could be its twin, nothing is joined and both wait, as for card bills. A card bill has its own copies, as before; its card's SMS and email are joined first, so the app's message, the card's SMS and the card's email about one bill show once and count once (owner, 13 Dec 2026: RBL's "payment received" email of a bill paid through Kiwi waited as a card of its own, because Loopd did not read "Credit Card ending with 86" or stop before "Payment is subject to realization"). A bank reference that matches still keeps it once, as before.
- **Paste an email (part 4):** the paste sheet reads a bank email's text (up to 4,000 characters) the same way. The sheet's wording already covers both. It is the fallback when Gmail can't be reached (part 6).

**Not Yet Verified (parts 3 and 4):** the email text exactly as Gmail gives it to Loopd (part 6 fetches it; an HTML email must become plain text first); an SMS and its email kept once on the phone; Indian Bank and Federal Bank emails (none yet). iOS: not possible.

**Part 6, as built (9 Dec 2026, approved and merged, #99).** The owner's phone test on 9 Dec 2026: a Kiwi card payment with no SMS came as a card a few seconds after Loopd opened.

- **More › Bank emails**, under SMS detection, in Android's personal build only: "Checks Gmail when Loopd starts and when you pull Today down", with On once a mailbox is connected, or "A mailbox needs your attention" when an app password stopped working. It opens the mailboxes sheet: E7 before any mailbox is connected, E10 after.
- **Connecting (E8, E9):** the 16-letter app password (spaces ignored), hidden with Show. Connect signs in once to check it, and Gmail's refusal is shown under the field: a wrong password, an account that can't use app passwords, or no internet. Connect stays faded until the code is changed. Open Google Account opens App passwords in the browser. Back returns to the list, as in the mockup, which has no back arrow.
- **Kept on the phone:** the app password is sealed with a Keystore key in `noBackupFilesDir`, never in the database or a backup. The database keeps only where each mailbox stopped (`mail.box.<address>`: UIDVALIDITY, the last UID read, when it was connected and last checked, and why the last check failed). After a restore the mailbox shows "Needs its app password again".
- **Fetching (Kotlin, personal build only):** TLS to `imap.gmail.com:993` and nowhere else. `EXAMINE` on All Mail (read-only, so nothing is marked read or moved), a `UID SEARCH` from the last UID read for mail FROM the banks' alert domains, then `BODY.PEEK` of the plain text part (or the HTML part, turned into text). Each sender is checked again against the bank domains before its text is read. At most 50 emails a check, 8,000 characters each, then cut to 4,000 in Dart. Connecting starts after the newest email, so older emails are never read. A changed UIDVALIDITY starts again after the newest email.
- **When:** when Loopd starts (owner, 13 Dec 2026; until then also each time it came back) (after the SMS inbox, so a payment told by both is kept as the SMS's card), not again within 30 s, and on Check now (E10), which says how many cards came. Only mailboxes still used by an account or card are checked. Nothing runs while Loopd is closed.
- **Disconnect (E11)** forgets the app password and the mailbox. The cards it brought stay.
- The **INTERNET permission** is in the personal manifest only. CI and `tool/check_apk_permissions.sh` still check that the store APK has none. The store build's `MailFlavor` has no reader. Dart still has no networking package.
- `LoopdButton` gained `tight`: less padding, and a long label shrinks a little instead of being cut ("Open Google Account").

**Not Yet Verified (part 6):** everything against the real Gmail on the owner's phone: that Gmail's `SEARCH FROM` matches a domain such as `bank.in`, Gmail's real error texts for a wrong password and for an account without app passwords, HTML alert emails turned into text, the 30 s gap when switching apps, and a check over mobile data. iOS: not possible, never built.

**Part 5, first branch `feat/card-bill-due`, as built (9 Dec 2026, approved by the owner the same day; their phone test results are still to come):**

- **The bill** (`core/card_bills`), worked out when needed and never saved: with the due day on the 18th, the bill due on 18 Dec is the card's expenses from 18 Nov to 17 Dec, refunds taken off. Since 31 Dec 2026 (owner) a refund that comes while a made bill is still owed comes off that bill; otherwise it comes off the bill of the day it came back. A due day past a month's end uses its last day.
- **Paid** by the card's own "payment received" SMS or email, or the app that paid it, for that card, from the last billing date to the day before this one: waiting in the Review Inbox or dismissed, but not deleted. The card's message and the app's about one payment, and an SMS and its email, count once, even when the email comes hours later (within 3 days, for the same card and amount). What happens on a billing date, a spend or a payment, belongs to the next bill, as on the bank's statement, which leaves it out (owner, 13 Dec 2026, reversing 9 Dec 2026). There is no Paid button.
- **The Due badge (A1):** "Due 5 Dec" with a calendar, under the card's amount on Accounts and cards. The bank line under the name no longer has the date.
- **The due-day notification (A8):** at 9:00 am on the due date, "Kiwi bill is due today · ₹11,740" and "Your expenses on YES BANK ••4417 from 18 Nov to 17 Dec. Pay it in your bank or card app." (Since 9 Dec 2026 the date is the billing date; since 13 Dec 2026 those days are 18 Nov to 17 Dec again.) Part paid, it says what is left: "Kiwi bill is due today · ₹480 left", "You paid ₹1,060 of ₹1,540, …" (not drawn in round 29). None when paid in full or with nothing to pay. Kotlin's `bills/BillKeeper` works like the Book by reminder: an alarm clock (10 minutes earlier without exact alarms), still shown later that day if the phone was off, gone at midnight, swiped away it stays gone, and its own channel, "Card bills". On the lock screen it says only "Card bill due today". A tap opens Loopd.
- Dart sends each card's next bill whenever the cards, their expenses or the Review Inbox change, and when Loopd comes back. Both builds have it.
- **View expenses** on a card or account with no expenses this month shows a toast, "No expenses on Kiwi this month", instead of an empty list (owner, 9 Dec 2026).

**Not Yet Verified (`feat/card-bill-due`):** on the phone: the 9:00 am notification on a real due date, and after a restart. A payment SMS that arrives while Loopd is closed does not change a notification already set; it is updated the next time Loopd opens, so a bill paid the evening before can still be announced. Without opening Loopd for a month, the next month's notification is not set. iOS: Coming Soon.

**Part 5, second branch `feat/card-bill-today`, as built (9 Dec 2026, waiting for the owner's approval):**

- **The bill on Today (B1 to B4)**, after the payments to confirm and before Trips this week: the card as the wallet draws it, with the bill's total, a badge and the bill's days ("18 Nov – 17 Dec") in place of "Credit card". Due tomorrow (B1) and due today (B2) from 1 day before; part paid (B4) as soon as a payment towards it comes; overdue (B3, with the OVERDUE stamp) once the due date has passed, until a payment pays it or the next bill comes. Paid in full, or nothing to pay: no card. B5 (paid more) is built in `feat/card-bill-adjust`, below.
- **The sleeve:** tapping the card or "Tap the card for details" slides it down from under the card (about 0.6 s); its words slide in from the sides (B1 to B3) or pop in with a bounce (B4); tapping again folds it away quickly. With the phone's animations turned off, it opens at once. **View expenses** lists the card's expenses for the bill's days.
- **A late payment** pays what was left of the last bill first, and only the rest counts towards the next bill, on Today and in the 9:00 am notification.

- **Changed after the owner's phone test (9 Dec 2026):** the card's date is now the **Billing date**; a bill is the expenses from the day after the last billing date to the billing date, both included (changed on 13 Dec 2026: from the last billing date to the day before this one, as on the bank's statement), and is overdue from the day after (owner). A bill can be marked as paid from its sleeve, with Undo: it then leaves Today and its notification, and nothing of it carries into the next bill; it records no money (the ICICI card showed a November bill as overdue because Loopd did not have its 13 Nov payment; owner, 9 Dec 2026). Several bills are one stack, with no dots: the top card follows the finger, and past 78% of its width it shrinks, slides in behind the stack and the next card comes forward. The wallet's badge says "Due today" or "Due tomorrow".
- **A card's due date (owner, 13 Dec 2026, round 39):** optional, set in Card details as days after the billing date (1 to 27; "day of the month" was dropped as confusing). With it, the bill shows on Today from the day after the billing date as "Bill ready", is due on the due date and overdue only after it, and the 9:00 am reminder comes on the due date. Without it, nothing changes. The card's face also changed (owner, 13 Dec 2026): name and bank top left, the bill's days top right, the chip just left of the tap-to-pay waves, the amount with the due date under it bottom right, and the last four digits bottom left.
- **Round 40 (owner, 13 Dec 2026):** the bill on Today ends in two equal buttons, View expenses and Mark as paid (P3), in place of the ringed tick that read as "already paid". Toasts are frosted glass at the top with a disc by kind (saved, deleted, a problem, news), a detail line, Undo as a pill and a line that runs out with the time left (T1). The dark spending card's options J, K and L were turned down; from round 41's four colourful ones the owner kept M, indigo aurora, without the chip and waves; in round 42 the owner chose R · Ocean instead: teal into blue with rolling waves and no chip, now the spending card on Today and Money (built 13 Dec 2026).

**Not Yet Verified (`feat/card-bill-today`):** on the phone: the animations' feel on the Tecno, and a bill moving from due tomorrow to due today to overdue across midnight with Loopd frozen by HiOS (Today reads the bills again when Loopd comes back). iOS: Coming Soon.

**Part 5, third branch `feat/card-bill-adjust`, as built (10 Dec 2026, approved; phone test pending):**

- **Paid more (B5):** when a bill's payments come to more than its expenses, the difference waits in the Review Inbox as "Kiwi card bill adjustment" (Bills, or Misc if Bills was deleted), dated on the billing date or the payment's day if earlier. Today shows the bill first with an orange sleeve: Paid − Expenses = Extra, the adjustment, and Review or Looks Good. Looks Good saves it as a spend on that card, with Undo. It is never saved without the owner.
- **Kept up to date:** the waiting adjustment changes when payments or expenses change, and goes when there is no extra. None for a bill with no expenses, or one marked as paid. A payment just after the billing date pays the last bill's leftover first; the rest of it is that bill's extra, not the next bill's.
- **The notification (B6):** "Kiwi card bill paid: ₹310 more than your expenses", with Review and Dismiss, sent once when the payment SMS is read, also while Loopd is closed (the SMS job works out the adjustments after its scan).
- The adjustment is kept out of Today's payments to confirm and the Review stack.
- A new database version (22) lets a Review Inbox item come from a bill.

**Not Yet Verified (`feat/card-bill-adjust`):** on the phone: a real overpayment SMS raising B6 while Loopd is closed, and its Dismiss. A bill whose expenses Loopd only partly has can show as paid more; Dismiss clears it. iOS: Coming Soon.

**Lent this to someone? (`feat/review-lent-this`, #104, 10 Dec 2026):** round 31, option B. Transaction details (2b) has a Lending card under the amount on any payment out (not on a card bill adjustment). Tapping it closes the form and opens the lending sheet with the payment, as "I lent it" does; closed without saving, the payment stays in the Review Inbox. "Not a payment · ignore messages like this" and its sheet (S10) are removed (owner); messages already ignored stay ignored. Not Yet Verified: on the phone. iOS: Coming Soon.

**Also merged during Phase 6:** the TNSTC bus booking SMS and pasted tickets (#101).

**After Phase 6, before Phase 7 (owner, 10 Dec 2026, #105):** in Accounts and cards, a credit card with a billing date shows what it spent since the day after its last billing date, and View expenses lists that bill; a bank account shows no amount, only a hologram seal on an engraved rosette. Tested on the owner's phone before approval. iOS: Coming Soon.

**Still open (Phase 6, from the owner's phone):**
- The 9:00 am card bill notification on a real billing day, and after a restart (`feat/card-bill-due`).
- B6, "paid more", when a real overpayment comes (`feat/card-bill-adjust`).
- The TNSTC conductor and journey-day SMS (#101).
- Alert emails from Indian Bank and Federal Bank, once they send them (kept only in `private-sms/`).

## Phase 7: done (approved by the owner on 11 Dec 2026)

Planner, Notes and Tasks, started 10 Dec 2026. Merged as #107 to #110 (part 2 went into `develop` without a pull request, below). What is still to come from the owner's phone tests is listed under **Still open** at the end of this section.

The owner checked the Notes mockups (8, 8b) again and kept them as they are (10 Dec 2026). The split, one branch and pull request each, merged one at a time:

| Part | What it builds | State |
| --- | --- | --- |
| 1 · `feat/planner-notes` | The Planner tab with its Notes and Tasks switch, the notes in two columns (8), tapping a card for Pin, Edit and Delete with Undo, and the note sheet (8b): text or checklist, pin, six colours, saved as you type | Approved and merged 10 Dec 2026 (#107) |
| 2 · `feat/planner-tasks` | Add task (9c), Today, Upcoming and Completed (9, 9b), ticking, repeats (daily, weekly, monthly, with month ends), tasks on Today | Built 10 Dec 2026, approved by the owner 11 Dec 2026. Merged into `develop` without a pull request: it was pushed straight to `develop` from the owner's Mac on 11 Dec 2026 (cause not found), and the owner chose to keep it |
| 3 · `feat/task-reminders` | Reminders with Done and Snooze, the daily summary, quiet hours for tasks only, the Task reminders page (10g) | Built 11 Dec 2026, approved by the owner 11 Dec 2026; merged 11 Dec 2026 (#108) |
| 4 · `feat/planner-capture` | Note and Task from the capture sheet, text shared into Loopd, "Save to Loopd" in the text-selection menu, a note line to a task | Screens 8c and 8d drawn (round 32, #109) and built 11 Dec 2026, approved by the owner 11 Dec 2026; merged 11 Dec 2026 (#110) |

**Part 1, as built:** `core/planner` (`NotesEngine`, the `notes` and `note_items` tables, schema 23) and the `notes` feature. What was built differently from the mockups is in `docs/mockups/README.md`, "Phase 7, part 1". iOS: Not Yet Verified (no platform code).

**Part 2, owner's answers (10 Dec 2026):** the Tasks mockups stay as they are. Planned trips' Book by days show among the tasks, read-only, and open the trip. Reminders are saved now and ring from part 3. Repeats: ticking moves the task to its next date, counted from its due date and always after today; that time goes to Completed (Claude's proposal; the owner can change it at review).

**Part 2, as built:** `TasksEngine` and the `tasks` table (schema 24) in `core/planner`, and the `tasks` feature: the Tasks view, the task sheet and Today's Tasks card, which `app/` passes to the Planner and Today. What was built differently from the mockups is in `docs/mockups/README.md`, "Phase 7, part 2". Not Yet Verified: on the phone. iOS: Not Yet Verified (no platform code).

**Part 3, owner's answers (11 Dec 2026):** mockup 10g stays as it is, except that the 30 min lead is dropped: a task's reminder is at the time, 10 min before or 1 hour before, as in the task sheet (9c). With quiet hours on, a task reminder or snooze that would come between 22:00 and 07:00 comes at 07:00, with its sound.

**Part 3, as built:** `TaskReminderSettings` in `core/settings`, `core/reminders/task_reminders.dart` (what each reminder and summary says and when it comes, and the Done job), and Kotlin's `tasks/` (`TaskKeeper`, ADR 0008, "Task reminders"). The Task reminders page (10g) opens from More. What was built differently from the mockup is in `docs/mockups/README.md`, "Phase 7, part 3". Not Yet Verified: everything on the phone (sound, Done while locked, Snooze, quiet hours, the summary, coming back after a restart on HiOS). iOS: Coming Soon (no task notifications).

**Part 4, as built (11 Dec 2026, approved by the owner the same day):** Save to Loopd (8c) in the `capture` feature, opened by `app/` for text shared into Loopd and for "Save to Loopd" in a text-selection menu (`ShareActivity` now takes `PROCESS_TEXT` too); Make a task (8d) in the note sheet's text menu; Note and Task on the + sheet. What was built differently from the mockups is in `docs/mockups/README.md`, "Phase 7, part 4". Not Yet Verified: everything on the phone, above all "Save to Loopd" in other apps' menus on HiOS. iOS: Coming Soon (sharing and the text-selection menu need Swift work); Make a task and the + sheet's Note and Task are shared Flutter code (Not Yet Verified).

**Still open (Phase 7, from the owner's phone):**
- Notes and Tasks on the phone (parts 1 and 2): the owner approved each part after it was installed, but has not reported each test step.
- Task reminders (part 3): the sound, Done while the phone is locked, Snooze, quiet hours holding a reminder to 07:00, the daily summary, and a reminder coming back after a restart on HiOS.
- Save to Loopd (part 4): sharing text from another app, "Save to Loopd" in other apps' text-selection menus on HiOS, and Make a task in a note.

## Phase 8: done (approved by the owner on 12 Dec 2026)

The Document Vault and backup completion, started on 11 Dec 2026 when the owner said so. Merged as #112 to #116. What is still to come from the owner's phone tests is listed under **Still open** at the end of this section.

**The owner's answers (11 Dec 2026)**

- The Vault (10b), the new Vault category sheet (10e) and Backup & restore (10f) stay as they are.
- The weekly automatic backup runs only while the phone is charging (proposal section 19).
- A PDF or photo shared into Loopd asks **Ticket or Document**. Ticket opens Add trip with the file attached, and the owner fills in the journey, as before.
- An expiry date gives one reminder at 9:00 am, 14 days before.
- The Vault's header has no Add button, because the floating + is already on every page: a document is added from inside a category, from the empty Vault, or by sharing a file into Loopd.
- Vault lock (a switch in More) can be turned off only while App lock is on. The seven default Vault category names can't be changed, only their colour and icon; a category the owner added can be renamed, and deleted only when it has no documents.
- While building part 1 (owner, 11 Dec 2026): a picked file's own name fills in the document's Name box, and a document row swipes left to delete it, with Undo, as a trip does in Travel.
- Reading a ticket's details from its PDF is not built; it is part 1 of Phase 11 (owner, 19 Dec 2026). No in-app test restore (new scope).

**Planned parts, one branch and pull request each**

| Part | What | State |
| --- | --- | --- |
| 0 · `docs/draw-vault` | Round 33: the Vault screens not drawn yet (V1 to V10), the Vault lock row in More, and the weekly backup's wording | Approved by the owner on 11 Dec 2026 |
| 1 · `feat/vault` | The Vault: categories, adding from a file or the camera, opening, editing and deleting a document, the Vault lock | Approved by the owner and merged on 11 Dec 2026 (#113) |
| 2 · `feat/vault-backup` | Vault files in the backup, and the full backup and restore round-trip test | Approved by the owner and merged on 11 Dec 2026 (#114) |
| 3 · `feat/vault-share` | Sharing a file into the Vault (V9), Share (in place of Export, V8), expiry reminders (V10) | Approved by the owner and merged on 11 Dec 2026 (#115) |
| 4 · `feat/weekly-backup` | The weekly automatic backup, while charging, resumable | Approved by the owner and merged on 12 Dec 2026 (#116) |

**Part 1, as built (11 Dec 2026, approved and merged by the owner the same day)**

- The Vault under More, with the seven categories, Expiring soon and Recent; a category's documents; a document's pages, one at a time; the add and details sheet with an optional expiry date; the Vault category sheet; Delete with Undo. More's Vault tile shows the count, and Vault lock is a switch under App lock.
- Opening the Vault asks for the fingerprint, face or PIN, and it locks again on leaving it or when Loopd leaves the screen. Screenshots are blocked inside it.
- Not Yet Verified: the camera on the Tecno, the lock and the blocked screenshots on the phone, and the database update (version 25) on the owner's own data. The expiry reminder line shows in the form, but the reminder itself comes in part 3; Export a copy says it comes later. iOS: Coming Soon.

**Part 2, as built (11 Dec 2026, approved and merged by the owner the same day)**

- Each Vault document's file now goes in the backup as its own entry, next to the ticket files, and comes back on restore encrypted with the new phone's key (ADR 0011). A file both a ticket and a document use goes in once.
- New entries are of kind `stored_file`; backups made before this, with `ticket_file` entries, still restore their ticket files. Backups made before this part have no Vault files.
- The round trip is tested on the computer: a ticket and a Vault document on one phone, backed up, opened on a phone with other keys using only the passphrase, and put back under the same ids, byte for byte.
- Not Yet Verified: a backup and restore with Vault documents on the owner's phone. iOS: Coming Soon (no backup).

**Part 3, as built (11 Dec 2026, approved and merged by the owner the same day)**

- A PDF or photo shared into Loopd asks **Ticket or Document** (V9). Ticket opens Add trip with the file, as before; Document opens Add a document with the file and its own name filled in.
- **Other** replaces the Vault's Travel category (owner, 11 Dec 2026), last of the seven, with a dots icon; Travel's documents move to Other when Loopd starts.
- **Share** replaces Export a copy (owner, 11 Dec 2026): a document's page has Share, which asks once whether to share a readable copy, then opens Android's share sheet with it for the app the owner picks. Loopd sends it nowhere itself (ADR 0010).
- **The expiry reminder** (V10): one notification at 9:00 am, 14 days before the expiry date, or the next morning for a date fewer than 14 days away; none once expired. Its lock-screen version says only "A document expires soon", and a tap opens the document after the Vault lock (ADR 0008).
- What was built differently from the mockups is in `docs/mockups/README.md`, "Phase 8, part 3".
- Not Yet Verified: everything on the phone: sharing from another app, Share to other apps and the copy they get, and the reminder coming on time, after a restart, and while HiOS keeps Loopd frozen. iOS: Coming Soon (no sharing in or out, or reminders).

**Part 4, as built (12 Dec 2026, approved and merged by the owner the same day)**

- **The weekly switch** on Backup & restore (10f) now works: "Once a week, while the phone is charging". It is off until the owner turns it on.
- **When it runs:** Android checks about once a day, only while the phone is charging. A backup is made once the newest good backup (weekly or Back up now) is a week old by the calendar, so it comes on the same weekday each week.
- **Resumable (ADR 0011):** a run takes one encrypted database copy and writes it one part at a time. If Android stops it (the charger unplugged, its time limit, a restart, or Loopd opening), the part being written is discarded and the next try carries on from the last finished part, from the same copy. A run not finished in 7 days, or overtaken by a newer Back up now, is given up and its files removed. It is then read back and kept like Back up now (the last three good backups).
- **A failed weekly run** is said in the page's red box ("The weekly backup didn’t finish. …") until a backup succeeds, the folder is changed, or the switch is turned. There is no notification for it: none is drawn in the mockups (open point below).
- Not Yet Verified: everything on the phone: a run while charging with Loopd closed, a run stopped by unplugging and carrying on, HiOS letting the work start at all. iOS: Coming Soon (no backup).
- **Open point for the owner:** ADR 0011 says a full folder or a failed read-back should notify. Only the red box on Backup & restore was built; a notification would need a design first.

**Still open (Phase 8, from the owner's phone):** the owner approved each part after it was installed, but has not reported each test step.
- The Vault (part 1): the camera on the Tecno, the Vault lock and the blocked screenshots, and the database update (version 25) on the owner's own data.
- Backup with Vault files (part 2): a backup and restore with Vault documents on the phone.
- Sharing and reminders (part 3): sharing a file in from another app, Share to other apps, and the expiry reminder coming on time, after a restart, and while HiOS keeps Loopd frozen.
- The weekly backup (part 4): a run while charging with Loopd closed, a run carrying on after the charger is unplugged, and whether HiOS lets the work start at all.
- Open point: a notification for a weekly backup that fails (a full folder or a failed read-back, ADR 0011). Only the red box on Backup & restore is built; a notification needs a design first.

## Phase 9: done (approved by the owner on 12 Dec 2026)

Digital Wellbeing, started and finished on 12 Dec 2026 when the owner said so. Proposal section 9 and "Phase 9". Two drawing rounds and four parts, each merged on its own. What is still to come from the owner's phone is listed under **Still open** at the end of this section.

**The owner's answers (12 Dec 2026)**

- Screen 11 (Screen time) and Today's Screen time card stay as they are.
- Round 34 draws what was missing: allowing usage access (W1), usage access still off (W2), the first days (W3), and a Today | This week switch on the apps list (W4).
- After trying parts 1 and 2 on the phone (12 Dec 2026): tapping a day's bar should show that day; only one bar's time label, "Average … / day", the hour numbers under their hours, and the unlocks at the top right of the first card. Drawn as round 35 (W5).

**Planned parts, one branch and pull request each**

| Part | What | State |
| --- | --- | --- |
| 0 · `docs/draw-wellbeing` | Round 34: W1 to W4 | Approved by the owner and merged on 12 Dec 2026 |
| 0b · `docs/draw-wellbeing-day` | Round 35: a day picked (W5), and screen 11's fixes | Approved by the owner and merged on 12 Dec 2026 |
| 1 · `feat/usage-reader` | Reading usage on the phone from apps' foreground events (as in Phase 0B, ADR 0020), unlocks, hours and opens; app names and icons; the usage access sheets (W1, W2); screen 11 with W3 and W4, read from what Android keeps; More's tile and Today's hourglass open Screen time | Approved by the owner and merged on 12 Dec 2026 |
| 2 · `feat/wellbeing-days` | A small summary saved each day (a new database version), the daily job and a catch-up when Loopd opens, so the figures last longer than Android keeps them | Approved by the owner and merged on 12 Dec 2026 |
| 3 · `feat/wellbeing-day` | Round 35: tap a day's bar to see that day (W5), and screen 11's fixes | Approved by the owner and merged on 12 Dec 2026 |
| 4 · `feat/wellbeing-today` | Today's Screen time card, after Tasks and before Lent to friends | Approved by the owner and merged on 12 Dec 2026 |

Screen 11 moved from part 2 to part 1, so part 1 can be tried on the phone; part 2 keeps only the daily summaries (12 Dec 2026).

**Part 1, as built (12 Dec 2026, approved and merged by the owner the same day)**

- Kotlin `usage/` counts screen time from Android's usage events, as the Phase 0B test did: apps in the app drawer only, never the home screen; an open is an app coming to the front; unlocks are the keyguard going away (ADR 0020). It reads the last 14 days when asked; nothing runs in the background and nothing is saved yet.
- Screen time (11) shows today with its hours and unlocks, the last seven days (dashed where Android has no figures, W3), the comparison with last week once Android has 14 days, and the most-used apps for Today or This week (W4), with the apps' real icons and names.
- The usage access sheet (W1) opens Android's Usage access list; coming back with access still off shows the restricted settings steps (W2). More's tile shows today's total or "Tap to set up"; Today's hourglass opens Screen time. Both are hidden on iOS.
- What was built differently from the mockups is in `docs/mockups/README.md`, "Phase 9, part 1".
- Not Yet Verified: everything on the phone: how many days HiOS keeps, whether opens and unlocks match Digital Wellbeing, whether Android opens Loopd's own row in the Usage access list, and W2 on a phone where restricted settings were already allowed for SMS. iOS: not built, hidden.

**Part 2, as built (12 Dec 2026, approved and merged by the owner the same day)**

- Each finished day is saved once, in two new tables (schema 26): its 24 hours, its unlocks, and each app's time and opens. Today is never saved, and a saved day is never changed. Screen time shows a saved day in place of Android's, so a day stays after Android forgets it, and the comparison with last week works once 14 days are saved, however few days Android keeps (ADR 0020).
- Saved each time Loopd opens or comes back to the screen: only the days since the newest saved one, or all that Android keeps (up to 31 days) the first time. Nothing is read again once yesterday is saved.
- A daily job (`wellbeing.daily`, ADR 0013) does the same when Loopd is not opened. It is set while usage access is on and stopped when it is off. Nothing on screen changed.
- Saved days are kept; nothing deletes them yet. They are about 30 small rows a day and go into backups with the rest of the database.
- Not Yet Verified: on the phone: the database update (version 26) on the owner's own data; whether HiOS runs the daily job while Loopd is closed (the run log shows `wellbeing.daily`); a day still shown after Android forgets it. iOS: not built, hidden.

**Part 3, as built (12 Dec 2026, approved and merged by the owner the same day)**

- Tapping a day's bar shows that day in the top card (its name, total, unlocks and hours) and in Most used, whose first choice reads the day ("Wed"). Tapping the picked bar again, or today's, goes back to today; a dashed day can't be picked. This week stays Monday to today, and picking a day while This week is showing switches the list back to that day (owner, after trying it).
- Only the picked bar says its time. The average reads "Average 3 h 47 m / day". The unlocks are at the top right of the top card, and the hour numbers sit under their own hours.
- Built differently from the mockups: `docs/mockups/README.md`, "Phase 9, part 3".
- Not Yet Verified: on the phone. iOS: not built, hidden.

**Part 4, as built (12 Dec 2026, approved and merged by the owner the same day)**

- Today's Screen time card (mockup 1): "Screen time today" with today's total, and the three most-used apps with their real icons, times and bars. Tapping it opens Screen time; Back returns to Today.
- It sits after Tasks and before Lent to friends, and shows only on Android, with usage access on, once an app was used for a minute today. It is not something that needs attention, so All clear can show with it.
- Built differently from the mockups: `docs/mockups/README.md`, "Phase 9, part 4".
- Not Yet Verified: on the phone. iOS: not built, hidden.

**Still open (Phase 9, from the owner's phone):** the owner closed the phase on 12 Dec 2026, before the plan's test.
- **The plan's test:** a week of figures compared with Android's own Digital Wellbeing on the owner's phone: each day's total and the top apps, and the opens and unlocks.
- How many days of usage HiOS keeps, and whether a saved day still shows after Android forgets it (part 2).
- Whether HiOS runs the daily job `wellbeing.daily` while Loopd is closed (part 2).
- Whether Android opens Loopd's own row in the Usage access list, and W2 on a phone where restricted settings were already allowed for SMS (part 1).
- The steps of parts 3 and 4 were tried by the owner (the fix for picking a day from This week came from that), but not reported one by one.
- iOS: not built, and the Screen time entry is hidden there (proposal section 9).

## Fixes before Phase 10: done (merged as #124 on 13 Dec 2026)

After trying Phase 9, the owner listed their fixes and asked for them as one pull request (12 Dec 2026). Two rounds of fixes and six drawing rounds went on one branch, `fix/owner-reported-bugs`; the owner tried them on the phone, and they were merged as #124 on 13 Dec 2026. Each fix is listed in `docs/mockups/README.md`, "The owner's fixes before Phase 10", and each round under its own heading there.

- **First round:** shimmers shaped like what is loading; page titles beside the back button; tabs keep their place; the Vault lock as a sheet; adding a document on its own page; Planner without + buttons; the long-pressed note window; More › Profile with a picture; portrait only.
- **Second round:** the bottom edge glow on Today while bank emails are fetched; the expense form's loading shape; More's icons; the note window's actions; ticked rows last; larger note text; the Bus tab adds a bus ticket; one journey notification; the APY message read again; two duplicate fixes for bank emails.
- **Drawing rounds:** your picture on Today (round 37, F without the ring); pull Today down to check bank emails, which are otherwise fetched only when Loopd starts (round 38, H); a card's optional due date, as days after the billing date (round 39, database version 27); the new card face with the chip beside the tap-to-pay waves; the bill's View expenses and Mark as paid buttons (round 40, P3); the frosted toast at the top (round 40, T1); and the ocean spending card on Today and Money, with no chip (rounds 41 and 42, R). Money's expense rows show only the category and the time.

**Not Yet Verified**

- A card's due date reminder at 9:00 am on a real due date, and "Bill ready" from the day after a real billing date.
- The APY message in its next month, and the email time fix on the next card email without am or pm.
- iOS: not tested, as always.

## Phase 10: done (approved by the owner on 19 Dec 2026)

The offline assistant (proposal section 10), built in parts, one pull request each. The rules are `packages/command_parser`, plain Dart with a fixture file of phrases; nothing is sent anywhere and it is never called AI.

| Part | What | State |
| --- | --- | --- |
| Round 43 | The capture sheet's missing screens: a line it doesn't understand (12b), a summary (12c), a text tool (12d), a friend paying back (12e) | Approved, merged (#126) |
| 1 | The capture line read on every key, with chips, and each form opened filled in: expense, loan, money back, task, note | Approved, merged (#127) |
| 2 | Typed questions answered in place: who owes me (or one friend), next trip, spending over a period by category, account or method, tasks today, screen time, and the summaries week ahead, month so far and lending by person | Merged (#128). The owner removed the Ask rows after trying it (19 Dec 2026) |
| Round 44 | The + sheet again without Ask: A (six tiles) chosen, with B's line at the bottom | Approved, merged (#129) |
| 2b | The + sheet built as round 44, and a payment's day ("on") and who was paid ("to") read from the line | Approved, merged (#131) |
| 3 | Text tools on the copied text (12d) and the examples for a line it doesn't understand (12b); the copied text is read again when Loopd comes back to the front | Tested and approved by the owner (19 Dec 2026), on `feat/assistant-tools` |

**Still open**

- Android's own notice when Loopd reads the copied text, and reading it again after coming back on HiOS, were seen only in tests; the owner's phone test of part 3 covered the tools themselves.
- Not Yet Verified: everything on iOS (plain Dart, no platform code, but never run on an iPhone).

## Phase 11: done (20 Dec 2026)

The owner's picks (proposal revision 3.6, "### Phase 11"). Each part is drawn on the canvas and approved before its code, one branch and pull request each.

**The owner's answers (19 Dec 2026)**

- Budgets are removed: no limits.
- Spending trends: month by month, each category this month against last, and spending by weekday.
- Recurring items: the owner adds them; Loopd reminds on the day and saves one only when the owner confirms. **Moved to Phase 12 the same day (revision 3.7):** they live in the section under More with Investments, beside the Vault and Screen time, never on the Money tab. Useful for rent, bills and recharges; a prepaid SIM recharge often repeats every 81 to 84 days, so repeats include every N days. Upcoming debits move with them.
- "Give money to someone" means money the owner borrowed and pays back: the mirror of Lent, with no due dates.
- Also in Phase 11: split a bill and shop history. Not wanted: exporting expenses as a file, a monthly report as a PDF. Importing a bank statement is moved to TO-DO.md's removed list.
- More ideas (last price at a shop, a bill photo, no-spend days, a wishlist, a spending calendar, a line on Today, a category's page, the journey chip) wait for Phase 12, with investments, which moves up from Phase 14.

**Planned parts, in the owner's order**

| Part | What | State |
| --- | --- | --- |
| 1 | A ticket from its PDF fills in Add trip (photos later, owner 19 Dec 2026). The owner's four ticket PDFs (IRCTC, SETC, AbhiBus, redBus) read cleanly with PDFium on the Mac; the phone test comes with the build. Drawn as round 45 (T10 to T12) | Round 45 approved (19 Dec 2026): a bus's operator and boarding point shown; a train's berth is LB, MB, UB, SL or SU and the seat no. is the number. Built on `feat/ticket-from-pdf` (database version 28), tested on the owner's phone and approved on 19 Dec 2026, after Android's own PDF text was checked on every ticket PDF on the phone. What differs from the drawings is in `docs/mockups/README.md`, "Phase 11, part 1" |
| 2 | Spending trends: three charts | Drawn as round 46 (group 21) on `docs/draw-spending-trends`; drawn again with the Money card unchanged; of three styles the owner chose A, story cards (19 Dec 2026). Built on `feat/spending-trends` (no database change). After the owner's first look: Categories stay on Money, the trends page opens over the tabs, and the trends card's new look is drawn as round 47: the owner picked B, asked for more like it, and chose B4, story rings, which is built. Installed on the owner's phone, approved by the owner and merged on 19 Dec 2026 (#137, #138). What differs from the drawings is in `docs/mockups/README.md`, "Phase 11, part 2". iOS: Not Yet Verified |
| — | Recurring items and upcoming debits (was part 3) | Moved to Phase 12 (owner, 19 Dec 2026; revision 3.7) |
| 3 | Money you owe, as Dues | Drawn as round 48 (group 22, #140). Built on `feat/dues` (database version 29) and approved by the owner on 19 Dec 2026; see "Part 3, Dues, as built" below |
| 4 | Split a bill | Owner's answers (19 Dec 2026): from Add expense and a detected payment; paid from any bank, Cash or a credit card; stays one split that can be changed later; equal at first, any share can be changed. Drawn as round 49 (SP1 to SP6, group 23) and approved by the owner on 19 Dec 2026 (#142). Built on `feat/split-bill` (database version 30), approved by the owner and merged on 20 Dec 2026 (#143); see "Part 4, split a bill, as built" below |
| 5 | Shop history | Owner's answers (20 Dec 2026): a shop is its Paid to name, capitals and spaces ignored, never joined; this month's and this year's totals with counts; a person paid as an expense shows the same way, lending stays in Dues. The shop page drawn as round 50 (SH2, group 24). Top shops was first a list on Money; after the first phone test the owner moved it to Spending trends as pillars, round 51 (SH1, C chosen), leaving out Fuel, Rent, Subscriptions, Insurance and Investments. Built on `feat/shop-history` with the drawings in one PR (owner), no database change; approved by the owner and merged on 20 Dec 2026 (#144). What differs from the drawings is in `docs/mockups/README.md`, "Phase 11, part 5". Not Yet Verified: everything on the phone. iOS: Not Yet Verified |

**Fixes found in the part 1 phone test (19 Dec 2026)**

- A card bill marked as paid (the statement paid, cashback taken off, and the little left marked as paid) lost its payment to the next bill, and Today said the next bill was paid more than its expenses. A bill marked as paid now takes the payments made by its pay-by day; after that day, nothing of it carries into the next bill, as before (owner, 9 Dec 2026).
- Today blanked its cards for a moment whenever one of them was read again, such as after the bank emails came. The cards now stay until the new ones are read.

**Part 3, Dues, as built (approved by the owner, 19 Dec 2026)**

Built on `feat/dues` from round 48 (database version 29: accounts may be a `debt`, and transactions may be `borrow` or `pay_back`). Money lent and borrowed from one person are set against each other only when read, never saved, and neither is ever spending or income. What differs from the drawings is in `docs/mockups/README.md`, "Phase 11, part 3". Not Yet Verified: the database update on the owner's own data, and everything on the phone.

**Part 4, split a bill, as built (20 Dec 2026, approved and merged by the owner the same day, #143)**

Built on `feat/split-bill` from round 49 (database version 30: a transaction may name the bill it was split from, `split_of`). The owner's share is the expense, and each friend's share is a loan linked to the bill, from the same bank, Cash or card, so Dues shows it and it is set against what the owner owes that person. After the first phone test the owner changed what counts (20 Dec 2026): the whole bill is the owner's spending until each friend pays back, and money paid back (or set against what the owner owed them) comes off the bill's own month; a written-off share stays spending; a card's bill always counts the whole bill. CLAUDE.md's lending rule records this one exception. A split is made from Add expense or from a detected payment's form in the Review Inbox, and is changed later from the expense or from the share in Dues. A friend's share can't go below what they paid back, and the bill can't be deleted while anyone has. What differs from the drawings is in `docs/mockups/README.md`, "Phase 11, part 4". Not Yet Verified: the database update on the owner's own data, and everything on the phone.

Not Yet Verified: everything on iOS.

## Phase 12: done (closed by the owner on 29 Dec 2026)

The owner's new picks (proposal revision 3.8, "### Phase 12"). The main rule: Loopd finds it, the owner taps once, and typing is the last option. Each part is written up, drawn and approved before its code.

| Part | What | State |
| --- | --- | --- |
| 1 | Repeating payments in the Planner's Agenda, in three PRs: A the list, amounts, repeats, Paid, Skip, Stop, Today's card and reminders; B matching detected payments and never counting twice; C "Repeat?" questions and upcoming debits | PR A drawn as rounds 52 to 54 (group 25), approved on 26 Dec 2026, built on `feat/agenda` (database version 31), approved by the owner and merged on 26 Dec 2026 (#145). PR B drawn as round 55 (group 26), approved on 26 Dec 2026 with both suggestions, built on `feat/agenda-matching` (database version 32), approved by the owner and merged on 26 Dec 2026 (#146). PR C drawn as round 56 (group 27), approved on 26 Dec 2026 with the middle amount and five fixes, built on `feat/agenda-repeat` (database version 33), approved by the owner and merged on 27 Dec 2026 (#147) |
| 2 | A profile sheet: links and job answers with Copy, the resume from the Vault, respecting the Vault lock | Drawn as round 57 (group 28) and approved by the owner on 27 Dec 2026; built on `feat/profile`, approved by the owner on 27 Dec 2026 and merged (#148; below) |
| 3 | Show tickets from BookMyShow's and District's emails, each one confirmed | Drawn as rounds 58 and 59 (group 29) and approved by the owner on 28 Dec 2026, with 29e's option A; built on `feat/show-tickets` (database version 35). The owner tested it on 28 Dec 2026 and asked for design changes, approved as rounds 63 to 65 and built the same day; approved by the owner and merged on 28 Dec 2026 (#149; below) |
| 4 | A background test: four checks a day for three days, logging only times, with normal background jobs and no icon. Note the SMS delay before it starts | Built on `spike/background-checks` (28 Dec 2026), in Loopd Spikes only; the first day failed on 29 Dec 2026 (below); merged (#150) |
| 5 | Job mail alerts, only if part 4 passes: personal build only, Gmail read-only, fixed rules, no AI | Dropped by the owner on 29 Dec 2026, because part 4 failed |

**The owner's answers for part 1 (26 Dec 2026)**

- The Tasks list and Today's card are called **Agenda**; the filters are Today, Later and Completed. + still adds a task; with an amount the sheet says New payment and Add payment.
- Repeats: None, Daily, Weekly, Monthly, Yearly and Custom (every so many days or months). Every so many days counts from the due date, or the day paid or done if later, for tasks too; paying early loses no days. The others stay on their date.
- Paid works from the due date, and earlier by tapping the row. It opens the expense form filled in, and the payment closes only when that is saved.
- A new payment reminds on the due day at 09:00. The choices are On the day and No reminder.
- The icon is a plain ₹ until the first save as Paid, then the category last paid with.
- Not seen yet is grey from the day after and orange from the fourth day.
- Today's card: at most three rows, in the order not seen yet, due today, overdue tasks, today's tasks, payments due tomorrow.
- Card bills stay out of the Agenda.
- **For PR B:** SIP and PLI confirmations count as proof of payment, never twice with the bank's own debit. A changed amount asks the first time, then is remembered and closed after Looks Good with Undo; it still asks if the owner also buys other things there, or more than one payment or item could match. If Gmail is connected, it is checked before Not seen yet shows.
- **For PR C:** "Repeat?" after three payments about a month apart, or two of the same amount at least 60 days apart; one question at a time, and never again for a shop after No. An upcoming-debit SMS shows as information only, "from your bank", and goes after three days without a payment.

**The owner's answers for PR C (26 Dec 2026)**

- **When "Repeat?" asks** (replaces the line above): three payments of the same amount about a month apart, in any category; or, only for Bills, Rent, Subscriptions, Insurance and Investments, two of the same amount at least 60 days apart, or three of different amounts about one or two months apart ("Usually about ₹225", the middle of the last three). Not when the owner also buys other things there, the shop is in the Agenda or was stopped, or the next date is long past.
- At most three "Repeat?" questions a day, one at a time, after any "Was this it?", which doesn't count towards them. No is for good, for that shop.
- **Yes** adds the payment at once, with the category and icon of the past payments and the 09:00 reminder, and Undo.
- **The bank's row** has no Paid and no notification, counts once in the totals, and opens New payment filled in; a saved payment replaces it. The same debit told again never makes a second row. Only ICICI's card wording is read.
- **An amount that changes** is the middle of the last three everywhere: the question, the row ("about ₹225") and the totals. "More" or "less than usual" is only for fixed amounts.
- **"Due"** counts only overdue and today's items; a payment due tomorrow comes after today's tasks.
- **A payment already in the Agenda** stays one row and keeps its own reminder. It shows the bank's amount for this time only, with "₹50 more than usual" or less.
- **Tried on the owner's saved payments, on the phone, counts only:** 121 payments, 62 shops, 9 of them paid three times or more; no question now or on any earlier day, and none wrong. Loopd held 50 days of payments, too few for any of the rules, so whether they ask wrongly is Not Yet Verified. The first real question can come in January 2027 at the earliest.

**Part 4, the background test, as built (28 Dec 2026)**

- **Where:** Loopd Spikes, buttons 19 (start) and 20 (results), in the personal profile build only. Nothing in Loopd itself changed.
- **What it does:** 12 normal background jobs, at 9:00, 13:00, 17:00 and 21:00 for three whole days, from the next 9:00. Each one only writes down the time it ran, then lets Loopd close.
- **Pass (owner):** at least 3 of the 4 checks each day run within an hour of their time, and payment SMS come as fast as before. The results show the payment SMS heard at once and their delay, for the 3 days before and during the test; the owner and Claude compare them.
- **Limits:** the checks don't use the network, and Loopd has unrestricted battery use on the owner's phone. A pass says nothing about a phone with the default battery setting.
- **Day 1 (29 Dec 2026): FAIL.** All four checks ran, but late: 57, 85, 37 and 78 minutes, so 2 of 4 within an hour. Payment SMS: 1 of 3 heard at once (22 s); in the 3 days before, 3 of 3 (usually 14 s). The sample is small. **Three of the four checks (09:57, 14:25, 22:18) ran in the same minute the owner opened Loopd**, by the phone's own usage record; what started the 17:37 one is not known. So on this phone the checks mostly waited for Loopd to be opened. On 28 Dec the phone froze Loopd 2 minutes after use, and its jobs were missing from Android's schedule until it was opened again. **Switching phone profiles did not cause it:** at every due time and run time the main profile was in use or the phone was idle, and both profiles kept running.
- **Part 5 is dropped** (owner, 29 Dec 2026): the owner's rule was "only if part 4 passes".

**A refund on the card (owner, 29 Dec 2026, `fix/card-refunds`)**

- **What was wrong:** YES BANK's "An amount of INR … received on your YES BANK Credit Card … from UPI RF …" also says the total due and the due date, so Loopd skipped it as a bill reminder. And a refund lowered the bill its purchase was on, even one already made.
- **Now** it waits in the Review Inbox as "Refund" on that card. It is never taken for a bill payment, the other half of a transfer, or a friend paying back. A refund added to a purchase comes off the bill of the day it came back; spending still falls in the month of the purchase (owner, 18 Nov 2026).
- **RBL's second sender code (owner, 29 Dec 2026):** RBL's card SMS came from RBLCRD, but Loopd knew only RBLBNK. It said the card isn't saved, and the SMS and its email waited as two cards. Now it finds the card, and the two wait once. A pair already waiting is not joined: the owner deletes one.
- **From the inbox:** see "Not my spending" below, which adds the refund from the Review Inbox.
- **Changed on 31 Dec 2026:** while the last bill is still owed, the refund comes off it ("The owner's list" at the end).
- **Limit:** refunds larger than a bill's purchases are not carried into the next bill. **Not Yet Verified:** a real refund SMS on the phone.

**Not my spending, and refunds from the inbox (owner, 29 Dec 2026, `feat/not-my-spending`, database version 36; approved by the owner and merged the same day, #152)**

- **Not my spending** is a switch on a UPI, Credit Card or Cash payment made for family. It leaves the payment out of Today, Money's totals, trends, categories and shops. The card's bill still counts it, and Money still lists it, with a Family mark. Its refund follows it.
- **Used for family** on a card or bank account starts new payments that way, and asks once about the saved ones: Change all, or Only new payments.
- **A card refund** in the Review Inbox is added to its purchase: a slide when exactly one purchase has that amount, otherwise a list to choose from. **Not in Loopd** only takes it off the bill. Its notification opens Review; it can't be saved from there.
- **Screens and rules:** `docs/mockups/README.md`, round 66. **How it is kept:** ADRs 0006 and 0007.
- **Not Yet Verified:** a real refund SMS arriving by itself; a real RBL SMS and email arriving together; iOS.


**The owner's answers for part 3 (28 Dec 2026)**

- **BookMyShow comes by Gmail only**, so there is no SMS reader for it. **District** gets the same ticket in purple, but its reader waits for a real District message; the owner has none yet.
- **The ticket has its own design**, like the picture the owner sent, with the movie picture, QR code, booking ID and total. This replaces "Don't copy the QR".
- **The movie picture** may be downloaded (owner: Loopd will be online). The limit (approved): the personal build only, one download from BookMyShow's picture server when a show is found, kept encrypted, nothing else sent; the store build stays offline.
- **The Gmail address** that gets the bookings is already connected in Loopd.
- **After the show,** the ticket moves to Travel's Earlier list the next day.
- **The real emails** are in `private-sms/` (two). They hold the name, start time, place, screen, seats and booking ID, but no end time.
- **Approved with the drawings:** the personal build's Gmail fetch also reads BookMyShow's emails (ADR 0023), and Open app opens the BookMyShow app or its website, not the exact ticket, because the email's ticket link goes through a tracking address (changed the same day: see "as built").

**Part 3, as built (28 Dec 2026)**

- **Reading:** the same Gmail check as the bank emails also fetches BookMyShow's and District's, only those that arrive after the mailbox was connected. The parser reads the booking data inside the email; the three real emails were read right on the Mac.
- **One booking is one ticket,** found by its booking ID, even after it was deleted. A show whose day is over is not added.
- **Saving** from the Review Inbox puts it in Travel; Delete and Undo work as for tickets.
- **Design changes after the owner's test (round 63):** the fan on Today with no buttons; the Review Inbox one card at a time, for every kind of card; the ticket's soft box, dashes and recliner seats; and one slide to delete in Travel, the Vault and the Agenda. This replaces "Review only" for a train or bus ticket SMS (3 Dec 2026): a complete one can now be saved with a slide. What differs from the drawings is in `docs/mockups/README.md`, "Round 63, as built".
- **After the owner's second test (round 64):** while sliding, a narrow light shows down that side of the screen, over the card, on every list too; under the card a handle moves with it, in place of the words. **Open app** opens the booking's own page in the BookMyShow app: its address is read out of the email's link, and the tracking address is never opened. An older booking opens the list of bookings, and District only its app or website.
- **Notifications (round 65, approved and built, 28 Dec 2026):** a show's ticket comes 30 minutes before it starts, in BookMyShow's red or District's purple, with Show ticket and Done. The bus ticket's notification has a round white call button when the bus SMS gave the conductor's number (Call conductor went away with the 2-hour reminder). **Not Yet Verified:** both on the phone.
- **Travel is now Tickets** (owner, 28 Dec 2026): the tab, its screen and `lib/features/tickets/`. The expense category Travel, `core/travel/` and the database keep their names.
- **District (added 28 Dec 2026, from the owner's real email):** the same ticket in purple, with the language and 2D/3D. Its email has no movie picture. For any booking email without one, from either app, Loopd looks for the poster once on District's public movies page, matching the whole name on the phone; when there is none, the ticket uses 29e's option A.
- **Open, for the owner:** is the text in District's QR the same as the Booking ID? Until then a District ticket shows the ID and no QR.
- **Not Yet Verified:** a real booking email on the phone, the picture's download, the QR code at a cinema, Open app with BookMyShow or District installed; a District event that is not a movie (its email may look different); iOS.

**The owner's answers for part 2 (27 Dec 2026)**

- **Job answers** are email, phone and a short intro. Notice period, current and expected salary, and experience are not needed.
- **Tapping the picture** opens the Copy list, with a pencil for Edit; Edit opens directly while nothing is filled in. Empty rows are hidden.
- **Copy** gives exactly what was typed, with no label; a link always starts with https://. The button shows a tick for a moment.
- **The icon menu** has only the links that are filled in. One is removed at once when its link is deleted, and they come back after a restore. Android keeps these two links outside Loopd's encryption, and copying them there skips App lock (accepted by the owner).
- **The resume** is one document from the Vault, with its name and date in the row. Opening and sharing it follow the Vault lock. If it is deleted, the row says "Choose resume".
- **Where it is kept:** in `app_settings`, in Loopd's encrypted database, so there is no database update. Backup copies the whole database, so it is included and restored.

**Part 2, as built (approved by the owner on 27 Dec 2026)**

Built on `feat/profile`, with no database update. The icon menu is ADR 0022, and what was settled while building is in `docs/mockups/README.md`, "Profile, as built". The menu was tried on the owner's phone first, with made-up links: it shows, and copies without opening Loopd.

Not Yet Verified: a real backup and restore on the phone with these answers (tested in code), an entry dragged to the home screen, and everything else on the phone. iOS: Not Yet Verified; the icon menu is Coming Soon.

**Part 1, PR A, as built (approved by the owner on 26 Dec 2026)**

Built on `feat/agenda` (database version 31: a task may have an amount, a category, a linked expense and a number of days or months). A payment is a task with an amount, and never money itself (ADR 0021). Existing tasks, repeats and reminders are copied as they are; the update is tested with old rows of every kind. What was settled while building is in `docs/mockups/README.md`, "Phase 12, part 1".

Not Yet Verified: the database update on the owner's own data, the 09:00 reminder and its Paid button on HiOS, the vibration, and everything else on the phone. iOS: Not Yet Verified.

**Part 1, PR B, as built (approved by the owner on 26 Dec 2026)**

Built on `feat/agenda-matching` (database version 32: a payment remembers its shop, whether its amount changes and what was paid; a new table keeps the expenses that are not a payment). The rules are in ADR 0021, and what was settled while building in `docs/mockups/README.md`, "Matching a payment".

- **The owner's two suggestions approved on 26 Dec 2026:** a SIP or PLI confirmation comes to the Review Inbox as a payment, asks for the account the first time and remembers it; and an expense typed with + closes a matching payment too.
- **Found while building:** a fund's SIP message gives the amount after the 0.005% stamp duty (₹1,749.91 for ₹1,750), so Loopd puts the duty back. Without that, the bank's debit and the Agenda would never match it.

Not Yet Verified: the database update on the owner's own data; the next real SIP and PLI message, and the bank's own debit for one, whose wording has not been seen; Looks Good on a notification, which closes the payment only when Loopd next opens; and everything else on the phone. iOS: Not Yet Verified.

**Part 1, PR C, as built (approved by the owner on 27 Dec 2026)**

Built on `feat/agenda-repeat` (database version 33: the debits the bank tells of, the answers to "Repeat?", and what was paid before a payment was added). The rules are in ADR 0021, and what was settled while building in `docs/mockups/README.md`, "\"Repeat?\" and the bank's row, as built".

Installed on the owner's phone on 27 Dec 2026, where it opened with no errors in its log.

Not Yet Verified: a real question, before enough months are saved; the next real ICICI message about a debit still to come, and its row on the phone. iOS: Not Yet Verified.

## Phase 14: started (30 Dec 2026)

**Purpose:** make Loopd safe to rely on every day, and release it as version 1.0. No new features. Phase 13 is only later ideas, so it is passed over.

**What was found while planning**

- The Loopd on the owner's phone is the test (profile) build, signed with the Mac's debug key. If that key is lost, no new build can update the app without removing it and its data.
- The release build is made and its permissions are checked, but no record shows it ever ran on the phone. Android shrinks its code, which can break parts that work in the test build.
- Export logs in More is still a placeholder. Loopd keeps no log on the phone yet.
- On a new phone, the first screen asks only for the name. Restore is found later, in More.
- `production` does not exist on GitHub yet.

**The parts,** in this order, one branch and pull request each:

| Part | What | Done when |
| --- | --- | --- |
| 1 | **A safe daily build.** Loopd's own signing key, passed on from the debug key so that it installs as an update; the release build in place of the test build; a second app id for the store build. The finished background test is removed from Loopd Spikes | The release build updates Loopd on the phone, with all data kept. The change of key is tried on the second app first |
| 2 | **The restore drill.** A real backup is restored into the second app, beside Loopd | Totals, tickets, notes and Vault files match, and Loopd itself is untouched |
| 3 | **First run.** After the name: start new or restore a backup, then one list of permissions, each with why it is needed. Purpose and drawings first | A new install can be set up without looking in More |
| 4 | **Export logs** (screen 10h, already drawn). A small log on the phone with times and events only, shared by the owner when something fails | An export holds no amount, name, digit or message text |
| 5 | **Speed and reading.** Today opens within 1.5 s; Money scrolls smoothly with 10,000 made-up payments in the second app; text at 130%, contrast and spoken labels on the main screens | Each is measured on the phone, and what fails is fixed |
| 6 | **The full phone check.** One checklist of everything still Not Yet Verified, in short sessions, and a 24-hour battery check. What the owner already uses daily is ticked by their word | Each line is Passed, Failed, or waiting for a real event |
| 7 | **Release 1.0.** README, decision records and a review of `TO-DO.md`; the version becomes 1.0.0 | The owner makes `production` from `develop` |

**Risks**

- **Part 1:** Android accepts a new key as an update only when the old key vouches for it. If the trial fails, Loopd is not touched. A backup comes first in any case.
- **Part 2:** the second app reads a copy of the backup folder, never the real one, because Loopd removes old backups by itself. The owner types the passphrase. A restored app would also send the same reminders, so it is removed after the drill.
- **Part 6:** some lines need a real refund, trip or bill day. They stay on the list and don't hold up the release.
- **Android's developer verification** reaches more countries in 2027. Google says installing over USB (`adb`) stays possible, which is how Loopd is installed. Registering is not part of this phase; part 1 comes first, so that a later registration uses the final key.

**The owner's answers (29 Dec 2026): yes to all five**

1. **The store build gets its own app id,** so it can sit beside Loopd for parts 1, 2 and 5.
2. **The signing key stays only on the owner's Mac,** with one safe copy elsewhere, not on GitHub. The owner makes the key and its password; Claude never sees the password.
3. **First run** as in part 3. It is drawn and approved before its code.
4. **Export logs** as drawn in 10h.
5. **Three small points:** exact alarms stay as they are now (Loopd asks for the permission); the iOS compile check runs once before each release; if the phone's key store ever fails, Loopd does not open and a backup is restored.

**Part 1, a safe daily build, as built (30 Dec 2026, `chore/release-signing`)**

- **Signing:** `tool/signing.sh` makes Loopd's key once, on the owner's Mac, and signs each build for the phone (ADR 0017).
- **The store build** is a separate app, Loopd Store, `com.pursoth.loopd.store`.
- **The background test** is removed from Loopd Spikes. The Spikes and Component gallery icons and buttons are only in test builds, so they leave the phone with this change.
- **Tried first** with Loopd Store and a throwaway key on the phone: the new key was accepted as an update, the data folder stayed, the encrypted data opened, and the old key was refused afterwards.
- **The two self transfer problems from Phase 4** are left as they are; the owner reports them if they come back (30 Dec 2026).
- **Installed on the owner's phone (30 Dec 2026)** with the owner's key, after a backup: the update was accepted, the data folder and permissions stayed, and the encrypted data opened. Approved by the owner the same day, after being asked to test the lock, Gmail, a backup and a payment SMS on the release build.
- **GitHub's checks failed for #149 to #151** because one generated file, `journey_reminders.g.dart`, was out of date. The app itself was right. #152 brought it up to date; the hand-over checks now always run the generator.

**Part 2, the restore drill (30 Dec 2026, `fix/profile-photo-backup`)**

- **How:** a new backup from Loopd was copied, and the copy restored into Loopd Store on the same phone. The owner typed the passphrase and compared the two apps.
- **Result (owner):** everything matched except the profile picture, which was missing. The backup had never included it.
- **Fix:** the picture's file now goes in every backup, like tickets and Vault files. A backup made before this restores without it. The drill was repeated with a new backup, and the picture came back (owner, 30 Dec 2026). Loopd Store was then removed from the phone.
- **Part 1** is merged (#154).
- **Part 2** is merged (#155).

**Part 3, first run, as built (30 Dec 2026, `feat/first-run`, mockups 31 to 31e, ADR 0024)**

- **Its use:** on a new phone, or after a restore, get everything Loopd needs from one place, without looking in More.
- **The name screen** also has "Used Loopd before? Restore a backup". It opens the restore sheet that More has.
- **Set up Loopd** opens once by itself, after the first name or after a restore, and stays in More. Seven switches, all on at the start (owner, 30 Dec 2026): Bank SMS, Notifications, Exact alarms, Battery: Unrestricted, Gmail alerts, Screen time and Weekly backup. One button then asks for each, in order. What was refused ends up off.
- **Loopd Store** has five: no Bank SMS and no Gmail.
- **The owner's phone, already set up,** is not asked. More shows how many are off.
- **New permission,** in both builds: asking Android to let Loopd run in the background. It gives no access to any data.
- **The owner's test (30 Dec 2026):** the first run in Loopd Store, and Set up Loopd from More in Loopd, passed on the phone.
- **Not Yet Verified:** the seven-switch first run with Bank SMS and Gmail on a real phone, the sheet after a real restore, and whether HiOS keeps Loopd awake longer with the battery Unrestricted.
- **Part 3** is merged (#156).

**Part 4, Export logs, as built (30 Dec 2026, `feat/export-logs`, mockup 10h, ADR 0014)**

- **Its use:** when something isn't working, the owner shares a small file that shows what Loopd did and when.
- **The log:** events and times only, on the phone, for 30 days. It is outside the database and never in a backup. It starts with this version, so earlier days are empty.
- **What is in it:** SMS and email checks with counts, reminders set and sounded, backups, Loopd and its database opening, the phone's make and model, what Set up Loopd has on, and the type and place of an error, crash, freeze or refused save, also when the screen already dealt with it (owner, 30 Dec 2026).
- **Export logs in More** opens a sheet: Today, 7 days or 30 days; four parts to include, with their line counts; a preview; and Share logs, which opens Android's share sheet with a plain text file (owner, 30 Dec 2026, in place of saving it to a folder).
- **No database change.** Android only; iOS: Coming Soon.
- **Not Yet Verified:** a real crash or freeze in the log, and the 30-day clean-up on the phone.

- **Part 4** is merged (#157).

**Loopd Tester, as built (30 Dec 2026, `feat/loopd-tester`, mockup 32, ADR 0017)**

- **Its use:** friends try Loopd on other phones and send back the file from Export logs.
- **A third build,** with its own app id, called Loopd on the phone and "Tester build" only inside (owner): everything the personal build has, including bank SMS, but no Gmail, so no internet permission, and no Share Loopd Tester row.
- **Share Loopd Tester,** a row in More in the personal build only, opens Android's share sheet with the tester app's APK. The APK is a file packed inside the personal build. It is never installed on the owner's phone, which has only Loopd (owner).
- **More is tidier:** Set up Loopd, Export logs and Share Loopd Tester are in a new last group, Setup and help (owner).
- Friends get it after part 6, the full phone check.
- **Not Yet Verified:** the tester app on any phone.
- **Loopd Tester** is merged (#158).

**Part 5, speed and reading, as built (30 Dec 2026, `feat/speed-and-reading`, database version 37)**

- **Its use:** Loopd opens quickly, stays quick after years of payments, and can be read with large text or by a screen reader.
- **Why it was slow:** for every payment, each spending total searched all payments for its refunds and split shares. Two indexes (`refund_of` and `split_of`) end that. No figure changes.

| On the Mac | 300 payments, before | 10,000, before | 10,000, now |
| --- | --- | --- | --- |
| Money's month | 85 ms | 4.5 s | 4 ms |
| Spending trends | 97 ms | 24.3 s | 20 ms |
| Card bills on Today | 244 ms | 31.4 s | 49 ms |

- **Opening is now measured:** Today writes `today_ready ms=` to the log the first time it shows its data, so a friend's log says it too. On the owner's phone, with the aim at 1.5 s: 1.9 to 2.0 s before, 0.6 to 0.8 s now.
- **10,000 made-up payments on the owner's phone,** in Loopd Store, removed right after (30 Dec 2026): Today opens in 0.8 to 1.1 s, and Money, the full month's list of 374 and Spending trends move smoothly (about 3 frames in 100 a little late in that list). Opening that list froze for 0.3 s, because every row was built at once; rows are now built as they are seen, and the slowest frame is 0.02 s.
- **Large text:** at 130% and 150%, the tiles in More, the Accounts banner and cards, the Vault's tiles, the hours in Screen time, and the SMS and Usage access sheets had cut or hidden text. Each now grows or scrolls.
- **Contrast (4.5:1):** all picture tests were measured. Spending trends, the small badges on cards, the Vault's PDF tile, the capture line's chips and a few small lines are changed (`docs/mockups/README.md`).
- **Spoken labels:** the main screens already had them. Added: a show's card and a ticket in the Review Inbox are read as one thing that opens, the Vault says how many documents a category has and when one expires, and a sheet's empty space is no longer read out as a button.
- **`test/app/reading_test.dart`** keeps the main screens at 130% and 150%, in both themes.
- **Part 5** is merged (#159).

**Part 6, the full phone check, started (30 Dec 2026, `fix/phone-check`)**

**Paused the same day (owner):** what is left of the plan comes first, then the full phone check and release 1.0.

- **Phase 15 is dropped** (revision 3.9): widgets are postponed and the floating bubble is removed.
- **Add expense in the icon's menu,** built the same day (ADR 0022): hold Loopd's icon and tap it. It is for cash, which Loopd can't detect. App lock still asks. Not Yet Verified on the phone.

- The checklist and its results are in `docs/phone-check.md`: five short sessions, what the owner uses every day, and what waits for a real event.
- **Fixed on the way:** the tab bar no longer runs off a narrow phone with a large display size (an old known problem from Phase 3). `test/app/reading_test.dart` now also runs 320 wide.

## Phase 13: the owner's later ideas (finished 31 Dec 2026)

The owner's answers (30 Dec 2026), one branch and pull request for each part:

1. **Where did I park.** One tap on Parked here saves the place and time; a photo is optional. The location is asked for only while Loopd is used. Today's card has Open in Maps and Found it. Drawn in rounds 70 to 77 and approved on 30 Dec 2026. Built on `feat/where-did-i-park` with no database update (ADR 0025), and approved on 30 Dec 2026. After the owner's first try, turning the location on was added: coming back to Loopd finds the place by itself. **Not Yet Verified:** how near the place is and how long it takes, outside and in a basement, and Open in Maps, all on the owner's phone. iOS: Coming Soon.
2. **Decide for me.** Type "dosa or biryani" in the + line and Loopd picks one, with Again. No new screen; nothing is saved. The write-up is agreed (30 Dec 2026): it picks on a tap, Again may repeat an answer, and it uses Parked here's colour. The deck animation is chosen (round 78), with the dark card lit from below (round 79, approved 31 Dec 2026). Built on `feat/decide-for-me`, with no database change and no new permission. It reads "dosa, biryani or idli" and "should I walk or take the bus"; a line with an amount stays an expense, and a task or a note stays what it is. Approved by the owner on 31 Dec 2026, after it was installed on their phone, and merged (#162).
3. **One photo a day is dropped** (owner, 31 Dec 2026), before any write-up or drawing.
4. **The hotspot card is dropped:** Android's hotspot settings can usually show that QR already.

## The owner's list before the full phone check (31 Dec 2026)

Fixed and changed before the phone check. The owner tests everything on the phone in one go, once all the points are done (31 Dec 2026), so nothing here is tested on the phone yet. A point marked "ask" waits for the owner's answer, and one marked "draw" for approved drawings.

| # | Point | Where it stands |
| --- | --- | --- |
| 1 | A refund that comes after the bill is made lowers that bill while it is owed; in View expenses and in Money it sits inside its purchase | Built on `fix/card-bill-refunds` |
| 2 | Today's card said money was left on a bill paid in full | The same cause as 1, built with it |
| 3 | Share resume no longer asks for the fingerprint. Opening or choosing the resume still does | Built |
| 4 | Screen time's loading shapes match the page | Built |
| 5 | Notes: Copy takes the content without the title | Built |
| 6 | The Agenda opens on Later when Today is empty and Later is not | Built |
| 7 | Dues: pick the friend already saved when a message spells the name a little differently; with two or more matches, use the message's name | Built |
| 8 | Each bank account's own UPI ID and QR, to share (not cards). The owner types the UPI ID and Loopd makes the QR (owner, 31 Dec 2026) | Built (rounds 81 to 92), with sure self transfers no longer asked about |
| 9 | Today's card bills: a swipe that starts in the middle of the card works too | Built |
| 10 | A long-pressed note is edited in the same window; a tap outside a picked note lets it go | Built |
| 11 | Opening a ticket from Today is smooth, without a jump through the Tickets tab | Built |
| 12 | Only the owner's own spending counts: a split bill counts their share, and family payments were already left out. The card's bill keeps the full amount | Built, on Claude's reading of the owner's answer: to be confirmed at the hand-over |
| 13 | The Billing date tile under an opened card says the date twice | Built (round 85) |
| 14 | Loopd's icon changes for festivals, Tamil ones first. If the icon can't change well on the owner's phone, the festival look goes inside Loopd (owner, 31 Dec 2026) | Built with all 14 icons (round 92); whether the phone's home screen handles the change is Not Yet Verified |

**1 and 2, the bill (`fix/card-bill-refunds`, no database change)**

- **What was wrong:** a refund came off the bill of the day it came back (owner, 29 Dec 2026). The bank had already lowered the amount to pay, so the bill paid in full still showed the refunds as left to pay, and the bill running now was too low by the same amount.
- **Now:** payments and refunds are taken in the order they came. While the last bill is still owed, a refund comes off it, and only the rest off the next one. Once it is paid, or for something bought on the bill running now, a refund stays with the bill running now. A bill marked as paid takes only the refunds that came before its last payment.
- **One total:** Today's card, its notification, the wallet and View expenses all use the same bill (`CardBills`).
- **In View expenses, Money and Show all**, a refund whose purchase is in the list has no row of its own; the purchase's row says "₹400 refunded" (`SpendingReport.listed`). A refund whose purchase is in another month or on another bill keeps its own row, so the list always adds up.
- **Edit expense** lists each refund of the purchase; a tap opens Edit refund, to change or delete it.
- Every spending total stays as it was.

**3 to 7 and 9 to 12 (no database change)**

- **3:** only Share lost the lock. The one-time "Share a readable copy?" question stays.
- **5 and 10, notes:** a tapped note shows Pin, Share, Copy and Delete; a tap on empty space lets it go. A long press opens the whole note in its window, and everything is edited there: title, words, rows, the text or checklist switch and the colour, saved as you type. The Edit buttons are gone, and the sheet is only for a new note. A checklist is copied one line a row, with ☐ or ☑. Closed empty, a note is deleted, with Undo.
- **6:** the choice is made once, when the Agenda opens. After that the view never changes by itself.
- **7:** by whole words, as the owner's own name is matched (`personNamed`). "MEENA R" picks a saved "Meena Prakash"; with a "Meena Suresh" saved too, it stays "Meena R". Joined words ("MEENAPRAKASH") don't match. Change on the person row still picks anyone.
- **9:** let go past about a third of the card, or with a flick, and it goes to the back, as other slides in Loopd do.
- **11:** the ticket slides over Today and Back returns there. A trip's Book by row in the Agenda does the same.
- **12, split bills:** only the owner's share is spending, from the start, in Today, Money, categories, shops and trends (this replaces the rule of 20 Dec 2026). What friends pay back, or a share written off, changes no spending. A card's bill, and its View expenses, count the whole bill. No saved data changes, so older split bills follow it too, and past months can show less.

**8, UPI IDs and QR, and self transfers (database version 38)**

- **My QR** is on an opened bank account's card, never on a credit card. The first time, the UPI ID is typed on the card itself. After that the card shows its QR, which any UPI app can scan; the person paying types the amount. A swipe goes to the next bank that has an ID.
- **More than one ID for a bank:** a tap on the ID opens the sheet with the black and gold cards. The one picked is shown first from then on. A slide left deletes one, with Undo.
- **Copy** copies the ID. **Share** sends a picture of the card with the ID as text.
- UPI IDs are in the encrypted database and the backup, and are never logged.
- **Self transfers:** see ADR 0007, "A sure self transfer is not asked about".

**13, the billing date:** an opened card shows how the bill running now grew day by day, when it closes, what it comes to at this pace (from the third day) and the last bill's total. A card with no billing day shows what was spent this month, as before.

**From the owner's phone test, 1 Jan 2027 (database version 40)**

- **Notes:** the day is at the bottom left of a card, and Copy at the bottom right of a text note. A checklist is copied from its window. The six colours stay, and a rainbow dot beside them opens a round colour wheel for any other colour (instead of six more dots). A ticked row is struck out gradually, then slides to the bottom.
- **My QR:** the word UPI is gone from the bank card and the QR card. An ID added later doesn't replace the one picked. The light passes over each card as it comes to the front. The ID cards are lower.
- **Lending or borrowing** must say what it was for, and Save waits for it. The separate note is gone there; one already saved is kept, and money back still has its own.
- **The New Year icon did not come at midnight:** Loopd was open then, and HiOS holds back the two-hourly check. A festival's midnight is now an alarm clock, and a change that is due while Loopd is used comes 10 minutes after it is left (ADR 0026). Checked on the owner's phone on 1 Jan 2027: the New Year icon came 10 minutes after Loopd was left. The midnight alarm itself is Not Yet Verified (next: Pongal, 15 January).
- **Spending trends on the 1st:** four minutes of January were set against all of 1 December ("Food is down"). On the 1st nothing is compared now; it starts on the 2nd. The average shows from two whole months, as one month's average is only that month.
- **Train tickets (39):** three skies by when the train leaves, the station signs, the coach and the berth lit, a seater coach, and To book as its own list (`train_ticket.dart`). A seater's window shows only when the PDF says WINDOW SIDE.
- **Bus tickets (39):** the bus on its road, its number plate, and the bus from above with the seat lit (`bus_ticket.dart`, and the seat plans in `bus_plans.dart`). A bus ticket now keeps its class of service and every seat. Still to come from the owner: screenshots of AC Sleeper, Non AC Sleeper and AC 3×2.
- **One person's loans (38g):** one line for each What for, opened to its times (`loan_reasons.dart`). Money back still goes to the oldest loan first, unless another is picked.
- **Tests that failed on 1 January** or in the first hours of a month now use a fixed day.

**14, the icon (ADR 0026):** on the day only, for New Year, Pongal, Republic and Independence Day, Valentine's Day, Ramzan and Bakrid, Tamil New Year, May Day, Vinayagar Chaturthi, Teachers' Day (5 September), Ayudha Pooja, Deepavali, Halloween, Karthigai Deepam and Christmas. The moving dates are in for 2027 only; 2028's go in when Tamil Nadu's list is out.

**The owner's list after #164, 1 Jan 2027 (`fix/notes-tickets-splash`, no database change)**

Merged (#165):

- Notes: Pin at the top right and Copy at the bottom right of a card; a note's window has only Share and Delete; a long press opens it after 0.3 s.
- Add item stays in view above the colours in a long checklist, and each item added is followed by the next (40a and 40b).
- Everything around a ticket takes the ticket's own colour, not purple.

- 14 moving opening screens, one for each festival icon (rounds 97 and 98, group 41, ADR 0027). Each plays when Loopd is opened from its icon that day, for about 3.5 seconds; a tap ends it. Other days stay as they were.

**Voice, before release 1.0 (owner, 1 Jan 2027; `feat/voice`, ADR 0028)**

- **Its use:** say an entry in English or Tamil instead of typing it. Loopd shows what it understood, and nothing is saved without Save.
- **The owner's choice:** online speech. A spoken entry may go to an online service; card and bank details must not. Offline speech (TinyASR, or Android's own) was looked at and not chosen.
- **How:** the phone's speech app (Google's), online. It is free and has no key. Loopd sends it only the language, and its own network rule stays as it is. That app closes the microphone at each short pause, so words were lost (owner's phone, 1 Jan 2027). Loopd now keeps the microphone open itself and hands it the sound as one long session. It ends about a second after the last word, after 7 seconds with nothing said, or on Stop. This needs the microphone permission, asked the first time. What was heard is never logged.
- **Part 1, built:** the floating bar with four tabs and the mic, More on Today's top row, the listening screen with Save and Edit, Which amount?, and what shows when it can't (canvas group 42, round 102).
- **While you speak (owner, 1 Jan 2027):** the capture line's chips show under the words as they are understood, and the light takes that entry's colour.
- **Part 2, built (`feat/voice-review`, approved by the owner on 1 Jan 2027):** Review by voice, and Speak from the icon's menu and a quick settings tile (canvas 42e to 42g).
- **Review by voice, its use:** clear a waiting card without finding and sliding it. "ரிவ்யூல card bill accept பண்ணு" or "delete the 500 payment" names one card by its amount, its shop, its category or what it is. One clear match opens the Review Inbox with that card in front, and it goes as if it was slid, with the same Undo. Two or more, or a name heard a little wrong, are shown to tap. A card that needs a look opens instead. Nothing that fits says so. There is no "accept all", and the amount is always the message's own.
- **Clear all (owner, 1 Jan 2027):** "clear pending review", "is there anything in review, please clear it" or "ரிவ்யூ எல்லாம் கிளியர் பண்ணு" deletes every waiting card at once, with one Undo, and saves none of them. Two messages that may be one payment stay, as one may be real spending. Money that came in has no slide, and can be deleted by voice too.
- **What is never done by voice:** "don't accept" and "அக்செப்ட் பண்ணாத" do nothing, and "save 500 for petrol" is still a new entry. A card bill is accepted as not spending; one that only looks like a bill by its amount is still asked about.
- **How the phone writes them:** 30 such commands were said by a computer's voice on the owner's phone. "Accept" is also written as "except", and "card bill" as "கார்பில்" or "call Bill" (`packages/command_parser/lib/src/review.dart`).
- **Not Yet Verified (part 2):** the owner's own voice for these commands, the tile in HiOS's quick settings, and both from the lock screen. iOS: Coming Soon.
- **Tickets by voice, built (`feat/trip-by-voice`, approved 1 Jan 2027):** "Tatkal ticket podanum naalaiku" and "நாளைக்கு தட்கல் டிக்கெட் போடணும்" plan a trip, where the day said is the day to book and travel is the day after; AC when said, else Non-AC; for General and a bus the day is the travel day. The places are read when said ("Chennai to Madurai", "சென்னையிலிருந்து மதுரைக்கு") and can be empty. It is shown first, then saved with Undo; Edit opens Plan a trip filled in. Loopd only plans and reminds: the owner books it. The rules are in `packages/command_parser/lib/src/trip.dart`, and "naalaiku", "naalanniku" and "innaiku" now count as days in tasks too.
- **A planned trip without its places (owner, 1 Jan 2027):** it shows as "Tatkal ticket", "To MADURAI" or "From CHENNAI" in Tickets, its page and its reminder. A ticket still needs both.
- **How the phone writes tickets:** 24 lines, 12 English and 12 Tamil, were said by a computer's voice through the owner's phone. "Tatkal" is also written "Utkal", "தக்கல்", "தற்கால்" and "சகால்", and these are read before "ticket". Of the 24, 19 became the trip that was said. In the others the phone lost the day (2), or "AC" (1), or there was no day to lose (1, asked for), and "remind me to book Tatkal" stays a task (1).
- **Not Yet Verified (tickets by voice):** the 11:00 reminder for a trip saved by voice. The owner's own voice worked for a Tatkal ticket (1 Jan 2027). iOS: Coming Soon.
- **With it (owner):** Today's tickets are one stack, like the cards waiting for confirmation.
- **The owner's voice test (1 Jan 2027, 17 made-up lines):** Tamil was heard better than English. The amount was right in 7 of 8 Tamil lines and 4 of 6 English ones. Google mostly writes numbers as digits, but not always, so Tamil number words are read too.
- **Tamil in the line, as built:** spending, loans, money back, tasks, notes and a few questions, with English words in Tamil letters, names matched by sound, and days and times (`packages/command_parser/lib/src/tamil.dart`). Money borrowed is not read. "Sorry" and a second amount corrects the first.
- **What it was for (owner, 1 Jan 2027):** a loan's reason and a payment's note are never in Tamil letters, so the same reason is always written the same: known words in English, others in English letters. Tasks and notes keep the words as said.
- **From the owner's second test (1 Jan 2027):** "is there anything pending in review" is answered in place, typed or spoken, with what waits. "I gave" and "I lent" are read, also when "lent" is heard as "length" or "learnt". Switching the language while it listens no longer says "No internet".
- **Say the rest (owner, 1 Jan 2027):** when something is missing, such as a loan's reason, the entry stays and only that is said. A whole new entry takes its place. Words after "for" are the reason, also when an account has that name.
- **Open (owner, 1 Jan 2027):** "open screen time" opens that page of Loopd (Today, Money, Spending trends, Dues, Tickets, Shows, Notes, Agenda, Review, Vault, Screen time, More); any other name opens that app on the phone. A question is still answered in place. Spoken or typed, in both languages.
- **Misheard names (owner, 1 Jan 2027):** 91 commands were said by a computer's voice through the owner's phone. The speech app writes "or" as "aur", "I lent" as "Island", "250 to" as 252 and a page's name as other words, and it ignores a list of expected words. So a command is a topic with an action in any order, all four guesses of the speech app are read and the one that makes most sense is used, and known mishearings count only after "open" or in a question (`packages/command_parser/lib/src/open.dart`). An app on the phone comes before a guessed page.
- **When it was paid (owner, 1 Jan 2027):** a day without a time is at 10:00 am; no day is now. A day and a time now also go into a loan and money back.
- **Checked on the owner's phone with a computer's voice (1 Jan 2027):** its speech app takes the sound from Loopd and listens through pauses of up to 1.5 seconds in one session.
- **Not Yet Verified on the phone:** the owner's own voice, other phones' speech apps, Tamil entries, and how smoothly the light moves.

**Reminder times and two small changes (owner, 2 Jan 2027; on `feat/ringing-reminders`, no database change)**

- The card bill reminder comes at 11:30 am, a document's a month before it expires, and a Tatkal one 10 minutes before booking opens (`docs/mockups/README.md`, "Small changes").
- More on Today is three lines, and a planned trip no longer asks for From and To.
- **Not Yet Verified:** the three times on the owner's phone. iOS: Not Yet Verified.

**Reminders that ring (`feat/ringing-reminders`, approved by the owner on 2 Jan 2027, no database change, ADR 0008)**

- Tasks with a time, payments, card bills, documents and tickets to book ring like an alarm for a minute, also on silent, with Snooze, Stop, and Done or Paid (canvas group 43, round 104). Trains, buses, shows, payments to confirm and the daily summary stay notifications.
- Snooze is 10 minutes. A Task reminders setting saved earlier is kept.
- **On the owner's phone (2 Jan 2027):** a task rang over the locked screen, full screen and with its sound.
- **The first ticket to book (2 Jan 2027) rang on time,** with its strip, but tapping the strip closed Loopd: the alarm screen hid the phone's bars before its window was ready. The strip's Stop was also white on white, because HiOS's dark mode lightens dark words; its dark words are pictures now, as on the ticket cards. Both are fixed.
- **After it (owner, 2 Jan 2027):** the alarm opens full screen also while the phone is in use, with Android's "Display over other apps" turned on in Set up Loopd, and the ordinary notification comes only when nobody stopped the alarm.
- **Another app's notification silenced the alarm (owner, 2 Jan 2027):** Android plays one notification sound at a time. The alarm screen now plays the sound itself.
- **Tested by the owner on their phone (2 Jan 2027):** full screen over another app, one notification, the sound through another app's message, and Snooze.
- **Not Yet Verified:** two alarms at once, and a card bill and a document on their real day. iOS: Coming Soon.

**What is left to pay, in Later, and the Agenda on Today (`feat/payments-ahead-card`, approved by the owner on 2 Jan 2027, no database change)**

- The next 30 days card says what is left, how much was paid, and shows each payment by its icon, name and day. A paid one keeps its place with a green tick until its due day passes (canvas group 44, round 105).
- The Agenda card on Today is a line of circles that turn into green ticks, with "3 left today" above it (canvas group 45, 45a, round 106). Its rows and their order are as before.
- **Not Yet Verified:** both cards on the owner's phone. iOS: Not Yet Verified.
