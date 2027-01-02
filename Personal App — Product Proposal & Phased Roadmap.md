# Personal App — Product Proposal & Phased Roadmap

Nov 16, 2026 · @Pursoth · Revision 3.9

## Summary

This is revision 3.9 of the proposal (Phase 15, widgets and the floating bubble, dropped, 30 December 2026; revision 3.8 chose Phase 12 and removed investments, 26 December 2026; revision 3.7 moved recurring payments to Phase 12). It keeps revision 2's scope, folds in every decision from six rounds of design review on the mockups ([docs/mockups](docs/mockups/README.md)), adds your answers of 16 November (cash, reminder times, the capture sheet and your phone), and records the architecture agreed in Phase 0A (section 13). It describes an Android-first, offline personal app built on capture, confirm, remember, with nine core modules and no paid or cloud dependency of any kind. Its one use of the internet is fetching your bank alert emails from your own Gmail, in the personal build only.

- **Modules.** Today, Expenses, Lending, Travel, Notes, Tasks, Document Vault, Digital Wellbeing and an offline assistant. Notes, Tasks and the Vault are core, not deferred.
- **Navigation.** Five tabs: Today, Money, Tickets (called Travel until 28 December 2026), Planner (Notes and Agenda) and More (Vault, Screen time and settings).
- **Expenses.** Three payment methods: UPI, Credit Card and Cash. A credit card paid by UPI QR counts as Credit Card. Loopd records spending only: it keeps no bank balances and no Cash in hand (owner, 23 November 2026). Accounts and cards are added from a sheet with a searchable bank list.
- **SMS detection.** Feasible on Android in a build you install yourself. Every detected payment becomes a card you confirm, and nothing is saved until you do. Unclear items get a single Review button instead of half-filled choices. Google Play approval is not assumed, and iOS has no equivalent. Banks are stopping SMS for small payments, so the personal build fetches their alert emails from your Gmail, read-only, when Loopd starts and when you pull Today down (Phase 6, added 8 December 2026; changed to fetching in revision 3.5).
- **Lending.** Money lent to friends, with no due dates or overdue state. Money you borrowed and pay back comes in Phase 11 (19 December 2026).
- **Travel.** A trip list with train and bus filters, ticket details that match the real railway and bus SMS, and one notification counted from departure: a lock-screen ticket 15 minutes before departure that stays until you press Done (owner, 12 December 2026; the reminder 2 hours before is removed).
- **Digital Wellbeing.** Feasible on Android through usage access. Not currently feasible on iOS.
- **Assistant.** One input in the capture sheet that shows what it understood as chips, plus fixed questions answered from your own data. No AI service of any kind.
- **Platform.** Android 15 (API 35) is the minimum. iOS keeps compiling, and everything on it is marked Not Yet Verified because there is no iPhone to test on.
- **Plan.** Fifteen phases, 0 to 14 (Phase 15 was dropped on 30 December 2026): bank email alerts became Phase 6 on 8 December 2026. On 26 December 2026 Phase 12 became your new picks, starting with repeating payments, investments were removed, and a Phase 13 of later ideas was added. The first is an architecture discussion and the folder structure, then native spikes on your phone. Money with SMS capture at day 39, the full core at day 91, your Phase 11 picks at day 101, then Phases 12 and 13 (not sized), and Android v1.0 7 days after them. There are no deadlines; the days only size the work.
- **Postponed.** Multi-device sync and the other postponed ideas are listed in TO-DO.md and have no time in the roadmap.
- **Architecture.** Feature-first Flutter with Riverpod and go_router, a double-entry ledger in Drift on SQLCipher, Tink encryption with Keystore-protected keys, Kotlin in the app's own Android project, and a resumable encrypted backup (section 13).
- **From you.** Open points in section 19: the architecture choices still pending.

## 1. What changed

### Revision 3.9: no widgets and no floating bubble

| Area | Revision 3.8 | Revision 3.9 (owner, 30 December 2026) |
| --- | --- | --- |
| Home-screen widgets | Phase 15 | Postponed (TO-DO.md). Notifications, reminders and Today already do their work, and a widget shows its figures outside App lock |
| Floating bubble | Phase 15 | Removed (TO-DO.md). It needs an overlay permission and a permanent notification |
| Add expense | From the + button | Also in the menu on Loopd's icon, for cash, which Loopd can't detect |
| Order of what is left | Phase 14, then 15 | Phase 13 (finished on 31 December 2026; One photo a day dropped), then Phase 14's full phone check and release 1.0 |

### Revision 3.8: Phase 12 chosen, investments removed

| Area | Revision 3.7 | Revision 3.8 (owner, 26 December 2026) |
| --- | --- | --- |
| Phase 12 | Investments and recurring payments | Your new picks, in five parts: repeating payments, a profile sheet, show tickets, and a background test. Job mail alerts, the fifth, were dropped on 29 December 2026 because that test failed |
| Repeating payments | In a section under More, with Investments | In the Planner: a task with an amount is a payment. The Tasks list is now called Agenda |
| Investments | Phase 12 | Removed (TO-DO.md). A SIP, PLI or APY is only a repeating payment |
| Phase 13 | Hardening and release | Later ideas, not scheduled: Where did I park, Decide for me, a hotspot card, one photo a day |
| Hardening and release | Phase 13 | Phase 14 |
| Widgets and the floating bubble | Phase 14 | Phase 15 |
| Other ideas of 19 December | To choose from in Phase 12 | Postponed (TO-DO.md) |

### Revision 3.7: recurring payments move to Phase 12

| Area | Revision 3.6 | Revision 3.7 (owner, 19 December 2026) |
| --- | --- | --- |
| Recurring payments and upcoming debits | Phase 11, part 3 | Phase 12, in the section under More beside the Vault and Screen time, with Investments; not on the Money tab. Repeats include every N days, for a prepaid SIM recharge (often 81 to 84 days) |
| Phase 11 | Six parts | Five: a ticket from its PDF (done), spending trends (done), money you owe, split a bill and shop history |
| Designing a part | | Each part starts with its purpose, the use of each screen and what each screen carries, agreed with you before anything is drawn; nothing is added beyond that |

### Revision 3.6: Phase 11 chosen, investments moved up

| Area | Revision 3.5 | Revision 3.6 (owner, 19 December 2026) |
| --- | --- | --- |
| Phase 11 | Optional enhancements: budgets, spending trends, recurring items, upcoming debits, a ticket from an image | Your picks, in this order: a ticket from its PDF or a photo; spending trends (month by month, categories this month against last, spending by weekday); recurring items and upcoming debits; money you owe; split a bill; shop history |
| Budgets | Monthly and category budgets with alerts | Removed: no limits |
| Money you owe | Postponed in TO-DO.md | In Phase 11, as the mirror of Lending, with no due dates |
| Investments | Phase 14, after widgets | Phase 12, straight after your Phase 11 picks, with more ideas to choose from when it starts |
| Hardening and release | Phase 12 | Phase 13 |
| Widgets and the floating bubble | Phase 13 | Phase 14 |
| Ideas not taken | | Exporting expenses as a file and a monthly report as a PDF are not wanted now; importing a bank statement is removed |

### Revision 3.5: bank emails fetched from Gmail

| Area | Revision 3.4 | Revision 3.5 (owner, 8 December 2026) |
| --- | --- | --- |
| Why | | Reading Gmail's notification (ADR 0018), built as Phase 6, part 2 (#94), was not reliable on your phone: with the phone locked, after Gmail was swiped away, or with another account open in Gmail, no notification came, so there was nothing to read |
| Bank emails | Read from the mail app's notification | Fetched by Loopd from your Gmail over IMAP, read-only, when Loopd starts, when you pull Today down and when you tap Check now (owner, 13 December 2026; until then also each time Loopd came back). Only emails from your banks' alert addresses, and only those that arrive after you connect the mailbox (ADR 0019) |
| Sign-in | None | A Gmail app password for each alert email, made in your Google Account (it needs 2-Step Verification) and kept encrypted on the phone, never in a backup |
| Network | None | The personal build asks for the internet permission, and connects only to `imap.gmail.com` and, for a show's movie picture, BookMyShow's and District's own servers (28 December 2026, ADR 0023). The store build stays offline. Dart still has no networking package |
| Notification reading | Allowed for bank alert emails | Removed again, with its setup sheet (E1 to E5) and the Bank emails switch |
| Kept | | The alert email on accounts and cards, the email templates for your banks, one card for an SMS and its email, and paste or share of an email |

### Revision 3.4: bank email alerts

| Area | Revision 3.3 | Revision 3.4 (owner, 8 December 2026) |
| --- | --- | --- |
| Why | Every payment sent an SMS | Banks are stopping SMS for small payments. You reported an RBI change: no SMS below ₹500, already at some banks and at others from January 2027 (not checked against the RBI's own text). The banks still send an email for each payment |
| Bank emails | Not used, because they need the internet | Read from the notification your mail app shows, on the phone, with no internet, no Google login and no server. The same parser and Review Inbox card as an SMS |
| Notification reading | Removed with the other SMS access techniques | Allowed for bank alert emails only, in the personal build only. SMS are still never read from notifications |
| Accounts and cards | Bank, nickname, last digits, default | An optional alert email on each account and card |
| Roadmap | Fourteen phases; Planner was Phase 6 | Fifteen phases. Bank email alerts is the new Phase 6, and Planner and every later phase move up by one (Planner is Phase 7, investments Phase 14) |
| Order of work | | Phase 6 starts with a proof of concept in Loopd Spikes on your phone. The rest is built only if it passes |
| The plan you shared | | It used Firebase, Gmail and Outlook APIs and a cloud server. It was not used, because Loopd has no internet permission and it would put a key to your whole mailbox on a server |

### Revision 3.3: spend only

| Area | Revision 3.2 | Revision 3.3 (owner, 23 November 2026) |
| --- | --- | --- |
| Money tracked | Spending, income, transfers, card bills, bank balances and Cash in hand | **Spending only**, because bank balances would not stay in step with the real bank |
| Cash | One Cash in hand balance with Update cash | A payment method for recording what you spent |
| Other bank SMS | ATM, transfer, salary and card bill messages recorded as money | They come to the Review Inbox, where you dismiss them or correct them into an expense |
| Accounts and cards | A list with balances planned | A wallet of cards: each card's spend on its bill running now, Cash this month, bank accounts no amount (screens A1 to A4) |
| Card bills | Payments recorded | A due day on each card and a reminder on that day; payments are not recorded |

### Revision 3.2: the architecture agreed in Phase 0A

| Area | Revision 3.1 | Revision 3.2 |
| --- | --- | --- |
| Native code | One in-repo plugin | Kotlin in the app's own Android project, with one typed Pigeon interface and per-flavour source sets |
| Notifications | A scheduling package plus Kotlin | Own Kotlin for alarms and notifications; the Dart reminder engine works out the schedule |
| Background work | Event-driven, no detail | A short-lived headless Flutter engine started by WorkManager, and only one copy of the app writing the database at a time |
| Ledger | Paise, totals computed when read | A double-entry ledger with signed postings, stored payment method, refunds linked to originals, opening and verified balances, edit history and undo (section 13) |
| SQLCipher | SQLCipher | The SQLCipher build bundled by the `sqlite3` Dart package; SQLite3MultipleCiphers in SQLCipher 4 mode as the documented fallback |
| File encryption | AES-256-GCM per file, keys wrapped in the Keystore | Tink streaming encryption (1.24.0), a derived key per file; `AndroidKeysetManager` is not used |
| Backup | One encrypted archive | A versioned index file plus parts, resumable after interruption, read back before it counts, never overwriting the last good backup |
| iOS encryption | Not Yet Verified | Backup and vault encryption are Coming Soon on iOS: they need iOS crypto work, Tink C++ first |
| Name | Not chosen | **Loopd**, from the app's capture → confirm → remember loop. App id `com.pursoth.loopd`, Dart package `loopd` |
| Effort | v1.0 at day 93 | v1.0 at day 96: one day each added to Phase 0B, Phase 2 and Phase 7 |

### Revision 3.1: your answers of 16 November

| Area | Revision 3 | Revision 3.1 |
| --- | --- | --- |
| Cash | Not recorded | A third method, **Cash**, spending from one **Cash in hand** balance. An ATM withdrawal moves money from a bank account to Cash in hand after you confirm it. "Update cash" corrects the balance |
| Travel reminder times | Stages 1 and 2 at 19:00 the evening before and 07:00 | One notification, counted from departure: the ticket 15 minutes before (owner, 12 December 2026; from 7 December 2026 also a reminder with a countdown 2 hours before, and until then four stages at 24 hours, 12 hours, 3 hours and 15 minutes). No travel time setting |
| Task reminders | Morning summary at 08:00 | A daily summary of overdue and today's tasks at a time you choose. Quiet hours apply to tasks only |
| Capture sheet | Open point | Stays on every tab, to be confirmed once the sheet is designed and tested |
| On-device AI text features | Open point | Not built |
| Your phone | Unknown | Tecno Pova Curve 5G |
| Your time | Hours a week asked | No time limit. Estimates size the work; they are not deadlines |
| Effort | v1.0 at day 92 | v1.0 at day 93: one day added to Phase 2 for cash |

### Revision 3: decisions from the design review

Each row comes from the owner's review of the mockups between 14 and 16 November 2026. The round-by-round record is in [docs/mockups/README.md](docs/mockups/README.md).

| Area | Revision 2 | Revision 3 |
| --- | --- | --- |
| Tabs | Today, Money, Travel, Notes, Vault | Today, Money, Tickets (Travel until 28 December 2026), **Planner**, **More**. The Vault, Screen time and all settings live in More |
| Today header | Wellbeing and Settings in the corner | Wellbeing and a light or dark **theme switch**. Settings moved to More |
| Review on Today | One card with a link to the inbox | A stack of cards with a count badge ("4 New"). Tapping the stack opens the Review Inbox, which plays the opening animation |
| Unclear detected items | "Choose" in the field and a disabled Looks Good | An orange border and a single orange **Review** button. No pickers on the card |
| Deleting a detected item | Only "Not a transaction" inside Review | A red **delete** icon on every card, with Undo |
| Credit card paid by UPI QR | Would read as UPI | **Credit Card**, shown as "paid by UPI QR". The SMS rule checks for a card before UPI markers |
| SMS sender | Bank from the header | Matched on the six-letter bank code (for example YESBNK). The two-letter prefix is ignored |
| Add expense and transaction details | Two screens | **One shared form** with an add mode and a review mode, and one green "Save ₹amount" button. It opens as a tall sheet, not a page (owner, 18 Nov 2026) |
| Accounts | Active or archived | No archived state. Added from a **sheet** with a searchable bank list and a live card preview |
| Categories | Default set, editable | Managed from More in a sheet: name, twenty-five colours and twenty-five icons, none shared between categories; ones you added can be deleted, their expenses moving to Misc or another category |
| Lending | Due and overdue repayments | **No due dates** by default. Today shows what is still out and what came back |
| Travel | A ticket screen | A **trip list** with All, Train and Bus tabs, and separate train and bus ticket details |
| Notes | Folders, plain cards | **No folders**. Colour cards in two columns; tap shows Pin, Edit and Delete |
| Tasks | Today, Upcoming, Completed | Today shows only overdue and today. Adding a task or note uses a sheet |
| Task reminders | Lead time | Also snooze length, a morning summary and quiet hours |
| Settings screens | Not designed | Backup & restore, Task reminders and Export logs screens, and animated switches |
| About screen | Phase 11 | Postponed to TO-DO.md |
| Minimum Android | Not stated | Android 15 (API 35) |
| First phase | Foundation and spikes; folder structure left out of the plan | **Architecture discussion and folder structure first** (Phase 0A, no phone needed), then the native spikes (Phase 0B) |
| Effort | v1.0 at day 86 | v1.0 at day 92 |

### Revision 2: from the original proposal

Every decision in your final instructions is applied below. Rejected features are gone from the scope, architecture, phases and estimates, not parked.

| Area | Original proposal | Revision 2 |
| --- | --- | --- |
| Modules | Money, People, Trips, optional AI assistant | Nine core modules: Today, Expenses, Lending, Travel, Notes, Tasks, Document Vault, Digital Wellbeing, offline assistant |
| Payment methods | Cash, bank, card and wallet accounts | Only UPI and Credit Card, each with multiple accounts or cards, nicknames, last four digits and a default |
| SMS capture | High-confidence matches saved automatically with Undo | Every detected transaction shows a card in the Review Inbox: slide it right to save, left to delete, or tap it to review (owner, 28 December 2026). Nothing is saved without your confirmation |
| Final travel reminder | 30 minutes before departure, cleared at arrival or by "Journey started" | 15 minutes before departure, stays until you press Done, never cleared by the clock |
| Assistant | Claude API behind a proxy with a spending cap | Offline and rule-based only. No AI API, no proxy, no key, no usage metering |
| Grammar fix, rewriting, free-text summaries | Core assistant features | Removed. They need a language model |
| Parser Health and Reminder Health screens | Planned in Settings | Removed. Digital Wellbeing takes their place as a real feature |
| Global Search | Enhancement | Removed |
| Home-screen widgets | Phase 6 | Final phase |
| Floating bubble | I advised against it | Included in the final phase as an opt-in, with its cost stated |
| Multi-device sync | Future | Postponed in TO-DO.md |
| Upcoming debits | Enhancement tied to recurring items | Optional enhancement; nothing depends on it |
| Lending | Lent and borrowed | Money you lend only. Tracking money you owe moves to TO-DO.md |
| iOS | A dedicated optional phase | No iOS phase. The build stays compiling and every iOS behaviour is labelled Not Yet Verified |
| Network | One dependency: the AI proxy | None. The app ships without the internet permission (revision 3.5: the personal build fetches your bank emails from Gmail) |
| Roadmap | 10 phases, Android v1.0 at day 74 | 13 phases, Android v1.0 at day 86, widgets and bubble at day 93 |
| Folder structure and portfolio sections | Included | Dropped, as you asked for a product and engineering plan only |

## 2. Product direction

The product stays built on one loop: **capture, confirm, remember**. Information arrives by typing, by a bank or ticket SMS, or by sharing a file into the app. The app turns it into a draft, you confirm it, and it is filed where it belongs.

It is an Android-first app for one person, working offline, with an Apple-like level of finish. The personal build goes online only to fetch your bank alert emails from Gmail (revision 3.5). Name: **Loopd** (chosen on 16 November 2026).

Your resume already covers what this needs, so the plan leans on it instead of adding technology for show.

| Your experience | Where the plan uses it |
| --- | --- |
| Two production Flutter apps owned end to end, one with 500K+ downloads | Sole ownership of a complete product, from schema to release |
| Clean Architecture, MVVM, modular restructuring | A modular design with written reasons for each decision |
| Native Android and iOS work for calling, picture-in-picture and call state | Kotlin for SMS, the ticket notification, app-usage access and the bubble; Swift only where iOS needs it |
| Push notifications, deep links, lifecycle handling | The four-stage reminder and notification actions that work with the app closed |
| SQLite and Hive | An encrypted relational database with tested migrations |
| Payments work on the Worldline POS app | Reference numbers, reversals and duplicate handling in the transaction matcher |
| Startup and API optimisation, CI on Codemagic and Appcircle | Measured performance budgets and an automated build pipeline |

Your real-time chat and calling experience is not used. Nothing in a single-user offline app needs it.

## 3. Today and navigation

**Your name** (owner, 30 November 2026). The first time Loopd opens, it asks for your real name, as your bank writes it in SMS (screen 10o). Today greets you with it, and SMS capture uses it to spot money you send to yourself. You can change it in More. It stays on this phone, in the encrypted database and its encrypted backups.

Today is the home screen and shows only what needs your attention, in this order. A card that has nothing to say is not shown.

| Card | Shows | Fed by |
| --- | --- | --- |
| Waiting for confirmation | The newest detected item, with up to two plain cards fanned out behind it, each in its own colour, and no buttons (owner, 28 December 2026). The badge reads "N New", or "New" for one. Tapping it opens the Review Inbox | Review Inbox |
| Card bill | A credit card's bill from 1 day before its billing date until it is paid, overdue from the day after: the card as the wallet draws it, with the bill's total and a badge (due tomorrow, due today, overdue, what is left, or Check bill). Tapping it shows the details, then View expenses and Mark as paid as two equal buttons (round 40, P3) (with Undo; it records no money); several bills are one stack, swiped to shuffle (round 29, B1 to B4; owner, 9 December 2026). A card can also have a due date, as days after its billing date: its bill then shows from the day after the billing date ("Bill ready"), is due on the due date and overdue only after it, and its 9:00 am reminder moves to the due date (round 39, owner, 13 December 2026). Paid more than its expenses: the difference waits as a card bill adjustment, saved as a spend on that card only with Looks Good, and a notification asks to check the bill (B5, B6, 10 December 2026) | Card bills. After the payments to confirm (9 December 2026) |
| Trips this week | Each trip in the next seven days, with a train or bus icon. Trains show station codes, class, coach and berth, and chart status; buses show route, vehicle, platform and a call-conductor button The soonest is its ticket, with the later ones stacked behind it (owner, 1 January 2027) | Travel |
| Spending | Today and month so far, split into UPI, Credit Card and Cash | Expenses |
| Tasks | Due today and overdue, ticked in place with a small circle that fills green. Shown only while one is still open | Tasks. After Spending (owner, 11 December 2026) |
| Screen time | Today's total and the top three apps with their icons | Digital Wellbeing, Android only |
| Lent to friends | The total still out, each friend's balance and how much came back, and a suggested repayment when a matching bank credit arrives. No due dates | Lending. After Spending and Screen time (owner, 7 December 2026) |
| Backup | A nudge when the last backup is more than seven days old | Backup. Last on Today (owner, 8 December 2026) |

The header's large title is "Hi", a waving hand in the title's colour, and your name. Below it are a smaller "Today", the month, and this week from Monday to Sunday, with today in the logo's blue. No day can be tapped (owner, 30 November 2026). One button is on the title line, More. It took the place of an hourglass for Digital Wellbeing and a sun or moon for the theme (owner, 1 January 2027).

Navigation has four tabs, the mic between them and one capture button. More opens from Today's top row (owner, 1 January 2027; five tabs before).

- **Today**
- **Money**, with two segments: Expenses and Lending
- **Travel**
- **Planner**, with two segments: Notes and Agenda (called Tasks until 26 December 2026)
- **More**, opened from Today. It holds the Document Vault, Digital Wellbeing and Settings, and has room for later additions

The capture button is reachable from every tab and opens one sheet for a new expense, loan, trip, note or task, plus the command line described in section 10. It stays on every tab (confirmed by you on 17 November 2026, after trying the sheet in Phase 1). It steps aside while any sheet or dialog is open, and on any full page listed as hiding it; none is listed yet (your decision, 18 November 2026).

The Review Inbox opens from the stack on Today. It holds every item that is detected but not yet confirmed. It shows **one card at a time** (owner, 28 December 2026):

- **Slide right** to save, **left** to delete, then the next card comes up. Undo brings the last one back. Two words under the card, Delete and Save, do the same without a slide.
- **Tap** the card to review it. A card that needs a look opens instead of saving. A movie ticket has nothing to review.
- **Small cards on top** show what is left. Tapping one brings it to the front.
- **Questions,** such as "Same payment?" or "Is this lending?", keep their answers on the card and have no slide.
- **By bank and By shop** are under the card when more than one payment waits: one bank's cards alone, Looks Good all for its ready ones, or one category for all of a shop's.

## 4. Expenses: UPI, Credit Card and Cash

The app records expenses and never starts a payment. The entry screen offers three payment methods: UPI, Credit Card and Cash.

Adding an expense by hand:

1. Enter the amount.
2. Choose UPI, Credit Card or Cash.
3. Choose the bank account (for UPI) or the card (for Credit Card). Your default, if you chose one, is already selected. Cash needs no choice.
4. Choose a category.
5. Save with one green "Save ₹amount" button. Merchant, note and date are optional; the date defaults to today.

The method is where the money comes from. A credit card paid by scanning a UPI QR code is a **Credit Card** expense, shown as "paid by UPI QR".

Adding an expense and reviewing a detected one use **one form**. In review mode it also shows the name the SMS used, a delete icon, "Remember the name and category for this shop", the original message, and, on a payment out, "Lent this to someone?" under the amount, which moves it to Lending (round 31, 10 December 2026; it replaced "Not a payment · ignore messages like this").

### Accounts and cards

You can add any number of each from the first build. Accounts and cards is a tall sheet, not a page (owner, 18 Nov 2026): More and the Money tab open it.

The sheet is a wallet (screens A1 to A4, owner, 23 November 2026). Credit cards, bank accounts and Cash sit in one stack. A credit card with a billing date shows what it spent on the bill running now, since the day after its last billing date; one without, and Cash, show this month; a bank account shows no amount, only a hologram seal on an engraved rosette (owner, 10 Dec 2026). Tapping one moves it to the top while the others slide down and fade, then shows its spending, its bill due date for a card, View expenses and Details. Back plays the same motion in reverse.

| Field | Bank account, used for UPI | Credit card |
| --- | --- | --- |
| Bank | Chosen from a searchable list (typing "hd" suggests HDFC Bank); a bank not in the list can be added by name | The same list |
| Nickname | For example "Primary", "Salary" or "Investments" | For example "Kiwi" or "Amazon Pay" |
| Last digits | The last 3 or 4 of the account number | The last 4 of the card number |
| Default | At most one default bank account, only if you choose one | At most one default card, only if you choose one |
| Alert email | Optional: the email address the bank sends its alerts to (Phase 6, owner, 8 December 2026). A saved address can be picked again for the next account | The same |

An account or card is added from a sheet with a live card preview. The sheet shows which SMS sender code it will be linked to, for example FEDBNK.

The last four digits are how an SMS is tied to the right account or card. There is no archived state: removing an account or card keeps its past transactions under the name they were saved with.

The nickname, bank and last four digits can all be changed later in Details (screens A5 and A6, owner, 24 November 2026). The Bank row opens the same searchable list as the Add sheet. Digits already used by another account of the same kind are blocked, and so is the same ending at the same bank, such as 742 and 7742. A bank account and a card may share digits. Past expenses stay on the account and show the new details.

**Bank accounts with 3 digits** (owner, 1 December 2026; built and merged, and it worked in your test on the phone). Some banks show only 3 account digits in their SMS. A bank account can then be saved with its last 3 or 4 digits, and SMS are matched by their endings at the same bank. Loopd never fills in a missing digit, and doesn't choose if no account fits or more than one does. Credit cards still need four. With 3 digits, Add can check an example SMS, found on the phone or pasted. This is optional, and the example isn't saved. The rules are in round 16 of `docs/mockups/README.md` (screens A13 and A14).

A card used by family members still counts fully in your spending. There is no shared-card state.

### Cash

Cash is a payment method for recording what you spent. It has no bank, nickname or last four digits, and Loopd keeps no Cash in hand balance (owner, 23 November 2026).

| Event | What happens |
| --- | --- |
| Cash expense | Added by hand with Cash as the method, or from the capture line ("spent 40 on tea cash"). It counts as spending |
| ATM withdrawal SMS | A card in the Review Inbox. It is not spending, so you dismiss it, or correct it into an expense if it was one |

The app cannot detect cash spending, because no SMS is sent for it, so cash totals hold only what you enter.

### Tracking and correction

- Totals by day, week and month, by category, by method, and separately for each bank account and each card.
- The Money tab shows them (mockup screens 5a to 5c, 18 November 2026): Day, Week or Month with earlier periods; the total with its UPI, Credit Card and Cash split (a method with ₹0 is left out); a "Spent from" row of mini cards that filters the tab to one account or card; the top five categories; and the expenses by day, each opening Edit expense. "Show all" opens a sheet with every category or every expense for the chosen account or card.
- Any saved expense can be edited: method, account or card, category, amount, date and merchant. This is the manual correction for a wrong automatic guess.
- Categories come with a default set of fourteen: Food, Snacks, Groceries, Travel, Shopping, Bills, Health, Fuel, Movies, Rent, Subscriptions, Insurance, Investments and Misc, each with a colour, an icon and this month's spend. From More, a sheet lets you add one with a name, one of twenty-five colours and one of twenty-seven icons, or recolour and change the icon of an existing one. No two categories share a colour or an icon, so there are at most twenty-five. Categories you added can be renamed and deleted, several at once; their expenses move to Misc unless you choose another. The defaults always stay (owner, 18 Nov 2026), and keep their names: only their colour and icon change (owner, 8 Dec 2026). Fun became Movies, and Insurance and Investments were added, on 8 Dec 2026. Misc is always last.

### Rules that keep the totals right

- Paying a credit card bill is not an expense. The purchases were counted when they were made, so the payment is not recorded.
- A refund reduces the original expense.
- Money moved between your own accounts and ATM withdrawals are not expenses, and are not recorded.
- Money lent and repaid follows the transfer rules in section 6.
- Money received, such as salary, is not recorded. Loopd tracks spending, not income.
- A payment made for family can be marked **Not my spending**: it leaves every spending total, but a card's bill still counts it. A card or bank account marked **Used for family** starts new payments that way (owner, 29 December 2026).
- A refund is added from its expense, or for a card from the Review Inbox (owner, 29 December 2026). Deleting an expense that has refunds lists them and asks first (screens A9 to A12, owner, 23 November 2026).
- Each credit card can have a bill due day, from 1 to 31; a shorter month uses its last day (owner, 23 November 2026).

### Other bank debits

Debit-card swipes, net banking and auto-debits (such as your auto-pay account's) still arrive by SMS. They appear in the Review Inbox against the right bank account, where you either save them under that account or dismiss them. ATM withdrawals are covered above.

## 5. SMS detection and the transaction card

On Android, in a build you install yourself, the app can detect transaction SMS without any paid service. Every detection ends in a card you confirm. Nothing is saved silently. A self transfer that is sure (the same reference from both banks, or money to your own saved UPI ID) is not asked about: it is never spending, and stays as a line in the Review Inbox for a week, with Undo (owner, 31 December 2026).

### The flow

1. **Detect.** Android wakes a small receiver when an SMS arrives. Every app open also scans the inbox from the last checkpoint, so a late or missed message is still caught. No service runs in the background.
2. **Check it is a transaction.** The message must come from a commercial sender header and contain a transaction verb and an amount. Indian headers have carried a suffix since 6 May 2025: -P promotional, -S service, -T transactional, -G government ([reference](https://kb.smsalert.co.in/?p=2270)). It is a signal, not a guarantee, so the wording is checked too. The same bank arrives under several two-letter prefixes (AX-, AD-, VM-YESBNK-S), which only name the telecom route, so the sender is matched on the six-letter bank code.
3. **Ignore the rest.** OTPs, promotions, failed payments, balance alerts, KYC notices and dispute updates are dropped. OTP text is never stored.
4. **Extract.** Amount, merchant or recipient, date and time, reference number and the last four digits. Banks write dates differently (13-11-2026, 05/11/26, 13Nov26, 03-Nov-26), so each template knows its own format.
5. **Identify the method.** Credit Card when the message names a card, even if it also carries a UPI marker; a card paid by UPI QR ("spent on YES BANK Card X4417 @UPI_shop") is a Credit Card expense. UPI when the message carries UPI markers on a bank account. An ATM cash withdrawal is marked as not spending. Otherwise unknown.
6. **Identify the account or card.** The bank comes from the sender code and the last four digits are matched to your saved accounts and cards.
7. **Match existing records.** By reference number first, then by account, amount and date. A message for an expense you already typed in attaches to it as evidence. A repeat of the same payment is dropped.
8. **Show the card.**

[embedded content: SMS to transaction card · 2 triggers, 5 steps, confirmation before saving

Both triggers feed the same scan. A new transaction always stops at the card and waits for you.

### The transaction card

| Element | Behaviour |
| --- | --- |
| Header | A round avatar in the category's colour, the name as the SMS wrote it (for example "MALABAR CORN"), the bank and time, and a red delete icon |
| Amount | Large, for example ₹705.00 |
| Payment source | A strip with a mini card in the bank's colour, the account or card nickname, its last four digits, how it was paid, and a UPI, CC or Cash chip |
| Category | The category learned from earlier payments at that shop. For a new shop, one-tap category chips; choosing one is optional. It is remembered for the shop under the name in its SMS, even if you rename the shop. Changing it later in Money updates it, and Misc is remembered only when you pick it |
| Review (a tap) | Opens the transaction details, where every field can be edited |
| Save (slide right) | Confirms the details and saves the transaction to Money, with Undo. On a notification the button is Looks Good |
| Delete (slide left) | Removes the item from the inbox, with Undo |
| An unclear item | When the method is unknown, or money went to a person (loan or expense?), the card gets an orange border and a single orange Review button. The missing part shows as a dashed "?" strip or a short note. Nothing is half-filled on the card |

The card appears in three places: on Today, where a tap opens the Review Inbox; in the Review Inbox; and as an Android notification, so you can confirm without opening the app. A notification is **ready** (green tick, with Looks Good, Review and Delete) only when the shop's category is already known. Anything that needs an answer (orange !) has only Review, and the category is picked in Loopd. The exception is a payment sent to your own name ("Is this you?"), which also has Yes, self transfer: nothing is saved (owner, 3 December 2026). Money in, ATM cash, and sure self transfers and card bills also notify, with Dismiss and Review. Looks Good and Delete take one tap, with no message after, and every button that changes something needs the phone to be unlocked. The lock screen shows the amount and shop (owner, 30 November 2026). An unconfirmed card stays in the Review Inbox until you act on it. Inside Review a payment out can also be moved to Lending with "Lent this to someone?" ("Not a payment · ignore messages like this" was removed on 10 December 2026).

### Edge cases

| Case | Behaviour |
| --- | --- |
| SMS arrives hours or days late | The card is dated by the time written in the message, so it lands on the correct day and month |
| Bank changes its wording | The bank template misses, a generic extractor tries, and whatever it could not read turns the card into an unclear item with a single Review button |
| Unknown last four digits | The card offers to add the account or card |
| Credit card bill payment | Usually two messages: a bank debit (for example "via UPI to Kiwi Credit") and a card's "payment received" for the same amount. They show as one Review Inbox card. It is not spending, so you dismiss it |
| Money sent to a person | The card asks whether it was money lent or an expense |
| The same message sent twice | The identity hash drops the copy |
| Refund or reversal | Linked to the original expense and shown as refunded |
| Transfer between your own accounts | The debit and credit show as one Self transfer card, from one bank to the other. It is not spending, so you dismiss it |
| A transfer whose SMS names you but not the account | Some banks do this, and the other bank may send nothing. The name is compared with yours: one shared word is enough to show it as "Self transfer?". Someone else can have the same name, so it is never sure, and only you can confirm it. Yes needs no bank picked, because which bank got it is never saved (owner, 3 December 2026). If you lent the money instead, **I lent it** keeps it in the inbox as Lent, never as spending, until Lending (Phase 4) (owner, 30 November 2026) |
| A card bill whose SMS does not say which card | When no card SMS matches it, you pick one of your saved cards before saying yes. It is not spending, and the pick is not saved (owner, 30 November 2026) |
| Salary or other money received | A Review Inbox card. It is not spending, so you dismiss it. When the SMS names the sender, it says "From" and that name. When it doesn't, it says "From Unknown", never a bank code, a branch or another word (30 November 2026) |
| A card bill "paid via Kiwi" | Not spending, for any bank and whoever sends it. The bank, the card and Kiwi can each send a message about one bill. When they match one to one, they show as one card bill, and Dismiss and Undo cover all of them (30 November 2026) |
| APY contribution | The pension's monthly contribution message is read again (owner, 12 December 2026, reversing 30 November 2026): it comes to the Review Inbox as an auto-debit spend, payee "APY contribution", with the Investments category and Looks Good. It names no account, so the account is the one picked for the last APY, or the only bank account; otherwise Review asks. A bank debit that says it is for APY stays ignored, so it is not counted twice |
| SIP or PLI confirmation | The fund's or post office's message is a payment, not money received (owner, 26 December 2026): an auto-debit spend for Investments or Insurance, with the account last picked for it. If the bank's own debit comes too, the Review Inbox asks whether it is the same payment, so it is never counted twice |
| ATM withdrawal | A Review Inbox card. It is not spending, so you dismiss it, or correct it into an expense if it was one |
| Money from someone who owes you | The card offers "Record as repayment" |
| Reinstall or restore | Each message has an identity hash, so nothing is imported twice |
| SMS deleted before the next scan | The receiver saves a copy on arrival, which reduces this risk but cannot remove it |

### Feasibility and policy

| Question | Finding | Decision |
| --- | --- | --- |
| Personal build installed from an APK | SMS permissions work. On Android 15 and later, a sideloaded app must be given "Allow restricted settings" once ([explanation](https://androidauthority.com/android-15-restricted-settings-sideloading-3481098)) | This is the build you use daily. A one-time setup screen guides the step |
| Google Play | SMS permissions are restricted. "SMS-based money management" is a listed exception, reviewed case by case ([policy](https://support.google.com/googleplay/android-developer/answer/10208820?hl=en)) | Approval is not assumed. A Play release is in TO-DO.md |
| Alternative without SMS permission | Paste or share a message's text into the app. The same parser produces the same card, and it goes to the Review Inbox only when you tap Add | Built and merged in Phase 3 (30 November 2026, #54). Sharing from a real app is Not Yet Verified. Sharing is Android only for now. Pasting is for every platform (iOS: Not Yet Verified) |
| Reading bank notifications instead | Play forbids deriving SMS data through other permissions ([policy](https://support.google.com/googleplay/android-developer/answer/16558241?hl=en)) | Not used. Reading Gmail's notifications for bank emails was tried in Phase 6 and removed, because it was not reliable (ADR 0019). Bank emails are fetched from Gmail instead |
| Android's SMS verification APIs | Built for one-time codes, not for reading transaction messages | Not used |
| iOS | No SMS inbox access for any app | Manual entry and paste or share only. No automatic detection is promised |
| Paid parsing services | Not needed | The parser is your own Dart code, tested against your own messages with digits scrambled |

### Bank emails (Phase 6, added 8 December 2026, changed in revision 3.5)

Banks are stopping SMS for small payments but still send an email for each one, so Phase 6 reads those emails. Reading the notification Gmail shows (ADR 0018) worked in the spike, but in your phone tests Gmail often showed no notification, so you chose to have **Loopd fetch the emails from Gmail itself** (owner, 8 December 2026, ADR 0019).

**How it works.** For each alert email saved on your accounts and cards, you make a Gmail app password once in your Google Account and paste it into Loopd. **Each time you open Loopd or come back to it**, and when you tap **Check now**, Loopd connects to Gmail, asks only for mail from your banks' alert addresses that arrived since its last check, and passes each email to the same parser and Review Inbox as an SMS. Looks Good, Review and Delete work as for an SMS. There is no live Loopd notification for an email, and nothing runs in the background, so Loopd still closes as before and payment SMS keep arriving at once (ADR 0007).

**What is read.** Only emails from a bank's alert address, sent to a connected mailbox, after it was connected. Loopd opens the mailbox read-only: it never marks an email read, moves it, deletes it or sends anything, and it never downloads any other mail. The app password is kept encrypted on the phone, never in a backup or a log; Disconnect forgets it. This is in the personal build only; the store build has no internet.

**Matching.** The bank comes from the sender and the account or card from the last digits, as for an SMS. The mailbox it came from decides between two accounts at the same bank when the digits don't. A payment that sends both an SMS and an email (₹500 and above) becomes one card: whichever comes second is kept closed as a copy.

| Situation | What happens |
| --- | --- |
| You open Loopd, or come back to it | Loopd checks each connected mailbox and adds a card for each new bank email. Payments already caught by SMS are kept once |
| Loopd is in the background, swiped away, or the phone is locked | Nothing happens yet. The email waits in Gmail and is fetched the next time you open Loopd, even if you have read it in Gmail |
| A payment of ₹500 or more | Its SMS still gives a live card notification. Its email, fetched later, is kept as a copy of the same card |
| No internet when Loopd opens | Nothing is fetched. The mailbox shows when it was last checked, and the next check catches up |
| The app password stops working (removed in your Google Account, or your Google password changed) | The mailbox says so in orange and asks for a new app password. Nothing else is affected |
| Gmail refuses app passwords for the account (no 2-Step Verification, or Advanced Protection) | Connecting fails with the reason and the steps to fix it |
| Emails from before you connected | Never fetched, so nothing comes twice. Paste or share one if you need it |
| Several emails arrive between checks | Each one is read |
| Google stops app passwords for IMAP | Bank emails stop, and paste or share is the fallback. The choice comes back to you |

Reliability depends on a template per bank. The target, measured in Phase 3 on your own inbox, is that at least 95% of transaction messages from your main banks produce a complete card. **Reached on 1 December 2026:** you checked 161 transaction messages from 1 to 30 November on your phone. The first run scored 96.8%, with 1 risky card. After the fix in #56 it scored 97.5%, with none. The second score uses the same messages, so it is not a fresh test. Both are from before #57. Scores are never rounded up. A risky card is wrong or extra, but could still be saved with one tap. The check was a temporary tool. It was never committed, and it has been removed.

## 6. Money lent and repayments

The Lending segment answers two questions at a glance: who owes you, and how much has come back. Friends return money monthly or all at once, so there are no due dates and no overdue state.

| Feature | Detail |
| --- | --- |
| People list | Each person with the amount still out and a bar showing how much came back, largest balance first |
| Recording a loan | Person, amount, date, purpose, notes, and the bank account or Cash it was paid from. That is only a label: Loopd never tracks or works out a bank balance (owner, 1 December 2026). A UPI payment to a person can become a loan from its card in the Review Inbox |
| Several loans per person | Each loan keeps its own balance; a repayment settles the oldest loan first unless you choose another |
| Repayments | Any amount up to what is owed, any time after the loan, into a bank account or Cash (only a label) |
| Person page | The amount owed, the last repayment, open loans with progress bars, and a history with the bank on each entry and what was still owed after it |
| Mark received | One tap from the list or the person page |
| History | Every loan, repayment and note for a person, in date order. Tap an entry to change or delete it; a changed one says Edited |
| Statement | A plain-text summary you can share when someone asks what they owe. Nothing is ever sent to the other person by the app |
| Suggested repayment | A bank credit SMS from a borrower is offered as a repayment, on Today and on its card |
| Write off | Closes a balance without recording a false repayment |

The accounting rules are fixed:

- Money lent is a **transfer out**, not an expense.
- A repayment is a **transfer in**, not income.
- Neither counts as spending.

People are chosen with the system contact picker, which needs no contacts permission, or typed by name. There are no interest calculations.

### Money you owe (Phase 11, owner, 19 December 2026)

The mirror of lending: money you borrowed from someone and give back. Owing is not part of Lending: the Money tab's second segment gets one new name covering both, **Dues** (round 48, owner, 19 December 2026). Each person shows once, with what was lent and what was borrowed offset into one amount: lent Arun ₹2,400 and borrowed ₹6,400, and the list says you owe Arun ₹4,000. The segment has **Lend money** and **I borrowed**; a person has **Mark received** or **Pay back**, whichever way the amount goes. A payment to someone you owe comes to the Review Inbox as **Paying back**, and money in from a person can be answered **I borrowed it**. Like lending, it has no due dates and no overdue state, and nothing about it shows on Today. Borrowing is a **transfer in** and paying it back a **transfer out**: neither is spending or income. No statement to share and no writing off a debt you owe (owner, 19 December 2026).

## 7. Travel tickets and reminders

A ticket is typed in, detected from an SMS, or shared into the app as a file. Fifteen minutes before departure it is on your lock screen, and it stays there until you press Done.

### The Tickets tab

It was called Travel until 28 December 2026 (owner): it holds show tickets too.

| Part | Detail |
| --- | --- |
| Filter | All, Train and Bus tabs |
| Upcoming | Pass-style cards with a train or bus icon, the route, the departure time and how far away it is, the seat, and a status chip ("Chart prepared", "Booked") |
| Planned trips | A dashed card with "no ticket yet" and a "Book by" date. One reminder on that date when booking opens (train 8:00, bus 10:00), or 10 minutes before Tatkal opens (AC 9:50, Non-AC 10:50; owner, 2 Jan 2027); the time can be changed (owner, 3 Dec 2026) |
| Earlier | Past trips in a compact list |
| Ticket details | One screen for trains and one for buses (below), with Show ticket and the two journey notifications. Show ticket opens the attached ticket PDF or photo, full screen at full brightness, with a sun button to turn the brightness off and on; with no file attached the button attaches one. There is no separate Big pass (owner, 7 December 2026). The ticket form takes an optional arrival time, and a train's berth and seat number are separate fields (owner, 7 December 2026) |

### Getting a ticket into the app

| Path | How it works | Where |
| --- | --- | --- |
| Manual entry | A form; only date, time, from and to are required | Android and iOS |
| SMS detection | Booking messages from the railway and bus operators become a ticket draft in the Review Inbox. A complete one can be saved with a slide, as every card there (owner, 28 Dec 2026; before, Review only); one with something missing opens to be filled in. Later messages for the same ticket, such as the bus number or crew contact, update it by ticket reference | Android personal build |
| Share to app | A PDF, image or text shared from any app creates a draft | Android; Coming Soon on iOS |

No paid booking API is used and no PNR status is scraped. A waitlist or RAC change is updated by hand.

### What is stored

| Group | Fields |
| --- | --- |
| Journey | Bus, train, flight or other; boarding point; destination; departure date and time; arrival time (optional, as the railway SMS does not carry it) |
| Train | Train number and name, station codes and names, coach, seat or berth, class, PNR, chart and booking status, and the boarding note. The railway SMS carries PNR, train, date, departure time, station codes, class, "P1-S7,80" coach and berth, and chart status |
| Bus | Seat, PNR and boarding time, read from TNSTC's booking SMS or typed in. On the travel day TNSTC sends the route, bus number, platform and conductor's phone in a later SMS matched by PNR, so the form does not ask for the operator or route (owner, 9 Dec 2026). A call-conductor button uses that number |
| Booking | Ticket reference, passengers, fare, where it was booked |
| Document | The ticket PDF or image, encrypted on the phone and readable offline |

A trip can also be saved as **Planned** before a ticket exists, with a "book by" reminder. That covers the case of forgetting whether you booked at all. The ticket screen opens full-screen at full brightness for QR checks.

### The two journey notifications

Changed on 7 December 2026 (owner): each trip has two notifications, not four stages. The reminders at 24, 12 and 3 hours are gone.

Changed again on 12 December 2026 (owner): the reminder 2 hours before is removed. Only the ticket notification remains; a reminder scheduled before the update is dropped.

| # | When | What it is |
| --- | --- | --- |
| ~~1~~ | ~~2 hours before departure~~ | Removed (owner, 12 December 2026). It was the reminder. A coloured card for a train or a bus, with the round train or bus icon, the route, the departure time and a live countdown. No ticket details and no Show ticket (owner, 7 December 2026); a bus has Call conductor once its travel-day SMS has come. It sounds once |
| 2 | 15 minutes before departure | The ticket notification, with Show ticket and Done. It stays until Done. A bus adds a round white call button when its travel-day SMS gave the conductor's number (owner, 28 December 2026) |
| 3 | 30 minutes before a show starts | The same notification for a BookMyShow or District ticket, in that app's colour, with the cinema, screen, seats and class (owner, 28 December 2026) |

A trip can leave at any hour, so it is counted from the departure time. There are no fixed clock times and no travel time setting, and quiet hours do not apply to travel. A notification whose time has already passed when the ticket is added is skipped. Editing a ticket reschedules it and cancelling the ticket removes it.

**The look (mockups T8 and 7):** Android draws the top row of every notification (the app icon, Loopd, Tickets or Shows, and the time), so the coloured card fills the space below it, not the whole notification. A train is deep indigo and violet with a rail pattern; a bus is deep blue and indigo with a road pattern. The countdown is Android's own timer (1:59:42, then 14:48), so it keeps ticking while HiOS has Loopd frozen. At departure the countdown stops and the card says "Left at 23:30", from an alarm at departure; the ticket notification still stays until Done.

### The final ticket notification

| Requirement | Android | iOS, Not Yet Verified |
| --- | --- | --- |
| Ticket details | Expanded layout: operator and number, route, departure time, coach and seat, reference | The same details as notification text |
| Visible on the lock screen | Yes, when your lock-screen setting allows notification content. An app setting can hide the details | Depends on the phone's notification preview setting |
| Stays until you dismiss it | Posted as an ongoing notification. On Android 14 and later it cannot be swiped away while the phone is locked and survives Clear all; unlocked, you can still swipe it ([docs](https://developer.android.com/about/versions/14/behavior-changes-all?hl=en)). It is posted once: a ticket swiped away while unlocked stays gone (your choice, 17 November 2026) | Stays in Notification Centre until cleared; it cannot be pinned |
| Not cleared at departure time | No timeout is set and the app never removes it by the clock | Same |
| Show Ticket | Opens the full ticket in the app after unlock. A filled indigo button | Opens the app |
| Done | Clears the notification without opening the app. An outlined button | An action clears it |
| After a restart | Posted again until you press Done | Not verified |
| One notification at a time | Yes. The ticket replaces the 2-hour reminder | Two separate scheduled notifications in one group. Removing the reminder needs the app to be running |

The ticket stays in Travel after the notification is gone.

One Android detail matters at a 15-minute lead. Exact alarms are off by default for new installs on Android 14 and later ([docs](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms)). The app asks for that permission when you add your first ticket. If you refuse, both notifications are scheduled ten minutes earlier so they cannot arrive late: the ticket comes 25 minutes before.

The earlier "Journey started" action is removed. Copy and share live on the ticket screen, and Android leaves one notification button free if you later want a Copy reference action.

## 8. Notes, Tasks and Document Vault

All three are core modules, kept deliberately small: quick to open, quick to add to, nothing to set up. Notes and Tasks share the **Planner** tab, with a Notes and Agenda switch at the top. The Vault lives in the **More** tab.

### Notes

| Feature | Detail |
| --- | --- |
| List | Colour cards in two columns. Checklists show small tick boxes, and pinned notes show a pin |
| Tap a note | The card presses in slightly, gets a ring in its colour, and shows Pin, Edit and Delete. Delete has Undo |
| Create and edit | A sheet with a large title, a status line ("Checklist · 3 of 4 left"), and either plain text or checklist rows you can tick. Pin and six colours (sand, mint, sky, rose, lilac, lemon) sit below, with a rainbow dot that opens a colour wheel for any other colour (owner, 1 January 2027). Saved as you type |
| Organise | Pin to top, a colour for each note, delete with Undo. No folders |
| Quick capture | From the capture sheet, by sharing text into the app, or with "Save to Loopd" in another app's text-selection menu on Android. Shared or selected text opens one sheet that asks whether it is a note, a task or a bank message (screen 8c, owner, 11 Dec 2026) |
| Note to task | Long-press a line and choose Make a task: the whole line becomes a new task due today, and the line stays in the note (screen 8d, owner, 11 Dec 2026) |
| Order | Pinned notes first, then most recently edited |

Not included: images inside notes, rich formatting, shared notes, folders.

### Tasks

| Feature | Detail |
| --- | --- |
| Create | A sheet with the task, optional details, Due (Today, Tomorrow, a date), Remind me, Repeat and a time |
| Reminders | An alarm that rings for a minute, also on silent, at the due time or a lead you choose, with Snooze, Stop and Done (owner, 2 Jan 2027; a notification until then). A daily summary of overdue and today's tasks arrives at a time you choose; the app asks for that time the first time you set a task reminder |
| Repeat | None, daily, weekly, monthly, yearly, or custom: every so many days or months (owner, 26 Dec 2026). Every so many days counts from the due date, or from the day it was done if that is later; the others stay on their date. Ticking a repeating task moves it to its next date, counted from its due date and always after today, so missed days do not pile up; a monthly task on the 31st falls on the last day of a shorter month, and a yearly one on 29 February on the 28th. That time goes to Completed, and unticking it makes the task due on that date again (owner, 10 Dec 2026) |
| Views | Today shows only overdue and today; everything after is under Later, in Next 7 days, This month and the months after; ticked tasks move to Completed. Later also shows a planned trip's Book by day from Travel, read-only; tapping it opens the trip (owner, 10 Dec 2026) |
| Ticking | A small circle that fills green with an animated tick |
| On Today | Tasks due today and overdue ones, tickable in place |

Not included: subtasks, priorities, projects.

### Repeating payments in the Agenda (Phase 12, part 1, owner, 26 December 2026)

A task with an amount is a **payment**, such as rent, a recharge, a subscription or a SIP. It says what is coming and what is still to pay. It is never money by itself: only the expense saved for it counts as spending.

| Feature | Detail |
| --- | --- |
| Add | The task sheet with an amount: New payment, Add payment. It reminds you on the due day at 09:00; you can change the time or turn it off |
| Icon | A plain ₹ until the first time it is saved as Paid, then the category last paid with |
| Paid | From the due date, on the row and in the reminder; earlier by tapping the row. It opens the expense form filled in, and the payment closes only when you save it. Cancelling changes nothing |
| Skip this time, Stop repeating | Skip moves it to its next date without an expense. Stop keeps it once, on its date. Both have Undo |
| Next date | One time at a time, so a second missed month still shows. Every so many days counts from the due date, or the day you paid if later; paying early loses no days |
| Deleting the expense | Opens the payment again, on its date; Undo closes it again |
| Not seen yet | A payment past its date, grey from the day after and orange from the fourth day, as weekends and bank holidays delay debits |
| Totals | "₹859 to pay today" in Today. In Later, what is left to pay in the next 30 days, with each payment’s icon, name and day, and a green tick once it is paid (owner, 2 Jan 2027) |
| On Today | How much is left today, then a line of three rows at most, with a green tick for what was paid or done today (owner, 2 Jan 2027): payments not seen yet, payments due today, overdue tasks, today's tasks, then payments due tomorrow |
| Not in it | Credit card bills, which keep their own card on Today |

**Matching (built 26 December 2026):** an expense saved from a detected payment, or typed in, closes its Agenda payment when the shop and the amount are the same, and the toast says so with Undo. When only one of them is, Loopd asks once, "Was this Lakeflix?", and after Yes remembers the shop and that the amount changes. When more than one payment fits, it asks which. Paid looks in Money and the Review Inbox first, and a bank message about a payment saved already asks "Is this the same payment?", so nothing is counted twice.

**Questions and upcoming debits (built 26 December 2026):** "Repeat Skytel every 84 days?" after payments that look regular, one question at a time, at most three a day, and never again for that shop after No. Yes adds the payment, with Undo. When the amount changes, the middle of the last three is used everywhere, as "about ₹225". A bank SMS about a debit still to come shows as information only, "from your bank", with no reminder and no Paid; a payment already in the Agenda shows the bank's amount for that time, with "₹50 more than usual". It counts once in the totals, and leaves after three days without a payment.

### Document Vault

| Feature | Detail |
| --- | --- |
| Add | From files, from a camera photo, or by sharing into the app. A PDF or photo shared into Loopd asks Ticket or Document (owner, 11 December 2026) |
| Organise | Categories with their own icon and colour: Identity, Finance, Insurance, Vehicle, Medical, Education and Other. Other replaced Travel (owner, 11 December 2026): tickets live in the Tickets tab, and a passport in Identity. "New category" opens a sheet with a name, eight colours and an icon. The seven default names are fixed, only their colour and icon change; a category you added can be renamed, and deleted only when it has no documents (owner, 11 December 2026) |
| View | PDFs and images open inside the app |
| Expiry date, optional | One reminder at 9:00 am, a month before a passport, licence or policy expires, through the shared reminder engine (owner, 2 January 2027; 14 days until then) |
| Share | An explicit action that hands a readable copy to the app you pick in Android's share sheet, asked about once (owner, 11 December 2026: in place of Export, which wrote a copy where you chose) |

How the vault is protected:

| Protection | How |
| --- | --- |
| Encryption at rest | Each file is encrypted with Tink streaming AES-256-GCM, with its own key derived for that file. The keyset is protected by a master key held in the Android Keystore. Thumbnails are encrypted too |
| Opening the vault | Fingerprint, face or device PIN each time, with a setting to rely on the app lock alone (More › Vault lock, round 33), which can be turned off only while App lock is on (owner, 11 December 2026) |
| On screen | Screenshots are blocked and the content is hidden in the app switcher on Android |
| Temporary files | Documents are decrypted in memory or into a private cache that is wiped on close |
| Backup | Vault files are part of the encrypted backup in section 11. Android's automatic cloud backup is switched off for the app, because Keystore keys do not travel to a new phone |

Two limits stated plainly. If the phone is lost and there is no backup, the documents are lost. If the backup passphrase is forgotten, the backup cannot be opened. The vault holds copies, not originals.

## 9. Digital Wellbeing

On Android the app can show screen-time figures much like the system's own, through a documented API and one special permission. On iPhone it cannot, and this plan does not promise it.

### What it shows

- Today's total screen time.
- Time per app, ranked, with each app's name and icon.
- Daily totals for the last seven days, and this week against last week.
- An hour-by-hour pattern for today.
- How many times each app was opened.
- The most-used apps for today or this week, Monday to today (round 34, 12 December 2026).
- Any of the seven days: tap its bar to see that day's total, hours, unlocks and apps (round 35, 12 December 2026).
- A weekly summary: most-used apps and the heaviest day.
- A card on Today with the total and the top three apps with their icons, and a tile in More.

### How it works on Android

| Topic                                    | Finding                                                                                                                                                                                                                |
| ---------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| API                                      | Android's UsageStatsManager provides usage history aggregated by day, week, month and year ([reference](https://developer.android.com/reference/android/app/usage/UsageStatsManager))                                  |
| Permission                               | PACKAGEUSAGESTATS is not a normal permission dialog. You switch it on for the app in Settings under Usage access, and the app opens that screen for you the first time you open Wellbeing                              |
| Sideloaded build on Android 15 and later | Usage access is one of the restricted settings, so it needs the same one-time "Allow restricted settings" step as SMS ([explanation](https://androidauthority.com/android-15-restricted-settings-sideloading-3481098)) |
| History                                  | The system keeps only limited history. The app saves a small daily snapshot of minutes per app, so trends build up from the day you grant access                                                                       |
| Battery                                  | Figures are read when you open the screen, plus one daily job for the snapshot. No continuous monitoring, no accessibility service                                                                                     |
| App names and icons                      | Resolved for launchable apps only, without the broad "see all installed apps" permission                                                                                                                               |
| Accuracy                                 | Totals can differ slightly from the system's own Digital Wellbeing screen, because the two aggregate differently                                                                                                       |
| Privacy                                  | The data stays in the app's encrypted database and never leaves the phone                                                                                                                                              |

Not included: app timers, blocking or a focus mode. Those need accessibility or overlay control and are a different product.

### iPhone

Apple's Screen Time API needs a special entitlement, and usage figures are only available inside a sandboxed report extension. An Apple engineer has confirmed that the data cannot be moved out of that sandbox ([thread](https://developer.apple.com/forums/thread/727958)). The app could not store, total or summarise it, and none of it can be tested without an iPhone. Status: **not currently feasible**. The Wellbeing entry is hidden on iOS.

## 10. Offline assistant

The assistant is a command line inside the capture sheet. It understands a fixed set of phrases and answers from your own data. It is rule-based, needs no network, and is not presented as AI anywhere in the app.

### The capture sheet

| Part | Behaviour |
| --- | --- |
| One input | You type one line. On every keystroke the rules run again and show what they understood as labelled chips, for example AMOUNT ₹250 · CATEGORY Food · PAID WITH UPI · FROM HDFC Savings. Anything not typed falls back to your defaults |
| One button | Its label and colour follow the type: green "Add expense · ₹250", amber "Record loan", teal "Add task", sand "Save note". It creates a draft you confirm |
| Answers in place | A question ("who owes me") shows its answer inside the input card instead of a button |
| Start from | Five round shortcuts (Expense, Loan, Trip, Note, Task) that open each form |
| Ask | Removed (owner, 19 Dec 2026): the three ready questions with a preview were not needed. A question is typed in the input instead |

How it reads a line, in order: for a payment, the day it was paid after "on" ("24th November", "24 nov", "24/11", "yesterday"; never a day still to come) and who was paid after "to" (owner, 19 December 2026); the amount (a number, with "k" for thousand), the type from the first word, the category from keyword lists and from shops you have named before, the account from your own banks, nicknames and last four digits, and the method from "upi", "card", "cash" or the account's type. Each step is a few lines of plain Dart and runs in well under a millisecond.

Your section 8 is applied in full: no Claude API, no Claude Pro integration, no OpenAI, no other AI service, no free-tier cloud API and no subscription. The proxy, key handling, usage metering and cost tracking are removed from the architecture, the phases and the estimates.

### What it does

| You type | Result |
| --- | --- |
| spent 250 on lunch hdfc upi | An expense draft: 250 rupees, Food, UPI, HDFC Bank |
| spent 40 on tea cash | An expense draft: 40 rupees, Snacks, Cash |
| lent 5000 to Arun for bike repair | A loan draft |
| Arun paid 2000 | A repayment draft against his oldest loan |
| task call electrician tomorrow 6pm | A task with a reminder |
| remind me to renew insurance on 5 Dec | A task due on 5 December |
| note gate code is 4471 | A note |
| how much did I spend on food this month | A figure calculated from Money |
| spend on HDFC card in October | A figure for that card |
| who owes me | Balances from Lending |
| next trip, tasks today, screen time today | The answer from that module |

Every command that creates something produces a draft you confirm.

- **Text tools.** Clean up spacing, change case, turn lines into a bulleted or numbered list, sort or de-duplicate lines, count words, and pull amounts, dates or phone numbers out of text. They are commands typed in the capture line and work on the text you copied in another app; the result shows in the card with Copy result, in the sand colour (you, 18 December 2026; screen 12d).
- **Local summaries.** Fixed templates filled from your data: the month so far, lending by person, and the week ahead. These are calculations, not text written by a model.
- **Unknown input.** The assistant says it did not understand and shows examples it does understand.

Under the hood it is a tokeniser, a small set of command patterns, a local parser for dates and amounts such as "tomorrow", "next Monday", "6pm" and "2.5k", and a lookup against your own people, accounts and categories. It is plain Dart with unit tests, and a new command is a new pattern.

### Removed because they need a language model

Grammar correction, rewriting in another tone, summarising arbitrary text, open-ended questions, and AI extraction from messages or tickets. A rule-based version of any of these would be poor, so none is offered.

### On-device AI text features: not built

Android offers on-device proofreading, rewriting and summarising through ML Kit's GenAI APIs, on a limited list of phones ([device list](https://developers.google.com/ml-kit/genai)). You decided on 16 November not to build it. It is listed as removed in section 12 and in TO-DO.md.

## 11. Privacy, backup and shared foundations

These apply to every module and are built before the modules that depend on them.

| Feature | Behaviour |
| --- | --- |
| Review Inbox | One place for every unconfirmed item from SMS, sharing or commands. Nothing leaves it without your decision |
| Encrypted database | SQLCipher from the first build, with the key held in the Android Keystore |
| Encrypted backup | A versioned backup (an index file plus parts) containing the database, vault files and ticket documents. It is encrypted with a backup key that your passphrase unlocks through Argon2id; details in section 13 |
| Where backups go | Wherever you pick in the system file picker. That can be a cloud-drive folder on the phone, with no account or API inside the app |
| Restore | Checks the archive's version and integrity before replacing anything |
| Backup reminders | A Today nudge after seven days, and an optional weekly automatic backup to a folder you choose. A backup counts only after it is read back, and the last good backups are never overwritten |
| Backup & restore screen | A status card with Back up now and its progress, where backups are saved, the weekly switch, the passphrase, a size breakdown of what is inside, and Restore with a passphrase warning |
| App lock | Fingerprint, face or device PIN on opening and after a timeout you set |
| App-switcher privacy | Content hidden and screenshots blocked on Android. On iOS a cover screen is shown when the app leaves the foreground, Not Yet Verified |
| Permissions in context | Each permission is asked at the moment its feature needs it, with a one-sentence reason. Every feature still works in a reduced way if you refuse |
| Internet permission | The store build declares no network access, so it has no way to send your data anywhere. The personal build connects only to Gmail, read-only, to fetch bank alert, BookMyShow and District booking emails for the mailboxes you connected (ADRs 0019 and 0023), and to BookMyShow's and District's own servers, once for each show's movie picture. Your data is never sent to any server |
| Gmail app passwords | Personal build only. Kept encrypted with a Keystore key, never shown again, never in a backup, the logs or an export. Disconnect forgets one at once |
| Logs | Kept on the phone with amounts, names, account digits and message text redacted. The Export logs screen picks a time range and which parts to include, shows a redacted preview and the file size, and shares a plain text file with the app you pick. There are no health screens |

### Settings in the More tab

More opens with two colour tiles, Vault and Screen time, followed by settings in four groups. On and off settings use animated switches.

| Group | Rows |
| --- | --- |
| Money | Accounts and cards; Expense categories (opens the category sheet); SMS detection (switch) |
| Reminders | Task reminders (switch; tapping the name opens its screen). Travel has no time setting, because its stages follow the departure time |
| Privacy and backup | App lock; Backup & restore; Export logs |
| Appearance | Dark theme (switch) |

The Task reminders screen sets the default lead (at the time, 10 minutes or an hour before; owner, 11 Dec 2026), the snooze length (10 min, 30 min or 1 hour), an optional daily summary of overdue and today's tasks at a time you pick (07:00, 08:00, 09:00 or 21:00; 08:00 until you choose), and optional quiet hours from 22:00 to 07:00. A task reminder or snooze that would come in quiet hours comes at 07:00 instead (owner, 11 Dec 2026). These times apply to tasks only. Travel stages, payment cards from SMS and every other alert follow their own rules and arrive when those rules say. A live preview shows how a reminder will look.

When each permission is asked:

| Permission | Asked when |
| --- | --- |
| SMS | You switch on transaction or ticket detection |
| Notifications | SMS detection is on (asked once, the next time Loopd is open and unlocked), or you create your first reminder or ticket. Right after you tap Allow there, Loopd explains once that the phone may keep them off the lock screen, and can open its settings |
| Exact alarms | You create your first reminder or ticket |
| Usage access | You open Digital Wellbeing |
| Camera | You photograph a document |
| Display over other apps | You switch on the floating bubble |
| Biometrics | You switch on the app lock |

### Shared engines

- **Ledger.** Every money record goes through it: expense, refund, loan and repayment. Modules never write money rows themselves, so the totals cannot disagree.
- **Capture inbox.** Drafts from SMS, sharing and commands use one confirm-or-review flow.
- **Reminders.** Trips, tasks, the daily task summary, document expiry and backup nudges use one scheduler. Quiet hours apply to task reminders only. It rebuilds its schedule after a restart and whenever the app opens.
- **Backup.** Takes the snapshot, writes and verifies the backup, keeps the retention, and runs the restore checks.

## 12. Removed and postponed

Removed features have no tasks, no time and no place in the architecture. Postponed ideas live only in TO-DO.md.

### Removed

| Feature or approach | Note |
| --- | --- |
| Payment hand-off to Google Pay or other payment apps | The app records payments and never starts one |
| Google Sheets as a live backend | Data lives in the local encrypted database |
| PNR scraping | Booking status is updated by hand |
| Paid booking APIs | Tickets come from manual entry, SMS and sharing |
| Custom keyboard |  |
| Interest calculations |  |
| Unsupported SMS access techniques | No notification scraping and no accessibility reading. Reading Gmail's notifications for bank emails was tried in Phase 6 and removed (ADR 0019) |
| Paid AI integrations and cloud AI dependencies | Includes the proxy, API key, usage metering and cost tracking |
| Global Search | No search across modules |
| Parser Health and Reminder Health screens | Logs can be exported from Settings; nothing more |
| Automatic saving of detected transactions | Replaced by the confirmation card |
| "Journey started" action and time-based clearing of the ticket reminder | Replaced by Done |
| Archived accounts and cards | Removing one keeps its history under the old name |
| Folders in Notes | Notes use colours and pins instead |
| Due dates and overdue state in Lending | Friends repay when they can |
| "Choose" pickers and a disabled Looks Good on unclear cards | Replaced by a single Review button |
| On-device AI text features (ML Kit GenAI proofreading, rewriting, summarising) | Your decision on 16 November |
| Fixed clock times for travel reminders | Every stage is counted from departure |
| Travel reminders at 24, 12 and 3 hours before departure | Replaced by one reminder with a countdown 2 hours before (owner, 7 December 2026), itself removed on 12 December 2026: only the ticket 15 minutes before remains |
| Budgets with limits and alerts | No limits (owner, 19 December 2026). Spending trends show how spending changes instead |
| Bank statement CSV import | Not wanted (owner, 19 December 2026); past payments are not brought in from files |
| Investments | A section with what was put in, by fund or scheme (owner, 26 December 2026). A SIP, PLI or APY is a repeating payment instead |

### Postponed in TO-DO.md

| Item | Why it waits |
| --- | --- |
| Multi-device sync | Needs accounts, a server and conflict handling |
| Google Play release | SMS access needs a policy exception; usage access and overlay need store review and disclosures |
| iOS verification on a real iPhone | No device available. Covers reminders, sharing into the app, the app-switcher cover and widgets |
| iOS Shortcuts bridge for bank messages | A user-made automation could pass message text to the app, but it cannot be verified without an iPhone |
| Journey chip in the status bar on Android 16 | Your phone runs Android 16, so it is possible; it waits until you schedule it |
| App timers or a focus mode in Digital Wellbeing | A separate feature with heavier permissions |
| Images and rich formatting in notes | Keeps Notes simple for now |
| About screen | Not needed yet; the README states the app's status meanwhile |
| Seven ideas of 19 December | The last price paid at a shop, a bill photo, no-spend days, a wishlist, a spending calendar, a line on Today, and a category's own page (owner, 26 December 2026) |

Phase 11 holds your picks of 19 December 2026: a ticket from its PDF or a photo, spending trends, money you owe, split a bill and shop history. Recurring items and upcoming debits moved to Phase 12 the same day (revision 3.7), and budgets were removed. Phase 12 holds your picks of 26 December 2026 (revision 3.8). None of the core modules depends on them.

## 13. Technical architecture and feasibility

The whole product runs on the phone: a Flutter app organised by feature, one encrypted database, one encrypted file store, and a thin layer of Kotlin for what Flutter cannot reach. There is no server.

The minimum is **Android 15 (API 35)**. Because of that, the restricted-settings step for a sideloaded build, exact alarms being off by default, and lock-screen rules for ongoing notifications always apply, and no code is needed for older versions.

This section is the architecture agreed in the Phase 0A discussion on 16 November 2026. Each decision has a record in [docs/adr](docs/adr/), and the developer guide is [docs/architecture.md](docs/architecture.md). Android is the only implementation target for now; iOS only has to keep compiling.

[embedded content: App architecture · 4 layers, no server

Each layer depends only on the one below. Features never touch the database, the file store or the operating system directly.

### Decisions and why they fit

| Area | Decision | Why it fits this app |
| --- | --- | --- |
| Structure | Feature-first: one folder per business module (today, expenses, lending, travel, notes, tasks, document_vault, digital_wellbeing, capture, settings). Each feature has domain, data and presentation layers only where it has content for them. The tabs are navigation only and live in the app shell, together with the More page | Nine modules built by one person, each in its own phase, without empty layers |
| Boundaries | A feature exposes one public file. Other code imports only that file. Writes that cross modules go through the core engines. A CI script rejects forbidden imports | A rule that is checked does not erode |
| Shared logic | Four engines in `core`: ledger, capture inbox, reminders and backup. Services only wrap the operating system. There is no generic "services" or "utils" folder | One owner for every rule |
| Shared screens | One widget per pattern with a mode, as in the mockups | Fewer screens, and they cannot drift apart |
| State management | Riverpod 3 with code generation. Classes take their dependencies in the constructor; providers only wire them together. No interface-plus-implementation pairs for repositories; a use case only for a flow that spans several owners | Little glue, easy test overrides, no ceremony |
| Navigation | go_router with a five-tab shell and one navigator per tab. Route paths are constants in `core/routing` | Tabs keep their own history; features never import each other's screens |
| Database | Drift on SQLite, encrypted with SQLCipher. The SQLCipher library is the build bundled by the `sqlite3` Dart package (`source: sqlcipher`). One database file with one schema version, tables grouped by owner, one DAO per owner, and only the owner writes its tables | A ledger is sums, joins and date ranges. Drift gives typed queries and generated migration tests |
| Money | A double-entry ledger in whole paise (below). Totals are computed when read, never stored | An edit or a late SMS corrects every total |
| Files | An encrypted file store using Tink streaming encryption, with a separate derived key for each file | Large files never sit unencrypted or whole in memory |
| Native code | Kotlin inside the app's own Android project, not a plugin. One typed interface generated by Pigeon. Code for the personal build only (SMS) lives in that flavour's source set | Per-flavour manifests and permissions come for free; no plugin boilerplate |
| Alarms and notifications | Own Kotlin. The reminder engine (Dart) works out the schedule; Kotlin stores it, sets the exact alarms, re-registers them after a restart, and draws and updates the notifications | One scheduler and one restart path |
| Background work | Event-driven only: an SMS arriving, an alarm, a restart, a daily usage snapshot and the weekly backup. Dart code that must run while the app is closed runs in a short-lived headless Flutter engine started by WorkManager. Only one copy of the app writes the database at a time | No polling and no permanent service in the core app |
| SMS parser and command parser | Two plain-Dart packages with fixture tests | They hold the most logic and are the easiest to test thoroughly |
| Backend | None | Nothing to host, pay for or secure |

### Layers and folders

```text
app/                 start-up, flavour config, router, five-tab shell, More page,
 │                   background entry point (from Phase 0B)
 ▼
features/            one folder per module; each exposes one public file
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

| Name | Meaning |
| --- | --- |
| Engine | Owns business rules used by several features, and its own tables. Only an engine writes its tables |
| Service | A thin wrapper over the operating system or input and output. No business rules |
| Repository | Data access for one owner's tables, built on its DAO. A concrete class |
| DAO | The Drift accessor for one owner's tables, used only inside that owner's folder |

The ledger owns accounts, cards, Cash and categories. Their screens live in the expenses feature. The capture inbox owns drafts, the identity hash and merchant memory. The full folder map, the import rules and the naming rules are in [docs/architecture.md](docs/architecture.md).

### The ledger: data model

Every money event is one row in `ledger_transactions` with two or more rows in `postings`.

```text
accounts               id, kind, name, bank_name, bank_code, last4, bill_due_day, is_default, created_at, removed_at
                       kind: bank | credit_card | cash | category | income | loan
                             | adjustment | write_off | opening
categories             account_id → accounts, colour, icon, sort_order
ledger_transactions    id, kind, payment_method, channel, occurred_at (UTC ms), local_date,
                       merchant, note, refund_of, revision, created_at, updated_at, deleted_at
                       kind: expense | refund | income | transfer | card_payment | loan
                             | repayment | write_off | adjustment | opening_balance
postings               id, transaction_id, account_id, amount_paise (≠ 0)
                       UNIQUE (transaction_id, account_id)
transaction_sources    draft_id (primary key), transaction_id, role, linked_at      (capture inbox)
balance_checkpoints    id, account_id, as_of, actual_paise, source, note, created_at, deleted_at
transaction_revisions  id, transaction_id, revision, action, snapshot_json, reason,
                       operation_id, changed_at
people                 id, name, created_at                                         (lending)
loans                  account_id → accounts, person_id → people                    (lending; what it was
                       for is in its transaction)
```

**The sign convention.** Every posting says how much moved into (+) or out of (−) one account, and the postings of a transaction always sum to zero. A bank account, Cash or a loan has a positive balance when you have money or are owed money. A credit card has a negative balance for the amount you owe and a positive one for a credit on the card. A category's positive balance is spending, and an income account's negative balance is income.

Examples:

| Event | Postings |
| --- | --- |
| ₹62 by UPI from Primary | Snacks +6200 · Primary −6200 |
| ₹1,299 on the Kiwi card | Shopping +129900 · Kiwi −129900 |
| ₹705 on Kiwi paid by UPI QR | Travel +70500 · Kiwi −70500 (method Credit Card, channel upi_qr) |
| ₹300 refund of the ₹1,299 order to the card | Kiwi +30000 · Shopping −30000 |
| ₹5,000 lent to Arun | Loan (Arun) +500000 · Savings −500000 |
| ₹1,500 of it repaid | Primary +150000 · Loan (Arun) −150000 |

Each loan is its own account, so "oldest loan first" is written directly into the postings. A write-off moves a loan balance to a written-off account, which is never spending.

**Payment method.** `payment_method` is stored on its own, next to the funding account (the posting that is not a category) and the channel (how the SMS says it happened). The ledger rejects a combination that does not fit:

| payment_method | Funding account | Set by |
| --- | --- | --- |
| upi | bank | The form and SMS |
| credit_card | credit_card | The form and SMS |
| cash | cash | The form and the capture line |
| debit_card, net_banking, auto_debit | bank | SMS only; no new button in the form |

It is required for expenses, refunds, loans and repayments, and empty for the other kinds. The three SMS-only methods count as UPI in Today's UPI, Credit Card and Cash split and in every total by method, because Loopd has only those three methods (your decision, 17 November 2026); the stored method still records how the money left.

**Refunds.**

- A refund always points to its original purchase (`refund_of` is required), and the total refunded can never exceed the original. A credit SMS with no known original stays in the Review Inbox as an unclear item. The one exception is a card refund the owner saves as "Not in Loopd": it only comes off that card's bill and is never spending (owner, 29 December 2026).
- The refund's `payment_method` and funding account describe where the money actually came back: the same card, a bank account, or cash.
- Spending reports attribute a refund to the **original's** category, method and card. Balances use the **actual** destination. Example: a ₹1,299 card purchase refunded to Savings by UPI gives Savings +129900 and Shopping −129900. Shopping and the card's spending both fall to zero. The card still shows ₹1,299 owed, because that is still true, and the UPI total does not change.
- On a card's bill, a refund that comes after the bill is made, while it is still owed, comes off that bill, as the bank then asks for less. Once the bill is paid, or for something bought since, it comes off the bill of the day it came back (owner, 31 December 2026, replacing 29 December 2026).
- A refund counts in the month of the original purchase, so a month's total never changes because of a later month. There is no cash-flow mode (your decision, 18 November 2026, replacing the switch chosen on 17 November). In the Money tab's list, a refund still appears on the day it came back.
- A purchase with live refunds cannot be deleted directly. You see its refunds and choose to edit the purchase, or to delete it together with its refunds as an explicit action. Nothing is removed silently.

**Many SMS, one transaction.** The capture inbox links drafts to transactions:

```sql
CREATE TABLE transaction_sources (
  draft_id       TEXT PRIMARY KEY REFERENCES capture_drafts(id),
  transaction_id TEXT NOT NULL REFERENCES ledger_transactions(id),
  role           TEXT NOT NULL
                 CHECK (role IN ('primary', 'evidence')),
  linked_at      INTEGER NOT NULL
) STRICT;

-- At most one primary per transaction; any number of evidence links.
CREATE UNIQUE INDEX transaction_sources_one_role
  ON transaction_sources (transaction_id, role)
  WHERE role = 'primary';
```

- The primary key on `draft_id` means a draft belongs to at most one transaction.
- The two messages of a card bill or own transfer show as one Review Inbox card and save nothing unless you correct them into an expense. An SMS for an expense you already typed in is `evidence`, which changes no money.
- A transaction has at most one primary SMS. The rule spans several rows, so the ledger engine checks it, and the health check confirms it.
- A draft gets its future transaction id when it is created, so confirming it twice (from the app and from the notification) cannot create two transactions.

**Balances.** Loopd keeps no bank, card or cash balances (owner, 23 November 2026). The income, transfer and card payment kinds and the `balance_checkpoints` table stay in the schema, so data saved by earlier builds stays valid, but no screen writes them.

**Edits and undo.**

- Every create, edit, delete and restore adds a row to `transaction_revisions` with a full snapshot. History is never rewritten.
- An edit replaces the postings inside one database transaction and keeps the transaction's id, its SMS links and its refund links.
- A delete is a soft delete.
- Undo applies the previous snapshot as a new revision, and only while nothing has changed since; otherwise it says it cannot undo.
- The two messages of a card bill or own transfer become one Review Inbox card when they have the same amount and arrive within ±3 days of each other (owner, 21 November 2026).

**Guards.**

- Only the ledger can import the ledger DAO (checked in CI).
- Every kind has a fixed posting shape.
- Postings must sum to zero, with at least two of them.
- Amounts are never zero, and an account appears once per transaction.
- Tables are SQLite `STRICT` and foreign keys are on.
- Money is in 64-bit integer paise only.
- A health check (sums, legs, refunds within originals, method matching the funding account) runs in tests, on debug starts and after every restore.

### Keys and encryption

| Key | Created | Stored | Protected by |
| --- | --- | --- | --- |
| Keystore master key (AES-256-GCM) | First launch, inside the Android Keystore | Never leaves the Keystore | Hardware or the secure area of the chip |
| Database key (256-bit random) | First launch | Encrypted blob in app-private storage that is never backed up | The master key, through Tink's `AndroidKeystore` helper |
| Vault keyset (Tink streaming) | First vault file | Encrypted keyset blob | The master key |
| Backup master key | When backup is set up | Encrypted blob, plus a copy wrapped by your passphrase inside every backup | The master key, and your passphrase through Argon2id |

- **Libraries, pinned.** Checked on Maven Central on 16 November 2026: `com.google.crypto.tink:tink-android` **1.24.0**, and `org.bouncycastle:bcprov-jdk18on` **1.86**, used only for Argon2id. 1.87 is the newest release but only five days old; it is taken once it is two weeks old and its release notes are clean. Each library is added in the phase that first uses it.
- **Primitives.**
  - Files and backups: Tink streaming AES-GCM-HKDF (AES-256, 256 KiB segments, chosen from the Phase 0B results on 17 November 2026), with associated data binding each file to its identity.
  - Small secrets: AES-256-GCM in the Keystore.
  - Passphrase: Argon2id at 128 MiB memory and 4 iterations, tuned on your phone (about 1.1 seconds).
- `AndroidKeysetManager` **is not used.** In Tink 1.24.0 it quietly stores keysets unencrypted when the Keystore fails, and it tries to read a keyset as unencrypted when decryption fails. Tink's own documentation advises against relying on it. Instead:
  - Keysets are saved only in encrypted form, through Tink's `AndroidKeystore` helper and encrypted keyset serialisation, which have no unencrypted path.
  - One Kotlin class writes key material, and it has a single, encrypted-only write method.
  - A CI check fails the build on `AndroidKeysetManager`, `CleartextKeysetHandle` or unencrypted keyset serialisation.
  - Tests check that the stored bytes cannot be read as a plain key, and that a missing Keystore key raises an error instead of falling back.
  - At start-up, a test value is wrapped and unwrapped. If that fails, the app shows a recovery screen and never starts in a weaker mode.
  - Keystore calls run one at a time on one background thread.
- **Keystore key settings.** No fingerprint requirement and no "unlocked device" requirement, because SMS handling, reminders and backups run while the phone is locked. App lock and the vault's fingerprint prompt control access; they are not the encryption.
- **Large files** are encrypted and decrypted in a stream, one segment at a time, and written to a temporary name before being renamed. A PDF is decrypted to a private temporary file, because Android's PDF renderer needs one; that file is deleted on close, on app lock and at every start.
- **Compatibility.** Every encrypted file and backup records a format version. Committed fixture files from every version must still decrypt in every build.
- **Not production-ready until proven on your phone.** Phase 0B stress-tests the Keystore on your Tecno phone (1,000 wrap-and-unwrap cycles, including after a restart). It also benchmarks streaming encryption and Argon2id against the targets in Phase 0B below. Until those pass, the encryption design is unverified.

### Backup lifecycle

**What a backup is (format version 1).** One backup run produces an index file and one or more part files, written into the folder you chose:

```text
loopd-<run>.lpdb           header: "LPDB", format version, Argon2id settings, salt,
                           backup key id, backup key wrapped by your passphrase
                           + Tink stream (the header is its associated data) holding the
                           manifest: app and schema version, parts with sizes and SHA-256,
                           entries and where each lives
loopd-<run>-p0001.lpdp     Tink stream (associated data: run id + part number) holding a
loopd-<run>-p0002.lpdp     tar archive of whole entries; files larger than a part are split
…                          across numbered members
```

- The database entry is an encrypted copy made with SQLCipher's `sqlcipher_export` under a fresh random key, which travels inside the encrypted manifest. No unencrypted copy is written to disk.
- Vault files are decrypted from the vault stream and sealed straight into the backup stream, so a backup does not depend on this phone's keys.
- The index is written last, so a run without a readable index is not a backup.

**Stages.**

1. **Setup.**
   - You choose a passphrase (minimum length still to decide) and a folder in the system folder picker. The app keeps permanent access to that folder.
   - A random backup key is created. It is wrapped by the Keystore for the weekly runs, and by your passphrase through Argon2id for every backup file. The passphrase itself is never stored.
2. **Weekly backup.**
   - WorkManager starts a normal background job. It needs no visible notification and does not use the foreground-service time Android 15 limits.
   - At the start of a run, the database copy is taken and the run's plan (which entries go into which part) is saved.
   - Each job execution writes whole parts and records each finished part.
3. **Interruption and resume.** If Android stops the job (time limit, low battery, restart or the app being closed), the part being written is discarded and the next execution continues from the last finished part, with the same database copy. If any foreground service is ever used for a manual backup, Android 15's `onTimeout` call is handled the same way: save progress, stop within seconds and resume later. A run that has not finished within 7 days is abandoned and its parts are removed.
4. **Verification.** After the index is written, the run reads everything back: every part's SHA-256, and every stream authenticated. Only then does the run count as successful.
5. **Retention.** Files are never overwritten; every run has its own names. Older backups are removed only after a new one is verified, and only files the app created. At least the last three successful backups are kept. Whether a fourth, older one is also kept is still your decision.
6. **Restore.**
   - Read the index and unlock the backup key with your passphrase.
   - Check every part and entry, and restore into a staging folder.
   - Run the integrity and ledger health checks and the migrations.
   - Create new keys for this phone, then swap the staging folder in. The old data stays until the swap succeeds.

**When things go wrong.**

| Problem | What happens |
| --- | --- |
| Folder access lost (folder deleted, provider removed) | The run stops at once and asks you to choose the folder again; the Today nudge appears after 7 days |
| Out of space | Stop and notify |
| Provider error or timeout | Retry with growing waits, three tries within a day, then notify |
| Read-back check fails | Remove the new files if allowed, retry once, then notify |

A cloud provider only accepts the files; its own app uploads them later, because Loopd does not use the internet for backups. Some providers may not offer folder access at all, so Phase 0B tests the providers on your phone. The fallback is a local folder that your own sync app copies.

**What can be recovered.**

| Situation | Data on the phone | Old backups | New backups |
| --- | --- | --- | --- |
| Same phone, passphrase forgotten | Untouched | Restorable on this phone only | Continue; a new passphrase can be set (how is still to decide) |
| New phone or reinstall, passphrase known | Restored | Readable | Continue with the same passphrase |
| New phone or reinstall, passphrase forgotten | Lost | Cannot be opened by anyone | Start fresh |
| A damaged backup file | — | That one refused; older ones still work | Continue |

Changing the passphrase creates a new backup key and an immediate fresh backup. Older backups still need the old passphrase on another phone.

### Errors, logging and code standards

- **Errors.** A sealed family of app exceptions (storage, keys, platform, validation and so on). Raw exceptions are converted at the data and platform edges, and the screens turn them into words through one mapping. A result type is used only where an outcome is expected rather than exceptional, such as parser results and form validation.
- **Logs.** Structured events with safe fields only (bank code, template, counts), kept on the phone. Message text, amounts, digits and names are never written, with a redaction pass as a safety net.
- **Code standards.** snake_case files with role suffixes (`_screen`, `_sheet`, `_notifier`, `_repository`, `_dao`, `_engine`, `_service`). Strict analyzer modes and lints, `dart format` checked in CI, and doc comments on the public APIs of engines and packages.

### Testing and CI

| Test | What it covers | Runs |
| --- | --- | --- |
| Unit | Ledger rules and invariants, lending allocation, reminder timing with a fake clock, validators, redaction | Every push |
| Database | DAOs on a test database; SQLCipher encryption proven on a real file; generated migration tests for every schema version | Every push |
| Parser fixtures | Scrambled SMS per bank and date format, duplicates, card-bill pairs | Every push |
| Widget and golden | Screens with faked providers; design-system components in both themes | Every push (goldens on Linux only) |
| Kotlin | Key storage, schedule store, crypto formats and backup format (fixtures from every version) | Every push |
| Backup round trip | Back up, delete app data and keys, restore with the passphrase, compare every table, total and file hash | Before every release, on a device |
| Integration | App launch, add an expense, paste an SMS and confirm, back up and restore | On demand and before a release |

- There is no coverage percentage target. Money, data integrity, security and the main journeys must be covered.
- The pipeline runs on GitHub Actions: format, analyse, the architecture check, Dart tests, Kotlin tests, and release builds of both flavours with a permission check (no internet permission in the store build, and none in the personal build before Phase 6; no SMS permissions in the store build).
- How often the iOS compile check runs is still your decision. Until then it runs only when started by hand.

### Build flavours

- Two Android flavours, `personal` and `store`. The personal build is `com.pursoth.loopd`; the store build is `com.pursoth.loopd.store`, so both can sit on one phone (30 December 2026).
- The flavours differ only in configuration, manifests and the personal-only native source set. The Dart business code is the same.
- Android's automatic backup and phone-to-phone transfer are switched off for the app, because Keystore keys do not travel.

### Feasibility summary

| Topic | Verdict | Condition or limit |
| --- | --- | --- |
| SMS detection | Feasible on Android in the personal build | Play approval not assumed; none on iOS |
| Ticket notification that stays until Done | Feasible on Android | iOS shows a standard notification that cannot be pinned |
| Digital Wellbeing | Feasible on Android | Needs usage access; not feasible on iOS |
| Document encryption | Feasible | Tink streaming encryption; speed to be confirmed on your phone in Phase 0B |
| Encrypted backup to a folder you choose | Feasible | Through the system folder picker, with no cloud API; providers vary |
| Offline assistant | Feasible as rules | Language features are out |
| Home-screen widgets | Feasible; postponed (revision 3.9) | Buttons and read-only figures; no typing inside a widget |
| Floating bubble | Feasible on Android, with a cost; removed (revision 3.9) | Details below |
| Fully offline | Feasible | The store build ships without the internet permission, checked on every build. The personal build uses it only for bank emails from Gmail (revision 3.5) |

### The floating bubble, honestly

**Removed on 30 December 2026 (revision 3.9).** This is why it was built last, and why it was dropped.

A bubble over other apps needs the "Display over other apps" permission, which is a restricted setting for sideloaded apps on Android 15 and later ([explanation](https://androidauthority.com/android-15-restricted-settings-sideloading-3481098)). It also needs a foreground service for as long as the bubble is shown, which Android displays as a permanent notification. That is the only always-on component in the product.

It is therefore opt-in, off by default, removed while the screen is off, and built last. Android's own Bubbles feature is reserved for conversations, so it is not used. A bubble is not possible on iOS.

### Battery and consistency

- Nothing polls. Work happens when an SMS arrives, an alarm fires, the phone restarts, once a day for screen time, and once a week for the backup.
- SMS parsing and import run off the main thread.
- Every money change is one database transaction through the ledger engine.
- Each SMS has a unique identity hash, so importing twice is harmless.
- Reminders are derived from records and can always be rebuilt from them.

Targets to measure, not results: a usable Today screen within 1.5 seconds of a cold start on a mid-range phone, and smooth scrolling with 10,000 transactions.

### Technical limits to keep in mind

- The Android Keystore is unreliable on a small share of phones. If Phase 0B shows problems on yours, the choice is between refusing to run and a passphrase at app start.
- The SQLCipher build bundled by the `sqlite3` package can lag behind the newest SQLite version. Drift's documentation now favours SQLite3MultipleCiphers, which can read and write the SQLCipher 4 format. It is the documented fallback if the SQLCipher build ever causes trouble.
- The `sqlite3` package downloads its prebuilt library during the build, never at run time.
- iOS: Tink's iOS library has no streaming encryption. If iOS is ever built, Tink's C++ library is tried first, and a Swift implementation tested against shared fixture files only if that fails.

## 14. Android and iOS compatibility matrix

Android is where everything is built, tested and used. On iOS, "Not Yet Verified" means the feature comes from shared Flutter code and compiles, but has never run on a real iPhone. "Coming Soon" means it needs Swift work that waits for a device.

| Feature | Android | iOS | Class |
| --- | --- | --- | --- |
| Today dashboard | Yes | Not Yet Verified | Cross-platform |
| Expenses with accounts and cards | Yes | Not Yet Verified | Cross-platform |
| Lending and repayments | Yes | Not Yet Verified | Cross-platform |
| Notes | Yes | Not Yet Verified | Cross-platform |
| Tasks with reminders | Yes | Not Yet Verified; at most 64 pending notifications per app ([Apple engineer](https://developer.apple.com/forums/thread/811171)) | Cross-platform |
| Tickets and documents entered by hand | Yes | Not Yet Verified | Cross-platform |
| Offline assistant | Yes | Not Yet Verified | Cross-platform |
| Encrypted database | Yes | Not Yet Verified | Cross-platform |
| Encrypted backup, restore and vault files | Yes | Coming Soon; needs iOS crypto work (Tink C++ first) | iOS-limited |
| App lock | Yes | Not Yet Verified | Cross-platform |
| Paste a message to get a transaction card | Yes | Not Yet Verified | Cross-platform |
| Automatic SMS detection for payments and tickets | Yes, personal build | Not possible | Android-specific |
| Bank alert emails fetched from Gmail | Yes, personal build (Phase 6) | Not built | Android-specific |
| Transaction card as a notification | Yes | Not applicable | Android-specific |
| "Save to Loopd" from selected text | Yes | No equivalent | Android-specific |
| Floating bubble | Removed (30 December 2026) | Not possible | Android-specific |
| Four-stage reminder as one updating notification | Yes | Separate notifications in one group | iOS-limited |
| Final ticket notification that stays until Done | Yes | A standard notification that cannot be pinned | iOS-limited |
| Sharing a file or text into the app | Yes | Coming Soon; needs a Swift share extension | iOS-limited |
| Hiding content in the app switcher | Yes, and screenshots are blocked | Cover screen only, Not Yet Verified | iOS-limited |
| Home-screen widgets | Postponed (30 December 2026) | Coming Soon; needs a Swift widget | iOS-limited |
| Digital Wellbeing | Yes | Hidden | Not currently feasible on iOS |

## 15. Phased roadmap

Fifteen phases, 0 to 14: the architecture and project structure first, core modules next (with bank email alerts added as Phase 6 on 8 December 2026), then your picks (Phases 11 and 12), later ideas (Phase 13), and hardening and release last. Phase 15, widgets and the floating bubble, was dropped on 30 December 2026. Estimates are focused days of about six hours and carry roughly 30% uncertainty either way. No time is allocated to anything removed in section 12.

[embedded content: Roadmap · 13 phases, 4 release gates

Each diamond is a release gate reached when the phase before it passes its checks. Day counts are cumulative.

### Phase 0: Architecture, project structure and spikes (9 days)

Phase 0 has two parts. Part A needs no phone. Part B needs your phone.

#### Phase 0A: Architecture and project foundations (4 days), done

| Item | Detail |
| --- | --- |
| Status | **Done on 17 November 2026** and approved by you. Tested on your Tecno Pova Curve 5G: the app launches into the five tabs, the Keystore-protected key is created, survives a restart and reaches Dart, and the encrypted database opens |
| Objective | Agree the architecture before any feature code (done on 16 November 2026), then build the foundations every later phase uses |
| Decisions | Recorded in `docs/adr/` (0001 to 0017) and summarised in section 13 |
| Features | `docs/architecture.md`; strict lints and formatting; the architecture check script; minSdk 35; `personal` and `store` flavours with the application id `com.pursoth.loopd`; Android backup switched off; the Pigeon bridge with Keystore-protected database key storage; the encrypted database (SQLCipher) opening an empty schema, with the schema snapshot and migration test set-up; logging with redaction, including key events that never show key bytes; the app exception family; route constants; an app that launches into the five-tab shell with placeholder pages, its tab bar drawn to the mockups; the CI pipeline with the release-permission check |
| Not included | Any feature, the design system, the ledger and the other engines, the background entry point (Phase 0B), SMS code and permissions (Phase 3), Bouncy Castle (added with backup) |
| Technical dependencies | The approved mockups and architecture |
| Risks and platform restrictions | Over-designing for features that may never come. Each folder has to serve a named phase, and no empty folders are created |
| Tested on Android | Dart and Kotlin tests pass; both flavours build; the release builds have no internet permission; the app launches into the shell and opens the encrypted database on your phone. The pipeline runs on the pull request |
| Needs an iPhone | Nothing. The iOS project only has to compile |

The folder structure Phase 0A creates (later folders arrive with their phase):

```text
lib/
  main.dart
  app/            start-up, flavour config, router, five-tab shell, placeholder pages
  core/
    database/     AppDatabase, encrypted opening, migrations
    security/     database key access through the bridge
    platform/     Pigeon-generated interface
    logging/      structured logs with redaction, and the log on the phone
    errors/       app exceptions
    routing/      route path constants
pigeons/          the Pigeon interface definition
tool/             architecture check, release-permission check
drift_schemas/    committed schema snapshots
android/app/      flavours, Kotlin key storage and bridge, JVM tests
test/             mirrors lib/; tool tests
integration_test/ app launch test
docs/architecture.md, docs/adr/
.github/workflows/ci.yml
```

#### Phase 0B: Native spikes on your phone (5 days), done

| Item | Detail |
| --- | --- |
| Objective | Prove the riskiest native pieces on your own phone before building on them |
| Features | SMS receiver and inbox read; a ticket notification that shows on the lock screen, stays until Done and survives a restart; reading app usage; the headless background engine started by WorkManager, with the single-writer handover; Keystore stress test (1,000 wrap-and-unwrap cycles, and after a restart); Tink streaming benchmark (1, 10, 50 and 200 MB; 1 MB and 4 KB segments); Argon2id tuning; writing to and reading back from the folders and cloud providers on your phone; interrupting a long background job and resuming it |
| Pass marks | A 20 MB PDF decrypted in under 1 second; a 10 MB photo encrypted in under 1 second; no memory failure at 200 MB, with under 10 MB of extra memory; Argon2id between 0.5 and 1.5 seconds; no Keystore failures |
| Technical dependencies | Phase 0A; your phone, a Tecno Pova Curve 5G on Android 16 (HiOS 16.3) |
| Risks and platform restrictions | A manufacturer's battery policy may delay the receiver or alarms. Tecno's HiOS manages background apps strictly, so the spikes also check its auto-start and battery settings. Android 16 adds stricter limits on background job run time, which the background-engine spike measures. The restricted-settings step for a sideloaded build has to be walked through on your phone. If the Keystore proves unreliable, a key decision returns to you |
| Tested on Android | Every spike and benchmark, on your phone, with the results recorded in the ADRs. The encryption design counts as verified only after this |
| Needs an iPhone | Nothing. The iOS project only has to compile |

### Phase 1: Design system and Today shell (8 days), done

| Item | Detail |
| --- | --- |
| Objective | Make the look real before features exist, so later screens are assembled from finished parts |
| Features | Colour, type, spacing and motion tokens; core components (cards, chips, sheets, animated switch, animated tick, payment-source strip, stacked cards); five-tab shell with Today, Money, Travel, Planner and More; Today with empty states; the More tab with its settings groups; capture sheet shell; light and dark themes with the theme switch |
| Technical dependencies | The approved mockups in docs/mockups |
| Risks and platform restrictions | Custom components cost more than stock ones, so the component list is fixed up front |
| Tested on Android | Component gallery and visual tests in both themes |
| Needs an iPhone | A visual check on a real device. Until then, Not Yet Verified |

### Phase 2: Expenses with UPI, Credit Card and Cash (12 days), done

| Item | Detail |
| --- | --- |
| Status | **Done and approved by you on 28 November 2026** (PRs #29 to #43) |
| Objective | A manual expense tracker you can use every day, with data that is safe |
| Features | Bank accounts and cards with nickname, last four digits and default, added from a sheet with a searchable bank list and live preview; the shared expense form with UPI, Credit Card and Cash; categories with the category sheet; totals by period, category, method, account and card, with refunds in the purchase month; editing with history and undo; refunds linked to originals; the Accounts and cards wallet with a billing date on each card (renamed from bill due date, 9 December 2026); encrypted backup and restore with its screen, read-back verification and keeping the last three backups; app lock; app-switcher privacy |
| Technical dependencies | Phase 1 components. The ledger engine (section 13) and the first version of the backup engine are built here; Bouncy Castle is added for Argon2id |
| Risks and platform restrictions | The backup format must carry a version from its first release |
| Tested on Android | Everything, including restore onto a clean install |
| Needs an iPhone | File picker, biometric lock and cover screen. Not Yet Verified |

### Phase 3: SMS capture and Review Inbox (10 days), done

| Item | Detail |
| --- | --- |
| Status | **Done and approved by you on 1 December 2026** (PRs #44 to #57). SMS setup, import and Review Inbox (#44); self transfers, card bills, Lent, your name and logo (#45); payment notifications and their fixes (#48, #49); SMS formats (#51, #52); paste or share (#53, #54); bank accounts with 3 digits (#55); who a mandate was for (#56); paid standing instructions, and debits still to come left out (#57). The 95% target was reached. No tool to export scrambled messages was needed, so none was built: every fixture is made up. Details, and what is Not Yet Verified, are in `proposal-status.md` |
| Objective | Payments arrive as cards that you confirm |
| Features | SMS setup with the restricted-settings guide; first-run import; receiver and inbox scan; templates for your banks; sender-code matching; method and account identification, card before UPI; ATM, own-transfer, salary and card bill messages as Review Inbox cards that are not spending; duplicate matching; pairing the two messages of a card bill or own transfer into one card; the transaction card on Today (stacked), in the Review Inbox (with its opening animation) and as a notification; the single Review button for unclear items; delete with Undo; "Not a payment"; paste or share a message as the alternative; merchant memory |
| Technical dependencies | The SMS spike; scrambled fixtures exported from your phone; your list of banks and cards. The capture inbox engine is built here |
| Risks and platform restrictions | Formats from banks you do not use are untested. Templates break when a bank rewords. A message deleted before the scan is lost. This flavour is not for Google Play |
| Tested on Android | A replay over your own inbox, measured against the 95% target |
| Needs an iPhone | Only the paste path exists on iOS. Not Yet Verified |

### Phase 4: Lending and repayments (6 days), done

| Item | Detail |
| --- | --- |
| Status | **Done and approved by you on 3 December 2026** (#58, with fixes from your phone test in #59 and #60). You approved the screens the same day (L1 to L7, 5 and Today), and asked for simple code and one final pull request. Details in `proposal-status.md` |
| Objective | Replace the mental list of who owes what |
| Features | Everything in section 6: people, loans, repayments of any amount, balances with progress, the person page, history, statement, suggested repayment from a bank credit, and turning a UPI payment to a person into a loan |
| Technical dependencies | The ledger engine from Phase 2 and the SMS pipeline from Phase 3 |
| Risks and platform restrictions | Matching a name in an SMS to a person is fuzzy, so it is only ever a suggestion |
| Tested on Android | Everything, including a check that lending never changes spending totals |
| Needs an iPhone | Reminder notifications. Not Yet Verified |

### Phase 5: Travel tickets and reminders (11 days)

| Item | Detail |
| --- | --- |
| Objective | Tickets are stored, and the final ticket is on your lock screen 15 minutes before departure |
| Features | The Travel list with All, Train and Bus tabs; manual tickets and planned trips; train and bus ticket details; ticket documents; ticket detection from IRCTC and TNSTC SMS, with the journey-day bus message updating the same ticket; call conductor; share to app; the journey notification, counted from departure (the ticket 15 minutes before; the reminder 2 hours before was removed on 12 December 2026), with Show Ticket and Done; re-posting after a restart; the exact-alarm permission flow; the card bill reminder at 9:00 am on the due date, every month (owner, 23 November 2026; on hold until the owner says, 8 December 2026) |
| Technical dependencies | The notification spike; the SMS pipeline. The reminder engine and the encrypted file store are built here and reused by Planner and the Vault |
| Risks and platform restrictions | Refusal of exact alarms. Manufacturer battery policies. Ticket SMS wording varies far more than bank SMS. What shows on the lock screen depends on your phone's settings |
| Tested on Android | Stage timing with a fake clock in tests, then real trips on your phone and one other brand |
| Needs an iPhone | Reminder behaviour is Not Yet Verified. Sharing into the app is Coming Soon |

### Phase 6: Bank email alerts (about 8 days, sized again after the spike), added by you on 8 December 2026

| Item | Detail |
| --- | --- |
| Status | **Changed on 8 December 2026 (revision 3.5, ADR 0019).** The spike (ADR 0018) and part 2 read Gmail's notifications, which was not reliable on your phone. Loopd now fetches bank emails from Gmail itself, over IMAP with an app password, read-only, when it opens. The notification reader is removed. The sign-in screens (round 30, E7 to E11) were approved on 8 December 2026; the build is next |
| Objective | Payments that send only an email, because the bank no longer sends an SMS for them, still arrive as cards that you confirm |
| Step 1: the spike, done | A notification reader in Loopd Spikes (ADR 0018). Superseded: reading worked, but Gmail's notifications were not dependable |
| Features | The optional alert email on each bank account and credit card; connecting each alert email's Gmail with an app password, kept encrypted on the phone; fetching new bank emails, read-only, when Loopd starts and on Check now (owner, 13 December 2026: and by pulling Today down; no longer each time Loopd comes back), only from the banks' alert addresses and only after the mailbox was connected; email templates for your banks; one card when the SMS and the email describe the same payment; paste or share of the email text as the fallback. No live notification for an email, and nothing in the background. Design in section 5, "Bank emails" |
| Technical dependencies | The Phase 3 parser, capture inbox and matching; the Keystore key store (ADR 0009); a Kotlin IMAP client in the personal flavour only; your bank alert emails, kept only in `private-sms/` on your Mac |
| Risks and platform restrictions | The personal build needs the internet permission for the first time; the store build must stay offline, checked on every build. Google may stop app passwords for IMAP. A bank may change its alert address. Not for Google Play, as for SMS |
| Tested on Android | A replay over your bank emails; on your phone, connecting each mailbox, real payments under ₹500 from each bank you use, a wrong app password, no internet, and a payment SMS still arriving live after a check |
| Needs an iPhone | Not built: the iOS build has no internet. Paste only, Not Yet Verified |

### Phase 7: Planner: Notes and Tasks (9 days), done

| Item | Detail |
| --- | --- |
| Objective | Capture a thought or a to-do in seconds, and see what is due on Today |
| Features | Everything in section 8 for Notes and Tasks: colour note cards with tap actions, the add note and add task sheets, checklists, quick capture, share and text-selection entry, repeat rules, reminder actions, and the Task reminders screen with snooze, the daily summary at a time you choose, and quiet hours for tasks |
| Technical dependencies | The reminder engine; the capture sheet; Kotlin entry points for share and selected text |
| Risks and platform restrictions | Scope creep is the main risk. Monthly repeats need care at month ends |
| Tested on Android | Everything |
| Needs an iPhone | Task reminders are Not Yet Verified. Sharing into the app is Coming Soon |
| Status | **Done and approved by you on 11 December 2026** (#107 to #110). Notes (#107); Tasks, which went into `develop` without a pull request (11 December 2026, kept by you); task reminders with Done, Snooze, the daily summary and quiet hours (#108); Save to Loopd and a note's line to a task (round 32, #109 and #110). You dropped the 30 min lead and chose to hold task reminders in quiet hours until 07:00. Details, and what is Not Yet Verified, are in `proposal-status.md` |

### Phase 8: Document Vault and backup completion (7 days)

| Item | Detail |
| --- | --- |
| Objective | Keep personal documents encrypted, viewable and recoverable |
| Features | Everything in section 8 for the vault, including category icons and the new category sheet; vault files added to the backup; the optional weekly automatic backup, resumable after interruption; the full backup and restore round-trip test; document expiry reminders (read-back verification and keeping the last three backups moved to Phase 2, owner, 18 November 2026) |
| Technical dependencies | The encrypted file store from Phase 5; the app lock; the reminder engine |
| Risks and platform restrictions | Memory use when decrypting large files. A forgotten backup passphrase cannot be recovered |
| Tested on Android | Encryption round trips and a restore onto a clean install |
| Needs an iPhone | Vault encryption is Coming Soon on iOS (needs iOS crypto work); file import Not Yet Verified |
| Status | **Done and approved by you on 12 December 2026** (#112 to #116). The Vault screens drawn (round 33, #112); the Vault with its lock (#113); Vault files in the backup with the round-trip test (#114); sharing a file in as a ticket or a document, Share in place of Export, the Other category in place of Travel, and expiry reminders (#115); the weekly automatic backup, only while charging and resumable (#116). Details, and what is Not Yet Verified, are in `proposal-status.md` |

### Phase 9: Digital Wellbeing (6 days)

| Item | Detail |
| --- | --- |
| Objective | See where your phone time goes, inside the same app |
| Features | Everything in section 9: usage access setup, today and seven-day views, per-app breakdown, hourly pattern, weekly summary, the Today card, daily snapshots |
| Technical dependencies | The usage spike; the daily job; chart parts from the design system |
| Risks and platform restrictions | Usage access is a restricted setting for sideloaded apps. Manufacturers differ in what they report. History starts on the day access is granted |
| Tested on Android | A week of figures compared with the system's own screen-time view on your phone |
| Needs an iPhone | Not built for iOS |
| Status | **Done and approved by you on 12 December 2026.** The screens drawn first (round 34: allowing usage access, the first days, most used this week; round 35: a day picked); screen time counted from Android's usage events, with real app icons, More's tile and Today's hourglass (part 1); each finished day saved, with a daily job and a catch-up when Loopd opens (part 2); tapping a day's bar to see that day (part 3); and Today's Screen time card (part 4). Still to come: a week of figures compared with Android's own Digital Wellbeing on your phone. Details, and what is Not Yet Verified, are in `proposal-status.md` |

### Phase 10: Offline assistant (5 days), completes the core product

| Item | Detail |
| --- | --- |
| Objective | Type one line to create or look up anything in the app |
| Features | Everything in section 10: the capture sheet with live chips, create commands, typed questions (the Ask rows were removed on 19 Dec 2026), text tools, local summaries, examples for unknown input |
| Technical dependencies | All earlier modules, because commands create drafts in them and read from them |
| Risks and platform restrictions | People phrase things in many ways. The grammar stays small and the app shows what it understands |
| Tested on Android | A fixture file of phrases with expected results |
| Needs an iPhone | Not Yet Verified, though it is plain Dart with no platform code |
| Status | **Done and approved by you on 19 December 2026** (#126 to #131, and part 3). Round 43 drew the missing screens (#126). Part 1 reads the capture line and opens each form filled in (#127). Part 2 answers typed questions and the three summaries (#128); you removed the Ask rows after trying it (19 December 2026). Round 44 drew the sheet again without them (#129): six tiles, and the line at the bottom with its button inside it, built with a payment's day and who was paid (#131). Part 3 added the text tools on the copied text and the examples for a line it doesn't understand, tested on your phone. Details are in `proposal-status.md` |

### Phase 11: Your picks: tickets, trends, money you owe, split a bill, shop history (10 days), done

| Item | Detail |
| --- | --- |
| Objective | Build what you chose on 19 December 2026, each part drawn on the canvas and approved before its code |
| Features | In this order. **1. A ticket from its PDF or a photo:** a ticket shared into Loopd fills in Add trip (PNR, stations, date, time, seat), for you to check and save; the PDF's own text is tried on your phone first, and a photo needs on-device text recognition. **2. Spending trends:** month by month (the last six months), each category this month against last, and spending by weekday. **3. Money you owe:** the mirror of Lending (section 6). **4. Split a bill:** your share is saved as spending and each friend's share as a loan, in one step from Add expense. **5. Shop history:** tap a shop or person you paid to see every payment to them, with this month's and this year's total |
| Technical dependencies | Money, Lending, Travel, the capture inbox and the reminder engine |
| Risks and platform restrictions | Chart polish can absorb unlimited time, so it stays at the three charts above. Text recognition is unreliable on photos of paper tickets, and the recognition library makes the app larger. Nothing detected is saved without your confirmation |
| Tested on Android | Everything, with a real ticket PDF on your phone |
| Needs an iPhone | Not Yet Verified |
| Moved out | Recurring items and upcoming debits were part 3; they move to Phase 12 (owner, 19 December 2026) |
| Status | **Done.** Parts 1 to 5: a ticket from its PDF (#135, #136), spending trends (#137, #138), dues (#140, #141), split a bill (#142, #143) and shop history (#144, merged 20 December 2026) |

### Phase 12: Your next picks: repeating payments, profile, show tickets, background test, job mail (to be sized), chosen by you on 26 December 2026, done

The main rule: Loopd finds it, you tap once, and typing is the last option. Nothing detected is saved without your confirmation.

| Item | Detail |
| --- | --- |
| Objective | Build what you chose, each part agreed and drawn before its code |
| Features | In this order. **1. Repeating payments** in the Planner's Agenda (section 8), in three pull requests: the list, amounts, repeats, Paid, Skip, Stop, Today's card and reminders; then matching detected payments; then "Repeat?" questions and upcoming debits. **2. A profile sheet:** your links and job answers, each with Copy, and your resume from the Vault. **3. Show tickets** from BookMyShow's and District's emails in Gmail, each one confirmed by you (28 December 2026). **4. A background test:** does Loopd wake four times a day for three days on your phone, with normal background jobs and no icon. It failed on its first day. **5. Job mail alerts** depended on it and were dropped (29 December 2026) |
| Technical dependencies | Planner, the expense form and the ledger (part 1); the Vault and its lock (part 2); the capture inbox, your real messages and Gmail (part 3); the background engine (parts 4 and 5) |
| Risks and platform restrictions | HiOS freezes Loopd soon after it leaves the screen, so part 5 was dropped when part 4 failed. Banks and ticket sellers word their messages differently, so each needs a real example |
| Tested on Android | Everything, on your phone |
| Needs an iPhone | Not Yet Verified |
| Moved out | Investments are removed, and the other ideas of 19 December are postponed (TO-DO.md) |
| Status | **Started 26 December 2026.** Part 1's first pull request is built and approved (26 December 2026) |

### Phase 13: Your later ideas (not sized)

**Finished on 31 December 2026:** Where did I park and Decide for me. The hotspot card and One photo a day are dropped (TO-DO.md). Details are in proposal-status.md, "Phase 13".

The ideas you kept on 26 December 2026: **Where did I park**, **Decide for me**, **a hotspot card**, and **one photo a day**.

### Phase 14: Hardening and release (7 days)

| Item | Detail |
| --- | --- |
| Objective | Make the app trustworthy enough to rely on daily. Its seven parts are written up in proposal-status.md, "Phase 14", approved by you on 29 December 2026 |
| Features | Performance pass against the targets; accessibility pass; first-run onboarding and permission walkthrough; the Export logs screen; a personal APK signed on your Mac; README and decision records; a review of TO-DO.md |
| Technical dependencies | All earlier phases |
| Risks and platform restrictions | Polish is time-boxed. Android developer verification for sideloaded apps is planned to roll out globally in 2027, and a free limited-distribution account covers a small number of devices ([guide](https://developer.android.com/developer-verification/guides)) |
| Tested on Android | A full regression checklist, a 24-hour battery check with detection switched on, and a restore drill of a real backup into a second install (an emulator, or the store flavour once it has its own application id) |
| Needs an iPhone | Nothing new. The README states that iOS is Not Yet Verified |

### Phase 15: Home-screen widgets and floating bubble (dropped)

**Dropped on 30 December 2026 (revision 3.9).** Widgets are postponed and the bubble is removed (TO-DO.md). The table below is kept as a record.

| Item | Detail |
| --- | --- |
| Objective | Reach the app's most-used actions without opening it |
| Features | Widgets for quick add, next trip, tasks today and month so far; the opt-in floating bubble that opens the capture sheet; a regression pass |
| Technical dependencies | Everything before it; Kotlin widget layouts; the overlay permission; a foreground service for the bubble |
| Risks and platform restrictions | Overlay is a restricted setting for sideloaded apps. The bubble's service shows a permanent notification and some manufacturers stop it. Widgets cannot contain a text field |
| Tested on Android | Everything |
| Needs an iPhone | Widgets are Coming Soon. A bubble is not possible on iOS |

## 16. Effort and milestones

The core product is complete at day 91 and your Phase 11 picks at day 101. Phases 12 and 13 are not sized, so Android v1.0 comes 7 days after them. A build worth using every day, Expenses with SMS capture, exists at day 39.

There is no deadline. You said on 16 November that time is not a constraint, so the focused days below only size the work and order it. They are not dates.

| Milestone | Phases | Focused days |
| --- | --- | --- |
| Architecture and folder structure agreed | 0A | 4 |
| Money with SMS capture | 0 to 3 | 39 |
| Core product, all nine modules, with bank email alerts | 0 to 10 | 91 |
| Your Phase 11 picks | 0 to 11 | 101 |
| Your Phase 12 picks | 0 to 12 | 101 plus Phase 12 |
| v1.0 Android | 0 to 14 | 108 plus Phases 12 and 13 |

Revision 3.8 removes investments, chooses five parts for Phase 12, and adds Phase 13 for later ideas; neither is sized.

Revision 3.6 changes Phase 11 from 6 days to about 10: budgets are removed, and money you owe, split a bill, shop history and a ticket from its PDF are added. Investments move from after widgets to Phase 12.

Revision 3.4 adds about 8 days: bank email alerts in Phase 6, sized again after its spike. Revision 3.5 keeps that size: the notification reader is replaced by fetching from Gmail.

Revision 3.1 adds one day: Cash and Cash in hand in Phase 2. Revision 3.2 adds three: the background engine and the extra spikes and benchmarks in Phase 0B, the fuller ledger (opening and verified balances, history and undo, refund modes) in Phase 2, and the resumable, verified backup in Phase 8.

How revision 3 moved Android v1.0 from 86 days to 92:

| Change | Days |
| --- | --- |
| Architecture discussion with decision records and the folder structure as the first step (Phase 0A) | +2 |
| More tab, theme switch and new shared components in the design system (Phase 1) | +1 |
| Add account sheet with a searchable bank list, and the category sheet (Phase 2) | +1 |
| Travel list with filters, and separate train and bus ticket details (Phase 5) | +1 |
| Note colours and tap actions, add sheets, and the Task reminders screen (Phase 7) | +1 |
| Lending without due dates and reminders, About screen postponed | 0, small savings absorbed |

How revision 2 moved Android v1.0 from 74 days to 86:

| Change | Days |
| --- | --- |
| Notes and Tasks, Document Vault and Digital Wellbeing added | +20 |
| Cloud assistant and proxy replaced by the offline assistant | -4 |
| Budgets and widgets phase reduced to optional enhancements, with widgets moved out | -2 |
| Global Search removed from the Money phase | -1 |
| Borrowing removed from the Lending phase | -1 |

Phase 15, 7 days for widgets and the bubble, was dropped in revision 3.9. The former 8-day iOS phase is gone; keeping the iOS build compiling is part of each phase.

Running cost is zero. There is no API, no server and no subscription. Fees arise only if you later publish to a store.

## 17. Risks and dependencies

The largest risks are device behaviour on Android and the size of the scope for one developer. Neither is a reason to change the plan, and each has a response built into a phase.

| Risk | Effect | Response |
| --- | --- | --- |
| A manufacturer's battery policy delays the SMS receiver or alarms | Late cards or a late reminder | The inbox scan catches missed messages. A missed reminder is detected on next open with a one-time guide to exempt the app. Proven on your phone in Phase 0 |
| Exact alarms refused | The 15-minute reminder loses precision | It is scheduled ten minutes earlier so it cannot be late |
| The Android Keystore misbehaves on your phone | Keys cannot be read; the app cannot open its data | No weaker fallback is ever used silently. Stress-tested in Phase 0B; if it fails, the choice returns to you. Backups restore with your passphrase |
| The SQLCipher build behind the `sqlite3` package lags or breaks | An upgrade is blocked | Pinned versions; SQLite3MultipleCiphers in SQLCipher 4 mode is the documented fallback |
| A cloud provider does not offer folder access, or uploads late | Backups do not reach the cloud | Tested in Phase 0B; a local folder plus your own sync app as the fallback; a backup counts only after it is read back |
| Android stops a long background backup | A backup is left half-written | Backups are written in parts and resume from the last finished part; the last good backup is never touched |
| Restricted settings on a sideloaded build | SMS and usage access stay off until allowed | One guided step covers all of them |
| A bank rewords its SMS | Cards from that bank become unclear items that need Review | Generic extractor, then a template update with new fixtures |
| Google Play refuses SMS access | No store version with detection | The personal build is the product. Play is in TO-DO.md |
| Android tightens sideloading | More friction installing your own build | Register a limited-distribution developer account before it applies in India |
| No iPhone | iOS problems go unnoticed | The build compiles on every change, and nothing on iOS is described as verified |
| Lost phone or forgotten backup passphrase | Permanent loss of data | Backup nudges, optional weekly backup, and a clear warning when the passphrase is set |
| Nine modules for one developer | Slipping dates | Fixed "not included" lists per module, one droppable optional phase, and approval after every phase |
| Banks stop sending SMS for small payments | Those payments never reach Money | Phase 6 fetches the bank's alert email from Gmail when Loopd opens; paste or share the email text when that fails |
| Google stops app passwords for IMAP | Bank emails stop arriving | Paste or share the email text; the choice comes back to you |
| Cash spending is forgotten | Cash totals are low, because cash spending sends no SMS | Adding a cash expense takes one sheet or one capture line |
| Usage figures vary between manufacturers | Wellbeing totals differ from the system's | Compared over a week in Phase 9 and stated in the screen |

### Dependencies

- Your phone: a Tecno Pova Curve 5G on Android 16 (HiOS 16.3), confirmed on 17 November 2026.
- The banks, cards and ticket services that send you SMS. Received on 15 November.
- Your bank alert emails, for the Phase 6 templates, kept only in `private-sms/` on your Mac, and a Gmail app password for each alert email, entered only on the phone.
- About 200 real messages, with digits scrambled, as parser fixtures. They are exported on your phone by a scrambling tool in the Phase 3 debug build, so raw messages never leave the phone.
- Approved mockups before Phase 1. Reviewed in six rounds; see docs/mockups.
- Your answers in section 19.

The plan needs no account, API key, paid service or Mac.

## 18. Design direction

The interface is colourful but calm: each module has its own accent, and numbers, tickets and documents carry the screen. The approved mockups are the reference for every screen: [docs/mockups](docs/mockups/README.md), viewable on the mockup canvas.

| Element | Direction |
| --- | --- |
| Type | Plus Jakarta Sans for everything, bundled so Android and iOS match, with tabular figures for every amount. JetBrains Mono for PNRs, references and the command line |
| Colour | Neutral surfaces, text in three strengths, one accent per module. Red for overdue and delete; orange for "needs review"; green for Save and Looks Good. UPI is green, Credit Card is violet and Cash is sky blue everywhere |
| Shape and space | A 4-point grid, generous margins, rounded cards and sheets, depth through tonal layers instead of shadows |
| Motion | Short and purposeful: sheets, the Review Inbox cards sliding down from a stack, the green tick on a task, the press-in on a note, sliding switches, and a haptic tick on Looks Good. Honours reduce-motion |
| Touch | A custom press state instead of the Material ripple; 44 to 48 dp minimum targets |
| Themes | Dark and light designed separately, dark first, switched from Today or from More |
| Accessibility | Text contrast of at least 4.5 to 1, text scaling to 130%, spoken labels on amounts and icon buttons |

| Module | Accent | Signature element |
| --- | --- | --- |
| Today | Neutral | A stack of review cards and short cards that disappear when nothing needs you |
| Money | Green, with violet for cards and sky blue for cash | A payment-source strip with a mini card in the bank's colour |
| Lending | Amber | Friend rows with a progress bar of what came back |
| Travel | Indigo | Pass-style ticket cards with train and bus icons and the PNR in monospace |
| Planner | Warm sand, plus six note colours | Colour note cards; a small circle that fills green when a task is done |
| Vault and More | Blue | Solid colour tiles; each Vault category has its own icon and colour |
| Wellbeing | Teal | Bars for days, a ranked list of apps with their icons |
| Assistant | Follows the type being added | One input with labelled chips. No sparkle icons and no gradient, because it is not AI |

The mockups were reviewed in six rounds between 14 and 16 November 2026. Phases 0A, 0B and 1 were finished on 17 November 2026, Phase 2 on 28 November 2026, and Phase 3 on 1 December 2026. Phase 4, lending, was finished on 3 December 2026.

## 19. Questions that still need your answer

Your confirmed decisions are applied and are not reopened here. Each open point states what I will do if you say nothing.

### Answered

- [x] **Your banks, cards and ticket services.** Shared on 15 November: one primary credit card paid by UPI QR, a bank account for small UPI payments, salary, savings and auto-pay accounts, four more credit cards, and IRCTC and TNSTC for travel. Kept out of the repository; only made-up digits appear in the mockups.
- [x] **Lending due dates.** None. Friends repay monthly or all at once.
- [x] **A card shared with family.** Its spending counts as yours.
- [x] **Minimum Android version.** Android 15.
- [x] **The capture sheet.** (a): it stays on every tab. You will confirm it once the sheet is designed and tested.
- [x] **Your phone.** Tecno Pova Curve 5G.
- [x] **Your phone's Android version.** Android 16 with HiOS 16.3 (17 November 2026). Phase 0B tests on Android 16. The minimum stays Android 15.
- [x] **Cash and other bank debits.** Cash is a third method for recording spending (section 4). ATM withdrawals come to the Review Inbox and are not spending; debit-card, net-banking and auto-debit messages appear in the Review Inbox under their bank account.
- [x] **On-device language features.** Not built.
- [x] **Reminder times.** Travel stages are counted from departure, with no clock times. Only task reminders use times you choose: the lead, the snooze, the daily summary and quiet hours. Payment cards, travel stages and other alerts follow their own rules.
- [x] **Your time.** No limit. The effort table sizes the work and is not a schedule.
- [x] **Architecture.** Approved on 16 November 2026 as described in section 13, with Kotlin and Tink for encryption. Phase 0A was finished on 17 November 2026.
- [x] **The capture button.** Stays on every tab, confirmed after trying the sheet in Phase 1 (17 November 2026).
- [x] **Other bank methods in the split.** Debit-card, net-banking and auto-debit payments count as UPI: Loopd has only UPI, Credit Card and Cash (17 November 2026).
- [x] **Refund reporting.** Purchase month only: a refund reduces the month the purchase was made in. The cash-flow switch chosen on 17 November was dropped after the Money tab design (18 November 2026).
- [x] **Backup retention.** The last three successful backups are kept; no older fourth one (17 November 2026).
- [x] **Restore without the passphrase.** No: every restore asks for the backup passphrase, on this phone too (17 November 2026).
- [x] **Resetting a forgotten passphrase.** Yes, on this phone after a fingerprint, face or PIN check. Older backups keep the old passphrase; new backups use the new one (17 November 2026).
- [x] **Minimum passphrase length.** 12 characters (17 November 2026).
- [x] **Weekly backup conditions.** Only while the phone is charging (11 December 2026).
- [x] **An in-app "Test restore".** Not built: it would be new scope (11 December 2026).
- [x] **Pairing window.** ±3 days between the two SMS of a card bill or own transfer, which show as one Review Inbox card (21 November 2026).
- [x] **The original SMS text.** Deleted once you confirm the transaction; only the details read from it are kept (21 November 2026).
- [x] **The missing Phase 2 screens.** Today's Spending and Backup cards, the Accounts and cards wallet, bill due dates and refunds by hand are built as part 8 of Phase 2, before Phase 3 starts (21 and 23 November 2026).
- [x] **Spend only.** Loopd records spending only. No bank balances, no Cash in hand, and no income, transfer or card bill entries. Other bank SMS come to the Review Inbox to dismiss or correct (23 November 2026).
- [x] **Card bill due dates.** A due day on each card, saved in Phase 2, with one reminder at 9:00 am (11:30 am since 2 January 2027) on the due date every month, planned for Phase 5 (23 November 2026). Phase 5 closed with this reminder on hold until the owner says (8 December 2026).
- [x] **Card payments from email.** Not used: it needs the internet, and Loopd has no internet permission. Card payment SMS are handled in Phase 3 (23 November 2026). **Changed on 8 December 2026:** banks are stopping SMS for small payments, so bank alert emails are read from the mail app's notification on the phone, with no internet (Phase 6). **Changed again the same day (revision 3.5):** the notifications were not reliable, so the personal build fetches the emails from Gmail, read-only (ADR 0019).
- [x] **Text tools.** Commands typed in the capture line, working on the text you copied, in the sand colour. A repayment typed there ("Arun paid 2000") goes into your default account, which the form lets you change (18 December 2026; drawing round 43, screens 12b to 12e).
- [x] **Lending without balances.** A loan and a repayment show the bank account or Cash, only as a label. Loopd never tracks or works out a bank balance (1 December 2026).
- [x] **Your fixes before Phase 10.** Two rounds of fixes after Phase 9 and drawing rounds 37 to 42 (your picture on Today, pulling Today down to check bank emails, a card's optional due date, the new card face, the bill's buttons, the toast and the ocean spending card) were merged as #124 on 13 December 2026, before Phase 10. Details are in `proposal-status.md`, "Fixes before Phase 10".
- [x] **Phase 11 and the order after it.** Phase 11 is a ticket from its PDF or a photo, spending trends (month by month, categories this month against last, by weekday), recurring items you add and confirm with upcoming debits, money you owe, split a bill and shop history, the ticket first. Budgets are removed. Investments move up to Phase 12, with more ideas chosen there; hardening becomes Phase 13 and widgets Phase 14 (19 December 2026).
- [x] **Recurring payments.** Moved from Phase 11 to Phase 12, in the section under More with Investments, not on the Money tab; repeats include every N days for a prepaid SIM recharge. Phase 11 keeps five parts: money you owe, split a bill and shop history are left (revision 3.7, 19 December 2026). **Changed on 26 December 2026 (revision 3.8):** they live in the Planner's Agenda, and there is no Investments section.
- [x] **Phase 15.** Dropped: widgets are postponed and the floating bubble is removed. Add expense goes in the menu on Loopd's icon instead (30 December 2026).
- [x] **Phase 12.** Repeating payments, a profile sheet, show tickets, a background test, and job mail alerts only if the test passes. It failed, so job mail alerts were dropped (29 December 2026). Investments are removed. Hardening becomes Phase 14 and widgets Phase 15 (26 December 2026).

### Still open

- [x] **Phase 13's later ideas.** Where did I park and Decide for me are built; the hotspot card (30 December 2026) and One photo a day (31 December 2026) are dropped.

The last architecture choices were answered on 29 December 2026:

- [x] **Exact alarms in the personal build:** keep the permission prompt.
- [x] **The iOS compile check:** by hand, once before each release.
- [x] **Application ids.** The store build gets its own id, so both can be installed side by side (built in Phase 14, part 1).
- [x] **If the Keystore proves unreliable:** Loopd does not open, and a backup is restored.

Defaults taken because nothing was said: Riverpod for state management and no text filter in Notes. The app is named Loopd (16 November 2026).

## Sources

Checked on 16 Nov 2026 for the architecture in section 13:

- [Maven Central: tink-android versions](https://repo1.maven.org/maven2/com/google/crypto/tink/tink-android/maven-metadata.xml) and [bcprov-jdk18on versions](https://repo1.maven.org/maven2/org/bouncycastle/bcprov-jdk18on/maven-metadata.xml)
- [Tink 1.24.0 AndroidKeysetManager source](https://github.com/tink-crypto/tink-java/blob/v1.24.0/src/main/java/com/google/crypto/tink/integration/android/AndroidKeysetManager.java) and [AndroidKeystore source](https://github.com/tink-crypto/tink-java/blob/v1.24.0/src/main/java/com/google/crypto/tink/integration/android/AndroidKeystore.java)
- [Tink primitives by language](https://developers.google.com/tink/primitives-by-language), [Tink C++](https://github.com/tink-crypto/tink-cc), [Tink Objective-C](https://github.com/tink-crypto/tink-objc)
- [Drift: encryption](https://drift.simonbinder.eu/platforms/encryption/) and [sqlite3 package build hook options](https://github.com/simolus3/sqlite3.dart/blob/main/sqlite3/doc/hook.md)
- [SQLCipher API, sqlcipher_export](https://www.zetetic.net/sqlcipher/sqlcipher-api)
- [Android: foreground service timeouts](https://developer.android.com/develop/background-work/services/fgs/timeout)

Earlier sources:

Pages opened on 13 and 14 Nov 2026. Platform policies change, so re-check before acting on them.

- [Google Play: use of SMS or Call Log permission groups](https://support.google.com/googleplay/android-developer/answer/10208820?hl=en)
- [Google Play: permissions and APIs that access sensitive information](https://support.google.com/googleplay/android-developer/answer/16558241?hl=en)
- [Android Authority: restricted settings for sideloaded apps in Android 15](https://androidauthority.com/android-15-restricted-settings-sideloading-3481098)
- [Android Developers: Android 14 behaviour changes, non-dismissible notifications](https://developer.android.com/about/versions/14/behavior-changes-all?hl=en)
- [Android Developers: exact alarms denied by default](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms)
- [Android Developers: UsageStatsManager reference](https://developer.android.com/reference/android/app/usage/UsageStatsManager)
- [Android Developers: developer verification](https://developer.android.com/developer-verification/guides)
- [Google: ML Kit GenAI APIs overview and device list](https://developers.google.com/ml-kit/genai)
- [Apple Developer Forums: Device Activity data cannot leave the extension sandbox](https://developer.apple.com/forums/thread/727958)
- [Apple Developer Forums: 64 pending notification limit](https://developer.apple.com/forums/thread/811171)
- [SMS Alert knowledge base: TRAI header suffixes](https://kb.smsalert.co.in/?p=2270)

Two caveats. The UsageStatsManager page did not load in full, so how long the system keeps usage history is to be measured in the Phase 0B spike. Statements about iOS notification behaviour come from platform knowledge and are untested, which is why they are marked Not Yet Verified.
