# Mockups

Key screens of Loopd, in dark (designed first) and light themes, for approval before Phase 1.

**View them here:** https://claude.ai/artifact/LGbLMacN52Aq8mq8pi7bNa (private; share it from the page's Share menu if someone else needs to see it).

The files in this folder are the source of that canvas, kept in git so every revision is reviewable in a PR. They are design references, not app code.

## How the canvas is arranged

Arranged by feature on 30 Nov 2026, at the owner's request. Each group is one row with its own title, in the order below. Dark screens are on the left, and their light versions are on the same row on the right, in the same order. Screen numbers have not changed. A design that was not chosen comes last in its group, and its title says "not chosen".

| Group | Screens |
| --- | --- |
| 1 · Start and lock | Logo, 10o, 10m, 10n-b, 10n (not chosen) |
| 2 · Today and capture | 1, S11, 12; 12b to 12e (round 43) |
| 3 · SMS and bank email setup | S1, S2, S3, S4b, S4a (not chosen); second row E7 to E11 |
| 4 · Review Inbox | 2, 2b, S5, S6, S10, S15 to S17 |
| 5 · Self transfers, card bills and Lent | S7, S8, S9, S12, S13, S14 |
| 6 · Payment notifications | N1 to N6 |
| 7 · Money: Expenses | 5a, 5b, 5c, 10c, 10d |
| 7b · Lending | L1, 5, L2 to L7; second row L4c, L3b, L8, L8b, L2b |
| 8 · Add and edit expenses | 3, 3b, 3c, A9 to A12 |
| 9 · Accounts and cards: the wallet | A1 to A4 |
| 10 · Accounts and cards: add and edit | 4b, 4c, A5 to A8, A13, A14; second row E6, B1 to B6 |
| 11 · Travel | 6, 6b, 6c, 7, T1 to T4 |
| 11b · Travel: check, show, alarms and reminders | T5 to T9; T10 to T12, ticket PDFs (round 45) |
| 12 · Planner: Notes and Agenda | 8, 8b, 9, 9b, 9c, 10g, 8c, 8d |
| 13 · More: Vault, Screen time and logs | 10, 10b, 10e, 11, 10h, V1 to V3; second row V4 to V10 |
| 14 · Backup | 10f, 10i, 10j, 10k, 10l |
| 15 · Screen time: setup, first days and a picked day | W1 to W4 (round 34) and W5 (round 35); screen 11 stays in group 13 |
| 16 · Today: your picture in the header | P1, three options (round 37; it held round 36's three before) |
| 17 · Today: pull down to check bank emails | R1, three options; H chosen (round 38) |
| 18 · Credit card: an optional due date | D1 to D3; approved (round 39) |
| 19 · Dark card, toast and marking a bill as paid | three boards of options; P3 and T1 chosen, J, K and L turned down (round 40) |
| 20 · The spending card in colour | M, N, O and Q (round 41); M without the chip beside R, S, U and V; R chosen (round 42) |
| 21 · Money: spending trends | 5d and 5e (round 46). Group 7's row had room for one screen only, so they start a group of their own |
| 22 · Money: dues, lent and borrowed | DU1, DU1b, DU2 to DU5 (round 48), under group 21 as its tallest board leaves no room above |
| 23 · Money: split a bill | SP1 to SP6 (round 49), under group 22 |
| 24 · Money: shop history | SH1 (three podium styles, C chosen) and SH2 (rounds 50 and 51) |
| 25 · Planner: Agenda and repeating payments | 25 to 25i (rounds 52 to 54) |
| 26 · Planner: matching a payment | 26 to 26e (round 55) |
| 27 · Planner: "Repeat?" and debits from the bank | 27 to 27d (round 56) |
| 28 · Today: Profile, links, job answers and resume | 28 to 28f (round 57) |
| 29 · Show tickets from BookMyShow | 29 to 29d (round 58), 29e (round 59) |

Put a new screen at the end of its group, in both themes, and not at the end of the canvas. Screens are 470 px apart, the light side starts at x 3760, and there is room for eight screens in a row. A full group gets a second row under its first (7b, round 22). If a new screen is taller than its row, move the rows below it down. Add it to the table above too.

## Screens

| # | Screen | Plan section | Interactive |
| --- | --- | --- | --- |
| 1 | Today | 3 | Tick tasks; the review stack opens the Review Inbox |
| 2 | Review Inbox | 5 | Opening animation, Looks Good, delete with Undo, category for a new shop; the ATM card is not spending (Dismiss or Correct) |
| 2b | Transaction details (what Review opens) | 5 | Edit name, method, account and category; Lent this to someone? (round 31) |
| 3 | Add expense, UPI | 4 | Switch method, account and category |
| 3b | Add expense, Credit Card | 4 | Same form with Credit Card chosen |
| 3c | Add expense, Cash | 4 | Same form with Cash chosen (no Cash in hand since round 10) |
| 4b | Add bank account (sheet, searching "hd") | 4 | Type to search banks, pick one, nickname, last 3 or 4 digits, default; live preview |
| 4c | Add credit card (sheet, bank chosen) | 4 | Same sheet for a card, with Bill due date and Alert email (round 28) |
| A1 | Accounts and cards (wallet) | 4 | Tap a card; back returns it to the stack |
| A2 to A4 | A credit card, bank account or Cash opened | 4 | Spending, bill due, View expenses, Details |
| A5, A6 | Account and card details | 4 | Nickname, bank, last digits (3 or 4 for an account, 4 for a card), Alert email (round 28), due date, default, Remove; type taken digits (8124 or 124 for an account, 7781 for a card) to see the error |
| A7 | Bill due date (sheet) | 4 | Pick a day from 1 to 31 |
| A8 | Card bill reminder (notification, 11:30 am on the due day since 2 Jan 2027, 9:00 am before; round 29) | 4 | Tweaks: due, or paid more (B6) |
| A9 | Edit expense | 4 | Add refund and Delete expense |
| A10, A11 | Add and edit a refund | 4 | Warns above the amount left |
| A12 | Delete an expense with refunds | 4 | Keep or Delete all |
| A13 | Add bank account, 3 digits: example SMS found | 4, 5 | Change the digits (742 shows the error); Tweaks has all eight states |
| A14 | Add bank account, 3 digits: paste an example SMS | 4, 5 | Paste |
| 5 | Lending: person page | 6 | ⋯ shows Write off; Mark received, Lend more |
| L1 | Money tab: Lending | 6 | Lend money, Record, a person, or Mark received; Tweaks has the empty state |
| L2 | Lend money (sheet) | 6 | Person, amount, and the bank it went from or Cash |
| L3 | Mark received, from an SMS (the same sheet) | 6 | Person, amount, and the bank that got it or Cash; an amount above what they owe shows the error |
| L4 | Review Inbox: lending | 5, 6 | Record as repayment, Review, Add to Lending |
| L5 | Lent or expense? (sheet) | 5, 6 | I lent it, or It’s an expense |
| L6 | Add to Lending, from an SMS (the same sheet) | 5, 6 | Pick who it was, then Save |
| L7 | Write off what is left (sheet) | 6 | Cancel, or Write off |
| L2b | Edit loan (the same sheet) | 6 | The person stays: no Change |
| L3b | Money back, pick who paid (the same sheet) | 5, 6 | Pick who paid, then Save |
| L4c | Review Inbox: Is this lending? (money in from a person not matched) | 5, 6 | Yes, money back, Not lending, or the bin |
| L8 | Pick a person: who paid you (sheet) | 6 | Tap a name |
| L8b | Pick a person: a loan (sheet) | 6 | Tap a name, type a new one, or pick a contact |
| DU1 | Money tab: Dues, each person once (round 48) | 6, 11 | Lend money, I borrowed, Record, a person, Mark received or Pay back |
| DU1b | The same screen named Settlements (round 48, not chosen) | 6, 11 | Only the segment's name differs, to compare |
| DU2 | A person you lent to and borrowed from (round 48) | 6, 11 | Pay back, Borrow more; a tap on a loan or a borrowing opens its edit sheet |
| DU3 | I borrowed (sheet, round 48) | 6, 11 | Person, amount, the account it came into or Cash, date, what for |
| DU4 | Pay back (the same sheet, round 48) | 6, 11 | Person, amount, the account it went from or Cash |
| DU5 | Review Inbox: money from or to a person (round 48) | 5, 11 | I borrowed it; Paying back |
| 5a | Money tab: Expenses | 3, 4 | Day / Week / Month, filter by account or card, show all |
| 5b | Show all categories (sheet) | 4 | View and account or card set in Tweaks |
| 5c | Show all expenses (sheet) | 4 | The same sheet in its expenses view |
| 5d | Money with a Spending trends row (round 46) | 11 | The Ocean card unchanged; the row opens 5e |
| 5e | Spending trends, story cards (round 46, option A chosen) | 11 | Opened from the row on 5d |
| 6 | Travel list | 7 | All / Train / Bus filter |
| 6b | Ticket details, train | 7 | |
| 6c | Ticket details, bus | 7 | |
| 7 | Lock screen, 15 minutes before departure | 7 | |
| T1 | Add trip (sheet) | 7 | Train or Bus; only from, to, date and time are needed; attach the ticket PDF or photo |
| T2 | Plan a trip, no ticket yet (the same sheet) | 7 | Travel date, Book by date and a reminder time; a train adds General or Tatkal, then AC or Non-AC (shown: Tatkal Non-AC) |
| T3 | Planned trip details | 7 | I booked it · add the ticket; Delete |
| T4 | Review Inbox: tickets from SMS | 5, 7 | Replaced by 29j; orange when something is missing |
| T5 | Check a ticket from an SMS (the same sheet) | 7 | What the SMS doesn’t say is orange; Save ticket once it is filled in |
| T6 | Show ticket, full brightness | 7 | The ticket PDF or photo; Big pass dropped 7 Dec 2026 |
| T7 | Allow alarms, asked once | 7 | Open Android settings, or Not now |
| T8 | Journey notifications: 2 hours and 15 minutes | 7 | A countdown that ticks; the reminder for a train and a bus (Call conductor), then the ticket that replaces it. Redrawn 7 Dec 2026 (round 23) |
| T9 | The Book by reminder | 5 | A planned trip's one notification when booking opens |
| T10 | A ticket PDF read, train (round 45) | 11 | Add trip filled in from the PDF, with the arrival time; nothing is saved until Save. Tweaks: train or bus |
| T11 | A ticket PDF already saved, bus (round 45) | 11 | The same PNR came by SMS: Save adds the PDF to that ticket and fills in what it was missing |
| T12 | A ticket PDF it couldn’t read (round 45) | 11 | A scan: the details are typed in, the PDF stays attached |
| 8 | Planner: Notes | 8 | Tap a note to press it in and show pin, edit and delete |
| 8b | Add note sheet | 8 | Title, text, checklist, pin and note colour |
| 8c | Save to Loopd: shared or selected text | 8 | Note, Task or Bank message; Tweaks show a found payment, and text selected in another app |
| 8d | A note line to a task | 8 | Long-press a line: Make a task in the text menu; Tweaks show a text note |
| 9 | Planner: Agenda, Today, before payments (now group 25) | 8 | Today, Later and Completed; tick tasks off |
| 9b | Agenda, Later, before payments (now group 25) | 8 | Same screen on Later |
| 25, 25b, 25c | Agenda: Today, Later, and payments not seen yet (rounds 52 to 54) | 8, 12 | The filters; tick tasks off; Paid |
| 25d, 25e | New payment and Edit payment, the task sheet with an amount | 8, 12 | Repeat and Custom, Remind me, Stop repeating |
| 25f, 25g | Agenda on Today, and with payments not seen yet | 3, 12 | Paid, See all |
| 25h | A payment row, tapped | 8, 12 | Paid, Skip this time, Edit |
| 25i | The Paid moment | 8, 12 | Play shows it at its real speed |
| 26 | After Looks Good: the toast says what closed | 5, 12 | Undo |
| 26b, 26c | Was this it? on Today, and Which one was it? in the Agenda | 8, 12 | Yes, No, or which payment |
| 26d | Paid, when the payment is in Money already | 8, 12 | Yes, this one; No, add an expense |
| 26e | Review Inbox: same payment? | 5, 12 | Yes, the same; No, another one |
| 27, 27b | Repeat? the same amount, and one that changes | 8, 12 | Yes, No |
| 27c, 27d | From your bank, in Later and on Today | 8, 12 | Tap: New payment, filled in |
| 28, 28b | Profile, and with its resume deleted | 12 | Copy, Share, Edit, Choose resume |
| 28c | Edit profile | 12 | Save; the picture; the resume |
| 28d | Ask once for the links | 12 | Save, Skip |
| 28e | Choose resume, from the Vault | 12 | A document, or none |
| 28f | Profile: picture and name, three options (round 57) | 12 | |
| 29 | Today: a show on its day | 12 | Open app |
| 29b | Travel: shows in Upcoming and Earlier, with a Shows filter | 12 | Slide to delete (29k) |
| 29c | Review Inbox: a show from email | 12 | Replaced by 29j |
| 29d | The ticket: BookMyShow red and District purple (round 58) | 12 | |
| 29e | District: no movie picture, two options (round 59) | 12 | |
| 29f | Today: the fan (rounds 60 to 63) | 12 | A tap opens the Review Inbox |
| 29g | The ticket: soft box, dashes, recliner seats when there is no QR code | 12 | |
| 29j | Review Inbox: one card at a time | 12 | Slide right to save, left to delete; tap to review |
| 29k | The slide to delete, in every list | 12 | Slide left; Undo |
| 29l | While sliding: a narrow light at the side, and the handle under the card (round 64) | 12 | Drag the card or the handle; tap Delete or Save |
| 29o | The same slide on every list (round 64) | 12 | Slide left; Undo |
| 29p | Notifications: a show, and a bus with the call button (round 65) | 12 | Show ticket, Done; the white circle calls the conductor |
| 30, 30a | Expense form: Not my spending, off and on (round 66) | 12 | The switch; Lent and Split go away while it is on |
| 30b | Card details: Used for family | 12 | The switch, then Save changes |
| 30c | Review Inbox: a payment on a family card | 12 | Slide right to save as family |
| 30d | Money: a family payment in the list | 12 | Tap to open it |
| 30e | Review Inbox: a card refund | 12 | Slide right to add it; tap to choose |
| 30f | Add refund: which purchase was it? | 12 | A purchase, Show more, Not in Loopd, Save refund, Dismiss |
| 30g | Change saved payments too? | 12 | Change all, Only new payments |
| 31 | First open: your name, or restore a backup (round 67) | 14 | Continue, or Restore a backup (opens 10j) |
| 31b | Set up Loopd: the first time | 14 | A switch chooses; Turn on asks for each one in order |
| 31c | Set up Loopd: after a restore | 14 | The same |
| 31d | Set up Loopd: all ready | 14 | Done |
| 31e | More: the Set up Loopd row | 14 | Opens 31b |
| 32 | More: the Share Loopd Tester row, personal build only (round 69) | 14 | Android's share sheet |
| 33 | The + sheet with Parked here (round 70) | 13 | Opens 33b |
| 33b | Parked here: place saved | 13 | Add a photo, Done |
| 33c | Parked here: no place, as in a basement | 13 | Take a photo, Try again |
| 33d | Today: the parked card, with the car's trail of light (round 77) | 13 | Open in Maps; slide the car for Found it; the photo opens large |
| 34 | The + sheet: Decide for me, the deck (round 79, approved) | 13 | Pick one, then Again |
| 35 | Where the bill is heading, under an opened credit card (approved, round 85) | | |
| 36a to 36e | Get paid: UPI IDs and QRs for a bank account (approved; round 87 adds a sheet of the bank's IDs) | | My QR, Copy ID, Share, Edit |
| 37 | Loopd's icon on festivals (approved; approved, round 92) | | |
| 38g to 38i | One person's loans, one short line for each reason (38g and 38h, built), or tiles (38i, not picked) | 4 | Tap a reason to open its times, then one to edit |
| 39a to 39f | Train and bus tickets: the list, a sleeper and a seater train, a bus with its seat map, three skies, the bus types (built) | 5 | Opens the ticket; Show ticket; Call conductor |
| 9c | Add task sheet | 8 | Due, reminder, repeat and time |
| 10 | More (last tab) | 3 | Opens the Vault, Screen time and Accounts and cards |
| 10b | Document Vault (inside More) | 8 | A category opens V3; no Add button in the header (round 33); Tweaks: full, empty (V2) or locked (V1) |
| V1 | Vault locked (round 33) | 8 | Unlock |
| V2 | Vault, no documents yet (round 33) | 8 | Choose a file, or Take a photo |
| V3 | A Vault category's documents (round 33) | 8 | A document opens V7; Edit opens the category sheet (10e); Add to Identity |
| V4 | Add a document: file or camera (sheet, round 33) | 8 | Choose a file, or Take a photo |
| V5 | Add a document: name, category, expiry (the same sheet) | 8 | Change the file, pick a category, set or clear the expiry date |
| V6 | Document details, with Delete (the same sheet) | 8 | Save changes, or Delete document |
| V7 | A document open (round 33) | 8 | Details opens V6; Export a copy opens V8 (built as Share: owner, 11 Dec 2026) |
| V8 | Export a readable copy, asked once (sheet) | 8 | Choose where to save, or Cancel (built as "Share a readable copy?": owner, 11 Dec 2026) |
| V9 | A shared PDF or photo: Ticket or Document (sheet, round 33) | 7, 8 | Ticket opens Add trip (T1), Document opens V5; Tweaks: PDF or photo |
| V10 | Document expiry reminder (notification, round 33) | 8 | In the shade and on the lock screen |
| 10i | Set up backup (sheet) | 11 | Passphrase checks, folder picker, Turn on and back up now |
| 10j | Restore from a backup (sheet) | 11 | Passphrase, the replace warning, five steps, Restart Loopd; a passphrase starting "wrong" shows the error |
| 10k | Change passphrase (sheet) | 11 | Current, new and again; Forgot it? |
| 10l | Forgot passphrase (sheet) | 11 | Fingerprint, face or PIN check, then a new passphrase |
| 10m | App lock (sheet) | 11 | Lock Loopd switch; Lock after Now, 1, 5 or 15 min |
| 10n-b | Loopd is locked, floating icons (chosen) | 11 | Unlock; the icons rise |
| 10n | Loopd is locked, glow (the option not chosen) | 11 | Unlock |
| 11 | Digital Wellbeing | 9 | Tap a day's bar (W5, round 35); Most used: Today or This week (W4, round 34); Tweaks: full history or the first days (W3) |
| W1 | Screen time: allow usage access (sheet, round 34) | 9 | Open Usage access (Android's list) |
| W2 | Screen time: usage access is still off (sheet, round 34) | 9 | Open app info, or Open Usage access |
| W3 | Screen time, the first days (round 34) | 9 | Screen 11 with three days of figures |
| W4 | Screen time: most used this week (round 34) | 9 | Screen 11 with This week picked |
| W5 | Screen time: a day picked (round 35) | 9 | Screen 11 with Wednesday picked; tap Today's bar to go back |
| 12 | Capture sheet with the command line | 10 | Type a line; tap a question under Ask. Tweaks: the state (typing, a line it doesn't understand, a summary, a text tool, a friend pays back) and whether text is copied |
| 12b | Capture: a line it doesn't understand (round 43) | 10 | Examples to tap, which fill the line |
| 12c | Capture: a summary, the week ahead (round 43) | 10 | Also type "month so far" or "lending by person" |
| 12d | Capture: a text tool, Sort lines (round 43) | 10 | Type another tool, such as "count words" or "pull amounts"; Tweaks: nothing copied |
| 12e | Capture: a friend pays back (round 43) | 10 | Try "Arun paid 9000" or "Ravi paid 450" |
| S1 | SMS setup: allow (sheet from More › SMS detection) | 5 | Allow SMS access |
| S2 | SMS setup: restricted settings | 5 | Try again or Open app info |
| S3 | SMS setup: bring in recent payments | 5 | Pick a range; Bring them in reads with a progress bar |
| S4a | SMS setup: payments found, tiles (not chosen) | 5 | Open (the Review Inbox) |
| S4b | SMS setup: payments found, by bank (chosen) | 5 | Tap a bank, or Open |
| E7 | Bank emails: connect Gmail (sheet from More › Bank emails; round 30) | 5, Phase 6 | Connect on each alert email; the last row opens Accounts and cards |
| E8 | Connect a mailbox with an app password (round 30) | 5, Phase 6 | Show or hide the code; Open Google Account, or Connect |
| E9 | Connect: password not accepted (round 30) | 5, Phase 6 | Tweak: wrong password, app passwords not allowed, no internet |
| E10 | Bank emails are on (round 30) | 5, Phase 6 | Check now, Reconnect, or Done; a connected mailbox opens E11 |
| E11 | One mailbox (round 30) | 5, Phase 6 | New app password, or Disconnect |
| E6 | Alert email (sheet from an account or card) | 4, Phase 6 | Pick a saved address or None, or type another; a wrong address is refused; Tweaks has bank or card |
| B1 | Card bill due tomorrow, on Today | 4, Phase 6 | View expenses |
| B2 | Card bill due today | 4, Phase 6 | View expenses |
| B3 | Card bill overdue | 4, Phase 6 | View expenses |
| B4 | Card bill part paid | 4, Phase 6 | View expenses |
| B5 | Paid more: card bill adjustment to confirm, on Today | 4, Phase 6 | Review or Looks Good |
| B6 | Notification: bill paid, more than your expenses | 4, Phase 6 | Review or Dismiss |
| S6 | Review Inbox, by shop | 5 | Pick category for all, then one category saves them all, with Undo |
| S5 | Review Inbox after an import, by bank | 5 | Replaced by 29j; the bank chips and Looks Good all stay under the card |
| S7 | Review Inbox, Self transfer above the banks | 5 | Replaced by 29j |
| S8 | Self transfer with the same reference | 5 | Yes, a self transfer, or No, it’s a payment |
| S9 | Self transfer? Only the amount matches | 5 | Yes, a self transfer, or No, it’s a payment |
| S10 | ~~Not a payment: ignore messages like this~~ (removed, round 31) | 5 | Cancel, or Ignore these |
| S11 | Today: Self transfer? and the greeting | 3, 5 | Review opens S12 |
| S12 | Self transfer? The SMS has your name | 5 | Yes, a self transfer; or No, a payment; or No, I lent it. The bank pick was removed on 3 Dec 2026 (round 20) |
| S13 | Card bill? The SMS does not say which card | 5 | Pick the card, then Yes, a card bill; or No, it’s a payment |
| S15 | Paste a bank message (sheet) | 5 | Paste, edit or Clear; Tweaks has all six modes, with a ticket found (9 Dec 2026) |
| S16 | Paste a bank message: payment found | 5 | Add to Review Inbox; editing the text reads it again |
| S17 | Paste a bank message: no payment found | 5 | Clear, or Add expense myself |
| S14 | Review Inbox, Lent | 5 | Delete, or Not lent (asks again); Undo |
| N1 | Notification: a shop is remembered | 5 | |
| N2 | Notification: something to answer | 5 | |
| N3 | Notification: not spending | 5 | |
| N4 | Notification: more than one waits | 5 | |
| N5 | Notification: lock screen | 5 | |
| N6 | Show on the lock screen? (sheet, shown once) | 5 | |
| 10o | Your name, first open | 3, 11 | Type a name; the icons rise |

Each `*Light.dc.html` file shows the same screen with the light palette.

## Design decisions

- **Colour per module** (plan section 18): Money green, Lending amber, Travel indigo, Notes and Tasks warm sand, Vault blue (proposal section 18; an earlier slate is no longer used), Wellbeing teal. Credit Card has its own violet so UPI and CC are told apart at a glance. Cash is sky blue (dark `#38BDF8`, light `#0369A1`).
- **Reserved colours:** red only for overdue; orange only for "needs review".
- **Type:** Plus Jakarta Sans for everything, tabular figures for amounts; JetBrains Mono for PNRs and the command line.
- **Shape:** rounded cards, tonal layers instead of shadows, 44 px minimum touch targets.
- **Reference:** the owner's two earlier mockups (transaction card, Add transaction) set the layout of screens 2 and 3. The colours are new.

All names, amounts and numbers in the mockups are made up.

## Phase 14, part 5: colours that read better (30 Dec 2026)

Text under 4.5:1 against its background was made easier to read. The drawings keep the old colours; the app has these:

- **Badges on cards** ("Due tomorrow", "UPI", "Credit card", "Used for UPI", "Off"): white on a dark wash instead of a light one.
- **Spending trends:** the quiet words are 90% white (72% before), the red card is a little deeper (`#B93A0B`, `#D11A42`, `#BE185D`), its rows are darker than the card instead of lighter, and the months with nothing recorded are as readable as the others.
- **The spending card:** "12 expenses" is 90% white.
- **BookMyShow's red** starts a little deeper (`#BF3238`).
- **The capture line's chips:** AMOUNT, FROM and the others in the full colour. **The Vault's PDF and JPG** are darker in the light theme. **The steps in Usage access** have dark numbers in the dark theme.
- **More's tiles:** the large faint picture is 8% white (14% before), because it sits behind the words.

## Review round 1: Today (15 Nov 2026)

The owner reviewed Today and shared real bank, railway and bus SMS as reference. No real message text, account digits or third-party names are copied into this repo.

| # | Feedback | Change |
| --- | --- | --- |
| 1 | Real accounts and how each is used | Mockup data now follows the owner's setup: a primary credit card paid by UPI QR, a bank account for small UPI spends, separate salary and savings accounts |
| 2 | Header elements unclear and misaligned | Date sits above the title; the Wellbeing (hourglass) and Settings (gear) buttons are centred on the title line |
| 3 | Count badge and stacked cards | Badge reads "N New", or "New" for one. Today shows the top card with the others stacked behind it; tapping the stack opens the Review Inbox, where the cards slide down one after another |
| 4 | Merchant names are often unclear | The name is shown as the SMS writes it. A new shop asks for a category once and is remembered with any rename |
| 5 | Unknown category; wrong account; a catchier section | Unknown category shows one-tap category chips. A payment-source strip shows a mini card in the bank's colour, the account name and how it was paid |
| 6 | Remove "Open Review Inbox · 2 more" | Removed from the closed stack; the link appears only once the stack is open |
| 7 | Train and bus icons; real IRCTC and TNSTC formats | "Trips this week" shows a train and a bus with different icons. Train shows what the railway SMS carries (codes, train, class, coach and berth, chart status). Bus shows route, vehicle, platform and a call-conductor button |
| 8 | Checkbox too big | 20 px circle; ticking fills it green with an animated tick |
| 9 | No due dates for friends | "Lent to friends" shows what is still out and how much came back, with no due or overdue state, plus a suggested repayment from an incoming bank credit |
| 10 | Spending and Backup | Unchanged; the split now reflects card-heavy spending |
| 11 | App icons in screen time | Top three apps with an icon on the left (the app shows the real icon from the phone; the mockup uses letter tiles) |

### Follow-up on the same round

| Feedback | Change |
| --- | --- |
| Don't open the stack on Today | Tapping the stack goes to the Review Inbox. The opening animation lives only there |
| Review Inbox should use the new card | Same card as Today: avatar, payment-source strip, category, Review and Looks Good |
| "Needs a choice" looked ugly | Badge removed. A missing method shows a plain "How did you pay?" UPI / Credit Card switch, and Looks Good reads "Pick UPI or Card" until then |
| What does Review do? | Opens Transaction details (2b): edit amount, name, date, note, method, account and category; see the original SMS; mark "Not a payment" |
| Need a delete icon | Every card has a delete icon. It removes the item from the inbox with Undo. Transaction details has one too |
| RBL card is shared with family | Its spending counts as the owner's spending. No separate "shared card" state |

### Second follow-up, and Accounts and cards

| Feedback | Change |
| --- | --- |
| Delete icon hard to see | Red icon on a soft red circle on every review card and on Transaction details |
| Remove "guessed" | Removed from Today and the Review Inbox |
| Unclear cards (UPI or card unknown; money sent to a person) | No inline pickers or disabled buttons. The card gets an orange border and a single orange Review button. The unknown part shows as a dashed "?" strip or a short note |
| Account nicknames | "Primary" for the everyday UPI account and "Investments" for the auto-pay account |
| Save button | One green "Save ₹amount" button, with no summary text above it, on Add expense and Transaction details |
| Add expense with Credit Card | Screen 3b shows the card list with Kiwi as the default |
| Archived accounts | Removed from the screen and from the plan (section 4). Removing an account keeps its past transactions |
| Adding an account or card | Screens 4b and 4c: type switch, live card preview, bank grid, the SMS sender code it will match, nickname, last four digits and a default switch |

**Implementation note:** Add expense (3, 3b) and Transaction details (2b) are one component, `AddExpense.dc.html`, with a `mode` of `add` or `review`. Review mode adds the delete icon, the "SMS said" line, the remember-this-shop option and the original message. The Flutter screen should follow the same pattern.

## Review round 2: Accounts sheet, Lending, Travel, Lock screen (15 Nov 2026)

| Feedback | Change |
| --- | --- |
| Bottom bar missing on Lending and Travel | The tab bar is on the Lending person page (Money active) and on the Travel list and both ticket pages (Travel active) |
| Add bank account / card should be a sheet | It is a bottom sheet over Accounts and cards |
| Bank should be a searchable dropdown, not chips | A search field with a dropdown. Typing filters the list and highlights the match; an unknown name can be added as a new bank. Screen 4b shows "hd" typed |
| Travel needs a list page | New Travel list (6) with All / Train / Bus tabs, upcoming trips (including a planned trip with a book-by date) and earlier trips |
| Ticket page should match Today | Ticket details now show what the SMS carries. Train (6b): station codes, train number, class, coach, berth, chart status and the boarding note. Bus (6c): route, seat, platform, bus number on the day and a call-conductor button. Arrival time is not in the SMS, so it is an "+ Arrival time" button |
| Lock screen button colours | Tried a green "Done"; the owner preferred the original, so "Show ticket" is indigo and "Done" is outlined |
| Lending wording | The person page no longer shows a due date; it shows the last repayment |

The SMS sender codes shown in the bank dropdown are examples. The real list is built in Phase 3.

## Review round 3: Notes, Tasks and navigation (15 Nov 2026)

| Feedback | Change |
| --- | --- |
| Tasks: "Today" showed tomorrow's task | The Today tab shows only Overdue and Today. Everything later is under Upcoming (9b). The three tabs work |
| Sheets for adding a task and a note | Add note (8b) and Add task (9c) are bottom sheets, opened from "+ Note" and "+ Task" |
| Notes cards too plain | Two columns of colour-tinted cards with checklist previews. Each note has one of six colours |
| Tapping a note | The card presses in slightly, gets a ring in its colour, and shows Pin, Edit and Delete. Delete has Undo |
| Remove the folder tabs | Removed. Notes have no folders; pinned notes come first |
| Settings icon on Today | Replaced by a light or dark theme switch |
| Settings in the bottom bar; Vault moves inside | The last tab is **More**: Vault and Screen time as tiles, then settings grouped as Money, Reminders, Privacy and backup, and App. The name leaves room for later additions |

Plan changes made in the proposal: the tabs are Today, Money, Travel, Planner and More (section 3), and Notes have colours and no folders (section 8).

## Review round 4: Add note, tab name, More and Vault (16 Nov 2026)

| Feedback | Change |
| --- | --- |
| "Title" and "Note" labels in Add note look poor | Labels removed. The note card has a coloured edge, a large title, a status line ("Checklist · 3 of 4 left") and tickable checklist rows with "Add item". A text / checklist switch, pin and colour dots sit below the card |
| The "Notes" tab also holds Tasks | The tab and the page title are now **Planner**, with Notes and Tasks inside |
| Vault tile in More looks plain | Vault and Screen time are solid colour tiles with a large faint icon |
| Switches | Task reminders, SMS detection and Dark theme use animated on and off switches. Dark theme switches the screen live |
| About Loopd | Removed for now |
| Vault header misaligned; unclear "Unlocked" label | The label is gone. Title and Add button are aligned on one line, with "27 documents, encrypted on this phone" below |
| Category icons | Identity card, rupee, shield, plane, car, heart with a cross, graduation cap |
| New category tile | A dashed tile with a + icon and "New category" on one line |

"Categories" in More are the **expense categories** used in Money (Food, Travel, Shopping and so on). The row is renamed "Expense categories" so it is not confused with Vault categories.

## Phase 7, part 1: Notes (10 Dec 2026)

Built from screens 8 and 8b (`Notes.dc.html`, `AddNote.dc.html`, rounds 3 and 4), which the owner checked again and kept as they are on 10 Dec 2026. Built differently from the mockups, or not drawn there:

- **Saved as you type** (proposal section 8) and **Save note**: the sheet saves a moment after typing stops, and when Loopd leaves the screen. Save note only closes it, and so do Close, swiping down and Back. Save note is faded on a new note with nothing in it.
- **Empty notes:** a new note closed with nothing in it is not kept. A saved note emptied and closed is deleted, with "Note deleted · Undo".
- **Checklist rows:** Enter on a row adds the next one. The row being typed in has a small × to remove it. "Add item" adds a row at the end. Switching to the checklist turns each line into a row, and back again turns each row into a line (ticks are dropped). Rows left empty are not kept.
- **The status line:** "Checklist · 1 of 2 left", "Note · just now" once changed, or "Note · today" or "Note · 2 Nov" for a note not changed yet.
- **The cards:** a checklist shows its first five rows and then "+ 2 more"; a text note its first six lines. A note with no title shows only its lines. Each card says when it was last edited: Today, Yesterday, 2 Nov, or 2 Nov 2025 in another year.
- **Pinning** from a card or the sheet keeps the note's place among the pinned or the others; only an edit moves a note to the top.
- **No notes yet:** a soft sand card, "No notes yet" and "Tap + Note to keep a thought or a checklist." (not drawn).
- **Tasks:** until part 2, the Tasks segment says "Tasks are built next, in Phase 7, part 2." and + Note is hidden there.
- The capture button on Planner still opens the capture sheet; its Note shortcut comes in part 4.

## Phase 7, part 2: Tasks (10 Dec 2026)

Built from screens 1 (Today's Tasks card), 9, 9b and 9c (`Main.dc.html`, `Tasks.dc.html`, `TasksUpcoming.dc.html`, `AddTask.dc.html`), which the owner kept as they are on 10 Dec 2026. Built differently from the mockups, or not drawn there:

- **Repeats** (owner, 10 Dec 2026): ticking a repeating task moves it to its next date, counted from its due date and always after today, so missed days do not pile up. A monthly task on the 31st falls on the last day of a shorter month and goes back to the 31st after. That time stays in Today, ticked, until the day ends, then sits in Completed. The toast says "Done · next on Wed 16 Dec" with Undo. Unticking it makes the task due on that date again.
- **Ticking a one-off task** says "Done · <task>" with Undo; it stays in Today, ticked, until the day ends. Unticking needs no toast.
- **Book by days from Travel** (owner, 10 Dec 2026): a planned trip shows as "Book CBE ticket · Book-by date from Travel" on its Book by day, under Today or Upcoming, from today until it is booked. It has a ticket icon instead of the tick circle, because it is done by booking, and tapping it opens the planned trip. Past Book by days stay in Travel.
- **Time:** a new task has no time ("Any time ›" in the Time row) until one is picked; a × clears it. The time picker is 24-hour, as in Travel.
- **Remind me** starts at No reminder. Picking a time turns on At the time, unless a reminder was already chosen. Choosing a reminder with no time opens the time picker first; clearing the time clears the reminder. Reminders are saved now and ring from part 3; until then a task's line says "reminder set".
- **Pick a date** shows the chosen day on the chip, such as "Fri 20 Nov".
- **Edit task:** tapping a task's words opens the same sheet as Edit task, with Save task and a red Delete task, which closes it and says "Task deleted" with Undo.
- **The line under a task:** the parts that apply, joined by " · ": the day if overdue ("Yesterday", "12 Nov"), the time, "reminder set", the repeat. With none of them it says "Any time today". A ticked time of a repeating task still says how it repeats. Completed says "Done yesterday" or "Done 12 Nov" for days before today.
- **Empty views** use the dashed box: "Nothing due today. Tap + Task to add one.", "Nothing coming up." and Completed's own line.
- **Today's card** shows only while a task overdue or due today is still open, with the ones ticked today crossed out in place. Once all are ticked it goes, like any card with nothing to say (owner, 10 Dec 2026; the mockup's "Tasks · all done" is not used). All tasks opens the Planner on Tasks. It sits after Spending and before Lent to friends (owner, 11 Dec 2026; the mockup draws it before Spending).
- **The Notes and Tasks switch** remembers the last one chosen while Loopd is open.

## Phase 7, part 3: Task reminders (11 Dec 2026)

Built from screen 10g (`SettingsPage.dc.html`, `page` `tasks`), which the owner kept as it is on 11 Dec 2026. Built differently from the mockup, or not drawn there:

- **No 30 min lead** (owner, 11 Dec 2026): Remind me by default offers At the time, 10 min before and 1 hour before, the same as the task sheet (9c). At the time is chosen until you change it, and picking a time in the task sheet starts from it.
- **Quiet hours** (owner, 11 Dec 2026): a task reminder or snooze that would come between 22:00 and 07:00 comes at 07:00 instead, with its sound. Travel and payment alerts are never held.
- **Off:** turning Task reminders off fades the rest of the page, which can't be changed until it is on again, and takes away every task notification. More's line under Task reminders says "On · At the time" or "Off · tasks won’t notify you".
- **The daily summary question** (not drawn): the first time a task is saved with a reminder, a sheet asks "A daily summary too?" with the same Daily summary at choices, Turn on and Not now. It asks once; either answer can be changed on 10g.
- **The notification:** the task's name, then "Due today at 18:00" (or tomorrow, yesterday, or the date) and its details on the next line, with Done and Snooze 30 min (the snooze chosen on 10g). Done needs the phone unlocked, because it ticks the task. A tap opens the Planner on Tasks.
- **The summary:** "3 tasks today · 1 overdue", then the tasks, overdue first ("Pay electricity bill (overdue)", "Call electrician · 18:00"), in at most six lines; with more, the last says "+ 2 more". No summary comes on a day with nothing open. It goes at midnight.

## Phase 7, part 4: text into Notes and Tasks (11 Dec 2026)

Built from screens 8c and 8d (`SaveToLoopd.dc.html`, `NoteLineTask.dc.html`), round 32. Built differently from the mockups, or not drawn there:

- **Make a task comes first in the text menu,** before Cut, Copy and Paste, not last as drawn: a full menu puts its last items behind ⋮, where it would be missed. It shows once the line has words, in a checklist item or a text note.
- **Save to Loopd in Loopd's own text fields:** Android lists every app's text-selection actions, Loopd's too, so Loopd's own fields offer "Save to Loopd" as well. It opens the same sheet (8c). The note sheet leaves it out, because Make a task is there.
- **A note from Save to Loopd** opens New note with the text in it. Closed as it is, it is not kept; once it is changed, or Save note is tapped, it is saved as you type, like any note.
- **A task from Save to Loopd** opens New task with the first line as the task and the rest as its details, due today. A one-line text says "“…” as the task". A first line longer than 40 characters is cut short on 8c with "…", never in the task.
- **Bank message** opens the paste sheet filled in, as sharing did before (round 15). Its "payment found" line comes from the same reading as the paste sheet, and other finds say what they are, such as "Found · ATM withdrawal · ₹500". A message already in Loopd is not marked as found. The paste sheet's hint now says to share a message's text to Loopd and choose Bank message.
- **The + sheet's Note and Task** open New note (with Make a task) and New task.

## The owner's fixes before Phase 10 (12 Dec 2026; merged as #124 on 13 Dec 2026)

Fifteen points the owner listed after trying Phase 9, built on one branch, `fix/owner-reported-bugs`, at their request. With the second round below and review rounds 37 to 42, they were merged as #124 on 13 Dec 2026, after the owner tried them on the phone. These change the mockups; the canvas is not redrawn for them unless the owner asks.

- **Loading:** every screen and sheet that reads data shows a shimmer shaped like what is coming, per card rather than one for the page: Money, Lending, a friend's page, Travel, the Review Inbox, Planner, the Vault and its pages, Screen time, and the expense, category, spending, accounts, lend and Profile sheets. Today has no shimmers (changed in the second round below). Screen time waits for the app names before it shows, so the page no longer flashes empty.
- **Page titles** sit on the first line, centred beside the back button, on Screen time, the Review Inbox, the Vault and a Vault category; a short line under the title is centred too. The ticket and planned trip pages already had this.
- **Tabs keep their place** while you move between them: a tab you leave is put back to its start while it is hidden, so coming back never shows it jump. The Vault and its pages now cover the tab bar, like Screen time.
- **Vault lock (V1)** is a sheet over More, on Loopd's rising icons from the start screen, and asks for the fingerprint at once. Closing it without unlocking stays on More. A reminder that opens a document asks with the same sheet.
- **Adding a document** no longer uses the Add a document sheet from a category: a small sheet asks Take a photo or Choose a file, then the document's own page opens with its name editable, the expiry date in Share's place, no Details and no round button, and Save to the category. Once saved, it opens as any document does. The empty Vault and a file shared into Loopd still use the Add a document sheet.
- **Planner:** no + Note and + Task buttons; Loopd's round button adds a note on Notes and a task on Tasks. "No notes yet" and an empty Today or Upcoming are dashed boxes that open the sheet when tapped, without a + in the words. Ticking a checklist row no longer counts as an edit, so the note keeps its place in the list.
- **Notes:** a long press shows the whole note in a window as wide as the screen, and never opens it for editing; a tap closes it. The note sheet has a Share button beside Close, more room inside the card and between checklist rows, and larger text (changed in the second round below).
- **Accounts and cards:** the round Add button rises sooner and faster (280 ms, once the cards are just over half dealt).
- **More › Profile** replaces Your name. It opens a sheet with a round picture (Take a photo, Choose a photo or Remove picture), the name under it, and Save. The first run still asks only for the name. The picture is kept encrypted with the Vault's files, and is in the backup from 30 Dec 2026.
- **Portrait only**, for the whole app.

The owner tried these on the phone (12 Dec 2026) and asked for a second round, on the same branch:

- **Today's loading:** the card shimmers on Today are gone; they showed for too long each time Loopd opened. While Loopd fetches bank emails from Gmail, a thin light in the modules' colours runs round the edges of the screen, its colours flowing round, on Today only: bright along the top and bottom, lighter on the left and right (owner, 13 Dec 2026, after first choosing the bottom edge alone). Not drawn on the canvas.
- **Editing an expense:** while it loads, the shimmer has the form's shape and fills the sheet: the amount, the details card, Paid with, two accounts and the category tiles. It was a short block.
- **A new document's name:** the pencil beside the name now starts editing it, like a tap on the name; a tap anywhere else on the page closes the keyboard.
- **More:** the Profile row is just "Profile", without the name under it. Each row has its own icon where it had a dot: a person for Profile, a wallet for Accounts and cards, shapes for Expense categories, a message for SMS detection, a letter for Bank emails, a bell for Task reminders, a lock for App lock, a fingerprint for Vault lock, a restore arrow for Backup, a receipt for Export logs and a moon for Dark theme.
- **Your picture on Today:** drawn first, as round 36 above. The owner chose none of the three (13 Dec 2026), and it was redrawn as round 37. The owner chose F, without the ring (13 Dec 2026): with a picture, Today's greeting is the round picture, beside "Hi" and the hand in small type over the name in large type; a tap on the picture opens Profile. With no picture, the greeting is as before.
- **The profile picture after a start:** Loopd's start-up tidy-up of its file store no longer deletes a copy being opened at that moment, and a picture that cannot be opened is tried again, so Today never keeps showing the empty person (owner, 13 Dec 2026). The same race could have hit a ticket or Vault file opened right at the start.
- **Bank emails are fetched by themselves only when Loopd starts** (owner, 13 Dec 2026): coming back to Loopd, even from the notification panel, fetched them too often. After that, pulling Today down fetches them (round 38, option H), and so does Check now in More › Bank emails.
- **A long-pressed note:** its checklist rows can be ticked and unticked in the window. Under the note sit Pin (or Unpin), Share, Edit and Delete; Delete offers Undo. A tap on the note no longer closes the window; a tap outside it does. **Changed on 31 Dec 2026 (owner):** the note is edited right in this window, with the text or checklist switch and the colours above the row of buttons, and Copy takes Edit's place, here and under a tapped note. A tap on empty space lets a tapped note go.
- **Ticked rows go last:** ticking a checklist row moves it to the end of the list, under the rows still to do, in the note sheet, the window and the cards; unticking moves it back above the ticked ones. A reorder from ticking does not change the note's edited day.
- **Note text:** 18 in the note sheet and the window, with a 28 title in the sheet; the Planner cards have more room inside and 15 text. The edited day sits at the bottom right of each card.
- **Travel:** Loopd's round button adds a bus ticket when the Bus filter is showing, and a train ticket when Train is showing.
- **One journey notification:** the reminder two hours before is removed. Only the ticket on the lock screen remains, 15 minutes before departure, and the ticket page lists that one notification. A two-hour reminder set before the update is dropped. `Ticket.dc.html` and `TravelNotice.dc.html` still draw both.
- **APY contribution SMS** (from the pension scheme's record keeper, naming the month) is read again, reversing the earlier choice to ignore it (owner, 12 Dec 2026): it comes to the Review Inbox as an auto-debit spend, payee "APY contribution", with its amount and the Investments category, and the usual notification with Looks Good. The message names no account: the first one asks for the account on Review unless there is only one bank account, and later months use the account picked last time. A bank's own debit message for APY stays ignored, so the spend is not counted twice.
- **Duplicates:** a card spend whose email gives a time without am or pm (such as 02:19) is read as the half of the day the email came in, so its SMS and email are one card. A credit that was dismissed from its SMS no longer comes back from the bank's email.

## Review round 55: matching a payment (approved by the owner on 26 Dec 2026)

Phase 12, part 1, PR B, group 26. Its use: a payment the bank tells of closes its Agenda item, and nothing is counted twice. Made from the T1 toast, the self transfer sheet (S9) and the Dues question card (DU5).

- **26 · After Looks Good:** the same shop and the same amount close the item. The toast says so, and Undo takes back both.
- **26b · Was this it?** Asked the first time only the shop or the amount matches, such as Lakeflix at ₹249, not ₹199, one question at a time, at the top of Today's card and of the Agenda.
- **26c · Which one was it?** Asked when more than one item fits.
- **26d · Already paid?** Paid looks in Money and the Review Inbox first.
- **26e · Same payment?** A message that comes after the payment was saved, such as the bank's debit after a SIP's own confirmation.
- **No electricity example** (owner, 26 Dec 2026): groups 25 and 26 show a Health premium every 3 months instead.

### Matching a payment, as built (26 Dec 2026)

What differs from the drawings, or was settled while building:

- **The same shop** is the one learnt from a Yes, or a name whose words are all in the other: "Skytel" and "Skytel recharge". A split bill counts by its whole bill.
- **How early:** 7 days before the due date, 3 for a weekly payment, less for a shorter repeat and none for a daily one, so it never takes the time before. Late payments always count.
- **What was saved before a payment was added** never closes it or asks. Paid finds it instead.
- **"Also buys other things there"** means another purchase at that shop within 90 days, saved since the payment was added.
- **After Yes,** the toast says "Lakeflix closed · next Wed 16 Dec" with Undo, which asks again. After No or Neither it says "Kept as normal spending" with Undo.
- **Completed** shows what was paid, when that was not the expected amount.
- **26d, from the Review Inbox:** Yes is that payment's Looks Good. One that needs a look opens to review first, and closes the payment only once it is saved.
- **26e asks** only when one of the two is not the bank's own word: the SIP's, PLI's or pension's message, or a payment saved with Paid. The amounts must be the same, within 7 days. Two messages from a bank are two payments. It has no Looks Good, on Today and in the notification too, and Looks Good all leaves it to be asked.
- **Not seen yet** waits until Gmail was read that day, when it is connected. Until then the row says "Due 14 Nov", under "Due earlier" in the Agenda. Coming back to Loopd reads Gmail once that day only when a payment is late. If the check fails, it says Not seen yet.
- **Looks Good on a notification** closes the payment when Loopd next opens, with no toast.

## Review round 108: which card or account pays (2 Jan 2027)

Approved by the owner (`PaidFrom.dc.html`, group 47). A debit on a credit card said only "from your bank", with a plain ₹.

- **Its use:** know which card or account a payment leaves from, without opening anything. On Today's card and in the Agenda.
- **The bank tells of a debit (47):** its card on a line of its own, in violet with a card icon, by the owner's name for it once it is saved: "Kiwi ••4417". Until then it is the bank's name: "ICICI card ••7781". The icon is the category that shop was last paid with.
- **Your own payments (47b):** the card or account that paid it last; a bank account is green with a bank icon. Cash, a removed account, or nothing known shows nothing.
- **A long name** is cut short; the digits always stay.
- **As built:** a debit told before this is known to be an ICICI card, so it shows the only saved ICICI card, or "ICICI card" without digits. Completed does not show the line. Only ICICI's credit card wording is read; a bank account's needs a real message first.

## Review round 106: the Agenda on Today (2 Jan 2027)

The owner asked for a new design and chose 45a, the line, from three (`TodayAgenda.dc.html`, group 45). Turned down: 45b, a diary page, and 45c, the next one big. 45a replaces the card of 25f and 25g; what it carries, the order of its rows and the limit of three stay the same.

- **Its use:** see what is still left today, and finish it with one tap.
- **The top:** "3 left today", and under it what is to pay, what was paid today and how many are late. "1 for tomorrow" when a payment due tomorrow is all there is.
- **The line:** a payment is its category's icon, a task is an empty circle to tap, red while late, and "1 more" is a dashed circle at the end.
- **Done:** a payment paid today stays as a green tick with "Paid", as a ticked task does, while there is room in the three rows. The card still goes once nothing is left.
- **The words:** "Late, since yesterday" and "18:00", in place of "Overdue · yesterday" and "Today · 18:00".
- **Built differently from the drawing:** the question keeps its orange dot, which means "needs you" everywhere. The payment is first, then the rest in their usual order.

## Review round 105: what is left to pay (2 Jan 2027)

Approved by the owner and built (`LaterCard.dc.html`, group 44). The old card had small dots on a line, and a white dot said nothing.

- **Its use:** how much still has to be paid in the next 30 days, what, and when, without opening anything.
- **Before you pay (44a):** the amount still to pay, how many payments, and each payment as its own icon with its name and day, in order.
- **After you pay (44b):** the amount goes down, "3 payments left, ₹859 paid", and that payment stays in its place with a green tick and "Paid" until its own due day has passed.
- **All paid (44c):** "All paid", how much was paid, and "nothing left". The card stays even when nothing else is coming up.
- **As built:** more than four payments slide sideways. The card only shows; Paid, Skip and Edit are on the rows below, as before. A skipped payment leaves the card.

## Review round 104: reminders that ring (2 Jan 2027)

Approved by the owner and built (`Alarm.dc.html`, group 43, ADR 0008).

- **Its use:** a reminder that is easy to miss as a notification now rings like an alarm for one minute, also on silent.
- **What rings:** a task with a time, an Agenda payment, a card bill, a Vault document's expiry, and the time to book a ticket. **What stays a notification:** a train, bus or show about to start, payments to confirm, and the daily task summary.
- **On a locked phone (43a to 43e):** a full screen with the time, the reminder drawn as what it is about, Snooze, Stop, and Done (a task) or Paid (a payment). The line round the phone is the minute running out. A payment's amount, which card and which document are not said before the phone is unlocked.
- **While the phone is in use (43f):** a strip at the top with the same buttons and the same line.
- **Nobody stops it (43g):** it goes quiet after a minute, and the reminder stays as an ordinary notification.
- **Snooze:** 10 minutes. For a task and a payment it is the time chosen in Task reminders, which now starts at 10 minutes, not 30. Before Tatkal opens, Snooze rings again at the opening time.
- **Stop** ends this reminder; the task or payment itself stays. **Done and Paid** ask to unlock the phone first.
- **Two at once:** the newest shows; when it is answered, the other rings.
- **Built differently from the drawing:** the notification left behind says "Rang at 6:00 pm" beside Loopd's name, not "You missed this at 6:00 pm" under the title, so that its own text stays.

## Small changes: reminder times, More's icon and Plan a trip (2 Jan 2027)

The owner's requests, on existing screens, so there is no new drawing:

- **Card bill (A8):** 11:30 am on the due day, not 9:00 am.
- **Vault expiry (V10):** a month before the expiry date, not 14 days. A document that was already reminded about is not reminded again.
- **Tatkal (T2, T3, T9):** 10 minutes before booking opens: 9:50 am for AC and 10:50 am for Non-AC. The notification says when it opens. A trip saved earlier keeps its time; change it with Remind me at. General trains and buses stay at the time booking opens.
- **More, on Today's top row:** three lines, not four squares.
- **Plan a trip (T2):** From and To are left out for a planned trip. They show when a place was said by voice or is already saved, and always for a ticket.
- **The planned trip's page (T3)** said "the four journey reminders"; there is one since 28 Dec 2026, and now it says so.

## Review round 102: four tabs and the mic, and More on Today (1 Jan 2027)

Chosen by the owner and built.

- **The bar (42a)** has four tabs with the mic in the middle: Today, Money, mic, Tickets, Planner. Six things in it was too many (owner).
- **More (42c)** is at the right of Today's top row, in place of the theme button, and the Screen time button beside it is gone. The theme is in More, Appearance; Screen time is More's tile and Today's own card. More is a full page with no bar, like Screen time and the Vault (owner), and back returns to Today. Its order is as before.
- **Review by voice, as built (42e, 42f, 42h; 1 Jan 2027):** the card goes on the real Review Inbox, 0.9 seconds after it opens, so it is seen first. Under the two matches and under "Nothing to accept" there is also a mic to say it again, as what was said can be misheard.
- **Without opening Loopd, as built (42g):** Speak is first in the icon's menu, above Add expense. The quick settings tile is called "Speak to Loopd" and is added by hand, as Android asks.
- **As built:** the orb turns when a tab is chosen and as the bar folds, and rests otherwise, so that it doesn't use the battery all day. A "Say it again" mic is beside Edit and Save. With something missing, such as the category, the screen says what, and only Edit is there. A question is answered on the same screen. Choices ("dosa or biryani") and text tools open the + sheet with the words on its line.
- **Today's tickets (owner):** with more than one ticket this week, the later ones are fanned out behind the soonest in their own colours, like the cards waiting for confirmation, in place of the rows. A tap on the ticket opens it; a tap on the ones behind opens Tickets. The title "Trips this week" is taken out (owner).
- **Tickets by voice (owner, 1 Jan 2027; no new drawing):** a ticket to book uses the listening screen's entry (42b) in Tickets' colour: the route, or "Tatkal ticket" without one, then "Tatkal · Non-AC", the day to book with its time, and the travel day. Plan a trip (T2) no longer needs From and To; without them, the planned trip's page (T3) and Tickets show "Tatkal ticket".

## Review round 101: the orb and the rising light (1 Jan 2027)

For the owner's approval; not built. The owner chose, from round 100, the bar of 2 (glass orb) with the listening screen of 3 (rising light). Group 42 is redrawn as one set.

- **The bar (42a):** two glass pills with the orb between them. The names fold away on the way down the page and come back on the way up.
- **Listening (42b):** the orb lifts out of the bar, flattens and opens into the line of light. The rest is as in round 100: big words, with the capture line's chips under them as they are understood and the light in that entry's colour (owner, 1 Jan 2027), then the amount with Save and Edit on the same screen.
- **Where More goes (42c), for the owner to choose:**
  - **1 the picture:** the owner's picture is at the top right of every tab, and opens More. Profile is its first card, then Vault, Screen time and the settings, as now. From Today, the profile sheet takes one tap more than before.
  - **2 in the bar:** More stays a tab, so one side has three names and the other two.
- **Review by voice (42e):** corrected (owner). There is no green behind the card: it flies off to the right as in the app (29j), the next card is already under it, and the handle on the line moves with it.
- **Two amounts, two matches and When it can't (42d, 42f, 42h)** are on the same black screen with the light at rest.

## Review round 100: the mic that grows (1 Jan 2027)

For the owner's approval; not built. The owner was not satisfied with the three glossy bars of round 99 and sent three pictures of the level they want: a glass orb, a ring of threads that reacts to the voice, and a glowing wave with big words. Group 42, board 42a, replaces round 99's 42a and 42b.

- **One idea in all three:** the mic in the bar is a small living version of the listening screen. Tapped, it grows out of the bar until it fills the screen, black in both themes. It moves with the voice in one cool light, and takes the entry's own colour only when Loopd has understood (green for a UPI expense).
- **Three directions, each a bar and its listening screen:**
  - **1 thread ring:** silver threads around the words; the bar holds the mic in a cradle.
  - **2 glass orb:** moving glass above the words; the bar is two glass pills with the orb between them.
  - **3 rising light:** light rises from a line under big words; the bar swells around the mic.
- **Words:** the newest are dim until they are sure. When something is missing, "Say the rest" takes Save's place and the entry stays (owner, 1 Jan 2027). It says "Listening" throughout ("Still listening" was dropped, 1 Jan 2027). Stop ends it at once.
- **Understood, on the same screen:** the amount, what for, when and how it was paid, with Save and Edit. Nothing is saved without Save. It replaces round 99's 42c card.
- **Scrolling (owner):** the names fold away on the way down the page and come back on the way up, as in round 99.
- 42d to 42h stay as drawn in round 99, and take the look of the chosen direction when it is built.
- The movement is drawn by a script in the file, and stands still when Android's animations are off.

## Review round 99: Speak to Loopd (1 Jan 2027)

For the owner's approval; not built. Group 42, dark and light. The owner asked for a mic outside the + sheet, Tamil and English, and Review by voice.

- **The bar (42a), three finishes to choose from:** a glossy bar that floats above the edge, with Today, Money, Tickets and Planner, and the mic in the centre, raised (owner). More moves to a button at the top of Today, and + stays above the bar.
  - **1 clear glass, 2 piano black, 3 black and gold.**
  - **Scrolling (owner):** the names fold away on the way down the page, so only the icons show in a smaller bar, and come back on the way up.
  - The bar with all five tabs, + and the mic, without names, was drawn first and not chosen.
- **Listening (42b):** the bar opens upwards and its tabs give way to the line, which moves like the voice. Stop is where the mic was. One mic for both languages, with a தமிழ் / English switch that stays as it was left. It stops by itself.
- **Understood (42c):** the line settles under the amount and takes the entry's colour. Save keeps it, Edit opens its form filled in, and the mic starts again. Nothing is saved without Save.
- **Two amounts heard (42d):** the owner picks one.
- **Review by voice (42e, 42f):** one clear match is accepted or deleted, with Undo; two are shown to tap; an unclear one opens. The amount is always the message's own. There is no "accept all".
- **Without opening Loopd (42g):** Speak in the icon's menu, and a quick settings tile.
- **When it can't (42h):** nothing heard, no internet, nothing to accept.

## Review round 98: Karthigai Deepam, Teachers' Day and May Day again (1 Jan 2027)

All 14 are approved (owner, 1 Jan 2027) and built (ADR 0027). Drawn again in this round:

- **41n · Karthigai Deepam:** no pillars, no beam and no cave; the temple stands at the foot of the hill, with the vel in its door. The small lamps at the bottom are gone. Lamps light up the steps from beside the temple, then the big flame, and the logo comes out of it.
- **41l · Teachers' Day:** no apple. A chalk teacher holding books is drawn on the board instead of the symbols.
- **41j · May Day:** a builder, a nurse, a farmer, a cook and a mechanic carry the logo in and toss it up. The crane and the painters are dropped.

## Review round 97: the opening screens move (1 Jan 2027)

The owner picked 40a and 40b, the Add item box; it is built. The opening screens (group 41) are drawn again, all 14 moving, on one board: dark and light are the same. Each plays for about 2.5 seconds, stays, and starts again on the canvas only. Answered in round 98:

- **Asked for:** New Year has rockets and crackers bursting over a lit city. Pongal has the pot boiling over in the middle, on the kolam, with a cow at the bottom right. Deepavali has crackers over houses, apartments and a few people. At Christmas, Santa comes over the snow with reindeer and gifts. The Halloween ghost roams. Valentine's hearts pop. For Ramzan and Bakrid the lanterns drop from the top, jump and settle, over the shadow of the Taj Mahal. Karthigai Deepam is a hill with a Murugan cave temple: lamps light up the steps, then the big flame on top.
- **Drawn differently:** 26 January and 15 August have the Red Fort, the flag going up and three jets. Tamil New Year has a house door opening. On May Day a crane brings the icon to the workers. Vinayagar Chaturthi has curtains opening on the umbrella, modaks and the mouse. Teachers' Day has a board being written on. Ayudha Pooja has an auto with its garland, tools, books and the aarti.

## Review round 96: Add item in view, and the opening screens (1 Jan 2027)

From the owner's list after #164 (answered in round 97):

- **Add item (group 40):** in a long checklist it was below the last row, out of sight. 40a and 40b keep it above the colours, as a field that stays while the list scrolls; each item added is followed by the next. 40c is a round + over the list.
- **Opening screens (group 41):** on a festival the opening screen shows that day's icon, with its festival filling the screen behind it. On every other day it stays as it is, dark or light.

Built without a drawing, as the owner described:

- **Notes:** Pin is at the top right of a card and Copy at the bottom right, for words and checklists. A note's window, and a tapped card, have only Share and Delete. A long press opens the window after 0.3 s instead of 0.5 s.
- **Tickets:** everything around a ticket takes the ticket's own colour instead of purple: Show ticket, Attach, Call conductor, the boarding note, the reminder and Today's Trips this week. Buttons are the ticket's deep colour; words and icons are its bright shade (dark theme) or deep shade (light theme). The tabs, To book and the trip form stay purple.

## Review round 95: loans by reason, and the bus on its road (1 Jan 2027)

- **39 · Trains** are approved (39a's train, 39b, 39d and 39e) and built. When the ticket doesn't say which berth a seat is, as in the railway SMS, the seat number shows alone, with no berth lit. A long station name gets smaller on its sign. A trip still to book is a short row under To book, no longer a dashed card; Booked? opens its ticket form.
- **39 · Bus:** the white tear line is gone. The road's yellow line is in its place, and the bus stands lower, on it. The driver's place is a steering wheel. The number plate says the operator until the travel-day SMS brings the bus number. **Built:** the bus number is also written larger under the seat, with the route, platform and boarding point; every seat on the ticket is kept and lit; a place such as CHENNAI-KILAMBAKKAM-KCBT shows its town big and the stop small. Only TNSTC and SETC buses get a plan. AC Sleeper, Non AC Sleeper and AC 3×2 have no plan yet (no screenshot). A bus ticket saved before this has no class, so it has no plan until its PDF is shared again.
- **Today's Trips this week (owner, 1 Jan 2027):** the soonest trip is the same ticket as in the Tickets list, and later ones stay short rows (changed the same day, round 102: a stack). On the travel day a bus's number, platform and Call conductor are under its ticket.
- **38 · One person's loans.** A tall card for each loan takes too much room when a friend borrows often, so loans with the same What for are one line (capitals and spaces don't matter). 38g: one black and gold panel, with a ring that turns green as money comes back and the number of times in it. 38h: a reason tapped open, each time with its account and whether it is back. 38i: a tile for each reason, as big as what is still to come. In both, money that came back and settled reasons are one row each below. **38g and 38h are picked (owner, 1 Jan 2027) and built.** The texts "Green = came back" and "Tap a line to edit it" are left out (owner, 1 Jan 2027). Borrowed money is in the same panel in pink, and a write-off has its own row, as it is not money back. In an opened reason the account is under the day, so long bank names fit.

## Review round 94: seats, skies and bus types (1 Jan 2027)

- **38 · One person's loans.** 38b was liked, so its idea stays: a card for each loan that turns green as money comes back. 38d is bright gold, filling from the bottom; 38e is black with the gold edge, as the UPI IDs, filling from the left. Brown is gone, as it looks like wood. 38f is a card tapped open: what was lent and what came back, each a row to edit. Money back goes to the oldest loan first, as now.
- **39 · Train.** The square between the berths, the dotted line in that box and the dotted tear line are gone. Three skies by when it leaves: morning 5:00 to 11:59, afternoon and evening 12:00 to 18:59, night 19:00 to 4:59. A seater coach (2S, CC, EC) shows seats, with the window only when the ticket says Window side. The signs always use station codes: a shared IRCTC slip already gives them (MS, TPJ).
- **39 · Bus.** The bus from above with your seat lit, chosen by the ticket's Class of Service and seat number. The seat plans are typed in from TNSTC's booking site (six buses, owner's screenshots, 1 Jan 2027): AC, Ultra Deluxe, Volvo, Deluxe 3×2, sleeper seater and lower berth seater. An upper berth shows the upper deck only. A class or a seat not in a plan, and redBus and AbhiBus, show the seat with no map. The front of the bus is one of three: seater, sleeper or Volvo.
- **A trip to book** no longer looks like a ticket: a small row under To book, with the travel day, where to, and when Loopd reminds you to book.
- **To do in the code:** a bus ticket's class is read from the PDF but not kept yet, and only the first of several seats is kept.

## Review round 93: a person's loans, and train and bus tickets (1 Jan 2027)

From the owner's phone test. The loan list and the tickets are drawn first; the rest below was small enough to build at once.

- **38 · One person's loans.** Its use: you open a friend to see what you gave, for what, and how much of each is still to come. So what it was for is the large text, not "Lent ₹6,000". Three to pick from. 38a, the river: newest on top, and the band is as wide as what was owed at that time, so it grows with a loan and narrows with money back. 38b: a card for each open loan that fills with green as it comes back, with settled ones small below. 38c: a khata page, with Gave and Got back columns and the rest ringed in red.
- **39 · Train and bus tickets,** the same paper as a show's ticket, in their own colours: blue for a train, green for a bus. Their use is finding your place at the station or the stand. A train has the yellow station boards, its coach, and the berths with yours lit. A bus has its lit board with the route and where it goes, its number plate once the travel-day SMS brings the number, the seat and the platform. A trip with no ticket yet stays an empty outline.
- **Built without a drawing:** the day on a note's card is at the bottom left, and a text note has Copy at the bottom right (a checklist is copied from its window); the six note colours, and a rainbow dot that opens a colour wheel for any other; a ticked row is struck out from left to right, then slides down; no "UPI" word on the bank card or the QR card, and My QR moves up with the opened card; lower ID cards; an ID added later doesn't replace the one picked; the light passes over a QR card each time it comes to the front; a loan or a borrowing must say what it was for, and has no separate note.

## Review round 92: black and gold (31 Dec 2026)

- **36d · The ID cards:** the owner picked A, black with the gold edge. In the dark theme the cards and the sheet were both black, so the sheet, which opens on top of another one, is a lighter shade (`#2D3242`); the cards are a deeper black, and the ones not in use have a faint gold edge too. In the light theme the sheet stays white.
- **37 · Valentine's Day** is approved. **Halloween** is approved with a bigger bat at the top left. All 14 icons are now chosen.

## Review round 91: three looks for the ID cards (31 Dec 2026)

- **36d · The ID cards:** the brown metals with wave lines looked like plywood (owner). Three plain looks to pick from, all with the approved entrance: A, black with a gold edge on the one in use; B, a colour of its own for each ID; C, pearl foil, like the seal in the QR.
- **37 · May Day** is approved.
- **37 · Valentine's Day:** the heart is a glossy jewel, with about 30 px of space between it and the V.
- **37 · Halloween:** the ghost L is on the left and the pumpkin on the right.

## Review round 90: three icons, and the sheet's entrance on repeat (31 Dec 2026)

- **36d · The ID sheet:** the entrance is the approved one, but the drawing played it once, just after the page opened, so the owner missed it. The drawing now opens the sheet again and again. In Loopd it plays once each time the sheet opens.
- **37 · Teachers' Day** is approved: the L as a pencil.
- **37 · Valentine's Day:** the turned L, smaller, with the heart sitting in the V where its ends cross.
- **37 · May Day:** the worker is on the left and the L is tilted to the right, so they don't touch.
- **37 · Halloween:** the ghost L is smaller and to the right, the pumpkin at the bottom left on its own.

## Review round 89: the ID cards again, and new ideas for four days (31 Dec 2026)

- **36d · The ID sheet:** round 88 joined the cards into one panel and lost the approved entrance, where each card rises in after the one before (75, 85, 95 hundredths of a second). The owner wants that motion kept. The three cards are separate again with the same entrance; only their look is new: each its own metal with fine lines, no small QR and no seal, and the part after @ is the big part, since it is what tells two IDs apart.
- **37 · Valentine's Day:** the Korean finger heart (owner's idea): 1, the hand with the L in the heart; 2, the L itself, turned until its ends cross like thumb and finger.
- **37 · May Day and Teachers' Day** are redrawn, two ideas each: the L on a crane with a worker, or a measuring tape; the L as a pencil, or with a cap on books.
- **37 · Halloween:** the L is the ghost, with a small pumpkin at the bottom left (owner's idea).

## Review round 88: four more days, and the ID list (31 Dec 2026)

- **36d · The ID sheet:** its motion is approved (owner, 31 Dec 2026). The three cards were repetitive and the seal at the top is removed. Now it is one dark panel in the bank's colour with only the IDs, and a single gold light with a tick that glides to the one tapped.
- **37 · Four more days,** asked for by the owner: Valentine's Day (14 Feb), the L in a heart; May Day (1 May), the L in brick with a helmet; Teachers' Day, the L in chalk, on 5 September, India's own day, not World Teachers' Day on 5 October; and Halloween (31 Oct), the L cut into a pumpkin.

## Review round 87: a sheet for the IDs, and லூ (31 Dec 2026)

- **36d · The bank's IDs in a sheet,** asked for by the owner in place of the dropdown: tap the ID on the card, and a sheet rises with each ID as a small card in the bank's colour, with its own QR. Tap one and the card behind turns to it. Add UPI ID is last, and a slide to the left deletes one, with Undo. The Edit button and its list are gone, as this sheet does both. Loopd remembers the ID used last and shows it first.
- **37 · Tamil New Year:** லூ, the first letter of லூப்ட், under a thoranam of mango leaves and marigolds (the owner's idea).

## Review round 86: a dropdown for the IDs, and Tamil New Year (31 Dec 2026)

- **36c, 36d · More than one ID for a bank:** a dropdown, asked for by the owner, in place of the cards lying below. The ID on the card is the button; tapping it lists the bank's IDs, the one shown ticked, with Add UPI ID last. It stays the same size with any number of IDs. Slide sideways for the next bank. 36e, the Edit list, is as before.
- **37 · Festival icons:** all are approved except Tamil New Year; Pongal is the logo's own L in sugarcane pieces (owner, 31 Dec 2026). The calendar, the gopuram and the banana leaf are not chosen. **To pick:** the Tamil letter for L with the green dot as its pulli (1), the front door (2), silk with its gold border (3), a nadaswaram and thavil (4).
- **Self transfers (owner, 31 Dec 2026):** Loopd stops asking when it is sure: the UPI ID paid is one of the owner's own, or both banks' messages have the same reference number. It is not spending, and stays in the Review Inbox as a line with Undo. With only the owner's name, or only the same amount, it still asks.

## Review round 85: the bill's colour is chosen, and IDs in place of app names (31 Dec 2026)

- **35 · Billing date is approved:** the first violet with its blue to pink line, and one row saying where the bill is heading beside the last bill (owner, 31 Dec 2026). The other colours are removed from the canvas.
- **36c · More than one ID for a bank:** the app names on chips are gone, because the owner knows only the ID. The bank's other cards lie just below the open one, each showing its ID, as in the Wallet; tap one and it comes to the front with its QR. 36d lists the IDs alone.
- **37 · Festival icons:** Christmas is approved. Deepavali's anu gundu lie closer and clear of the L, and Ayudha Pooja's spanner has no flowers. **To pick:** Pongal with the L as sugarcane, straight with the pot in its corner (1) or the logo's own L in stiff pieces (2); Tamil New Year as the daily calendar on Chithirai 1 (1), the temple gopuram (2) or the feast on a banana leaf (3).

## Review round 84: brighter bill colours, many QRs for a bank, and the last icons (31 Dec 2026)

- **35 · Billing date:** black and gold, violet only, and plum and rose are not chosen (owner, 31 Dec 2026). Four more: **1** teal, **2** the opposite of the card above (coral under a blue card, blue under an orange one), **3** a light panel with a violet line, **4** the first violet with its blue to pink line, which the owner liked. Teal would change to blue under a teal card.
- **36 · Get paid:** a bank can have more than one UPI ID, one for each UPI app (owner, 31 Dec 2026). 36c: chips under the card, named after the app from the ID's ending; tap one and the QR changes; + adds another. 36d: Edit lists the bank's IDs, with the one shown first.
- **37 · Festival icons:** Deepavali is the string of crackers, with two anu gundu at the bottom left. Christmas is Santa, with gifts at the bottom left. Pongal has no cow; the L is in its place. The kani and the auto are not chosen, nor their coloured L. **To pick:** Tamil New Year as a mango (1) or a kolam (2), and Ayudha Pooja as a spanner (1) or a gear with crossed tools (2), all with a white or steel L.

## Review round 83: one colour for the bill, and five icons again (31 Dec 2026)

- **35 · Billing date:** the row is chosen: where the bill is heading, beside the last bill (owner, 31 Dec 2026). The colour must not mix colours, nor be the card's own. No bank's card in Loopd is black, violet or plum, so each of the three looks is right under every card: **1** black and gold, **2** violet only, **3** plum and rose. Each is shown under a blue and an orange card.
- **37 · Festival icons kept:** New Year, Republic and Independence Day, Ramzan and Bakrid, Vinayagar Chaturthi with a smaller L, and Karthigai Deepam.
- **Drawn again, from what people do on the day:** Pongal with a small sun, clear sugarcane and the pot boiling over (1 with a cow, 2 with a bigger pot); Tamil New Year as the kani, the mirror with fruit seen first in the morning; Ayudha Pooja as an auto with its garland, banana plants and lemons; Deepavali as a lit string of crackers (1) or a flower pot (2); Christmas with the hat in its place, and gifts (1) or a small Santa (2).

## Review round 82: the bill's bottom row and colour, and livelier icons (31 Dec 2026)

- **36 · Get paid is approved** (owner, 31 Dec 2026), as drawn in round 81.
- **35 · Billing date:** the graph with its white marks is approved. "Buy today" and "Wait for 5 Dec" confused the owner and are gone; there is always one row. **To pick, the row:** 35a, what the bill will reach by its billing date at this pace, beside the last bill (the dotted line now climbs to that amount); or 35b, only the day to pay by. **To pick, the colour:** A violet, B the card's own colour, C night with a warm line.
- **37 · Festival icons,** drawn again: the L is no longer one fixed size with a sign beside it. It is part of each picture: a rocket's trail, rising from the Pongal pot, the flag flying, small in a big moon, a flower garland, Vinayagar's trunk, inside a flower rangoli, a lamp's flame, drawn in little lamps, and a candy cane. The same icons are shown at about their real size.

## Review round 81: Billing date and Get paid, drawn again from their use (31 Dec 2026)

Drawn, waiting for the owner.

- **35 · Billing date.** Its use: you open a card to know when its bill closes, how it is growing, and when something bought today must be paid. One card takes the place of the spending ring and the Billing date tile. The line climbs with each day's spending up to Today, and the bill's date stands at its end, said once. "Buy today" gives the day it must be paid by, from the billing date and the days to pay Loopd already keeps. In a bill's last days (35b) a second row shows how much later the same purchase is paid if it waits for the next bill.
- **36 · Get paid.** Its use: someone wants to pay you, so you show them the QR or send it. 36a: My QR is on the opened bank card. 36c: the card turns over and its back is the QR, in the bank's colour, with the banknote rings and the seal in its middle; slide for the next bank. Copy the ID or Share. 36b: the first time only, the UPI ID is typed on the card's back. 36d: the friend gets the same card as a picture, with the ID as text. Bank accounts only, one UPI ID each.
- The line draws itself, the calendar drops in and the card turns over once; with animations turned off on the phone, they show at once.

## Review round 80: Billing date, UPI ID and QR, festival icons (31 Dec 2026)

From the owner's list before the phone check (points 13, 8 and 14). Drawn, waiting for the owner.

- **35 · Billing date and 36 · UPI ID and QR** were not at the level the owner wants and did not show how they are used (owner, 31 Dec 2026). They are removed from the canvas and drawn again in round 81.
- **37 · Festival icons:** Loopd's own logo, with the festival's sign where the green dot is. The days that follow the moon move each year, so Loopd keeps a list of dates inside it, checked before it is built. Whether the icon can change well on the owner's phone is tested first.

## Review rounds 78 and 79: Decide for me (30 and 31 Dec 2026)

Phase 13, part 2. Its use: you can't choose between a few things, so Loopd picks one. The owner agreed the write-up on 30 Dec 2026, and asked for premium animations. Drawn in `Decide.dc.html`; each board plays by itself.

- Type `dosa or biryani` in the + line. While choices are in the line, the tiles make room for them. Loopd picks only when Pick one is tapped; Again picks again, and may give the same answer, as each pick is fair.
- **Round 78: the deck is chosen.** The choices are dealt as cards, turn over, shuffle, and the picked card rises and turns face up. A light that jumps between tiles and a reel of names are removed from the canvas.
- **Round 79: the card.** The owner asked why it had an infinity sign: it meant nothing, and is gone. A question mark is on the back instead. **The dark card lit from below is chosen and approved** (31 Dec 2026); a big letter on colour and a playing card are removed from the canvas.
- Its colour is Parked here's pink-violet. With animations turned off on the phone, the answer shows at once.
- Nothing is saved, and no new screen is opened.

### Decide for me, as built (31 Dec 2026)

What the drawings did not show:

- **Any number of choices** from two up. More than three lie closer together, so the names in the middle are partly covered until one is picked. Behind the answer there is only one card on each side.
- **The colours** go on with green, yellow and rose after the third card.
- **Long names** wrap, and get smaller rather than being cut.
- **A pick takes about 2 seconds,** and Again about 1.5. The phone gives a light vibration as the answer lands. A screen reader hears "Loopd picked Biryani".
- **Changing the line** clears the answer. Emptying it brings the tiles back.
- **The keyboard closes** on Pick one, so the cards have room.
- Its example, "dosa or biryani", is on the list for a line Loopd doesn't understand (12b).

## Review rounds 71 to 77: the parked card (30 Dec 2026)

- **The parking bay is chosen** (round 71): the photo between painted lines, dark like a road in both themes. The other cards of rounds 70 and 71 (a short card, a plain large photo, a ring that points to the vehicle, a billboard) are removed from the canvas.
- **The car stays as first drawn,** seen from above, with "Found it? Drive off". Round 72's headlights, key and gate were turned down: the owner wanted only the road under the car designed again.
- **Round 73's three roads** (a painted lane, a kerb, the bay opening into the road) were turned down too: "try different, or old is good".
- **Round 74's curved road** was turned down: a straight road only, a little shorter, or a bike.
- **Round 75's shorter road** with a car or a bike was turned down: "nothing looks good, remove bikes".
- **Round 76** drew a clean road with a green end, and two plain buttons whose car drove off after the tap, leaving a trail of light. The owner picked that last strip: "try like this in bottom".
- **Round 77 · 33d, approved** (30 Dec 2026). The strip is the slider: the car waits at the left with Found it at the right. As it slides, the words fade and a trail of light follows it; at the end it is found. There is no road and no dashes. With no photo, the car stands parked in the bay.
- Letting go early brings the car back. A screen reader finds a plain Found it button. Undo follows.

### The parked card, as built (30 Dec 2026)

What the drawings did not show:

- **While it looks for the place,** 33b shows the pin with "Finding your place…". The place is saved even if the sheet is closed meanwhile; if it can't be found then, a toast says so.
- **33c has two more reasons,** each with its own words: Loopd may not see the precise location, and the phone's location is off. The green button is then Allow location or Turn on location, with Take a photo under it. Coming back to Loopd finds the place by itself (owner, 30 Dec 2026).
- **After a photo,** the sheet shows the photo in place of the pin, and the row says "Take another photo". With no place it says "Photo saved".
- **On Today it is the first card,** above the Review Inbox's stack.
- **From the next day on,** it says "2 days" and "Parked on 28 Dec at 6:40 pm".

## Review round 70: Where did I park (30 Dec 2026)

Phase 13, part 1. Its use: find your vehicle again after parking. The owner agreed the write-up on 30 Dec 2026, with the location as well as a photo. Drawn in `Parking.dc.html`.

- **33 · Parked here** is a seventh, wide tile in the + sheet. One tap saves the place; nothing is typed.
- **33b · Place saved.** Closing the sheet in any way keeps it. A photo is optional. There is no map or address, as both need the internet. The first time, Android asks for the location, only while Loopd is used.
- **33c · No place,** in a basement or without the permission: a photo does it.
- **The card on Today** shows place and photo, place only, or photo only (the bay without Open in Maps). Open in Maps hands the place to the maps app. Found it deletes the place and the photo, with Undo.
- **One vehicle at a time.** While something is parked, the tile opens that spot, so it is never replaced by mistake.
- **Its colour** is a new pink-violet, as every module has its own.

## Review round 69: Share Loopd Tester (30 Dec 2026)

Its use: send the test app to a friend from Loopd itself. The owner agreed the write-up on 30 Dec 2026. Drawn as a view of `FirstRun.dc.html`, approved the same day.

- **32 · In More,** under Export logs, in the personal build only. Set up Loopd, Export logs and this row are a group of their own at the end, **Setup and help**; Privacy and backup keeps App lock, Vault lock and Backup & restore (owner, 30 Dec 2026). A tap opens Android's share sheet with the tester app's APK; there is no screen of Loopd's in between.
- **The tester app** is packed inside the personal build as a file. It is never installed on the owner's phone.
- **On a friend's phone** nothing new is drawn: the app is called Loopd, like the owner's (owner, 30 Dec 2026); only the last line of More, "Tester build", says which it is, and Set up Loopd has six switches, without Gmail alerts.

## Review round 67: first run (30 Dec 2026)

Phase 14, part 3. Its use: on a new phone, or after a reset, get Loopd working fully from one place. The owner agreed the write-up on 30 Dec 2026. The owner asked for switches instead of Turn on buttons, all on at the start, and then the code, the same day. Drawn in `FirstRun.dc.html`; 31 is the name screen of 10o with one more line.

- **31 · First open:** "Used Loopd before? Restore a backup" under Continue. It opens the restore sheet that is already built. The name comes back with the backup.
- **31b · Set up Loopd:** seven rows, each with one reason and a switch: Bank SMS, Notifications, Exact alarms, Battery: Unrestricted, Gmail alerts, Screen time and Weekly backup. Android never lets an app switch these on by itself, so the switches say what you want, and **all start on**. Turn on all 7 then opens the sheet or phone setting of each one, in order. With none left on, the button is Skip for now.
- **Ready:** a row the phone has allowed says Ready in green, and its part of the bar fills in its colour. What you refused is switched off at the end. From then on, and from More, a switch does its own step at once.
- **It opens once,** after the name or after a restore, then stays in More.
- **31c · After a restore:** Gmail asks for its app password again and the backup for its passphrase and folder, because none of them can leave the old phone.
- **31e · In More,** under Backup & restore: how many are off, in orange, or nothing when all are on.
- **Loopd Store** has no Bank SMS or Gmail rows.
- **Not part of it:** no welcome slides, no tour, and nothing is turned on without your OK on the phone.

## Review round 66: Not my spending, and refunds from the inbox (29 Dec 2026)

Asked for by the owner: some payments on their cards are for family, and a card refund could not be added from the inbox. **Approved and built** (`FamilySpend`, `RefundInbox`, `RefundPick`).

- **30, 30a · Not my spending:** a switch under Lent and Split, on UPI, Credit Card and Cash. On, the payment leaves Today, Money's totals, trends, categories and shops. A card's bill still counts it, and the line under the amount says so. Its refund follows it. A split payment can't be turned on.
- **30b · Used for family:** at the end of Card details and Account details. New payments start as not my spending, however they are saved: the form, a slide, Looks Good or the notification. The switch on each payment changes only that one.
- **30g** is asked once, after saving with the switch newly on, and only when there are saved payments to change. Split ones stay as they are. Undo takes them all back.
- **30c, 30d · Family** is a small violet mark in the Review Inbox and in Money's list, where the amount is grey.
- **30e · A card refund** with one purchase of the same amount shows it in green, and a slide right adds it. With none or several, Review opens 30f.
- **30f** lists purchases on the same card, made before the refund, in the last 90 days, with enough left to refund: the same amount first, then the newest. It shows three, and Show more adds five. **Not in Loopd** only takes the money off the bill.
- **In a bill's View expenses, Money and Show all** (owner, 31 Dec 2026), a refund is not a row of its own when its purchase is in the list: the purchase says "₹400 refunded". Edit expense lists its refunds above Add refund, and a tap opens Edit refund.
- **Built, not drawn:** tapping a "Not in Loopd" refund in Money opens a small sheet with its amount, card and Delete, because it has no purchase to open.
- **Also changed:** Split's line reads "Only your share is your spending" (owner, 31 Dec 2026; 30 shows the older "Spending until friends pay you back"), and Today's count of expenses leaves out refunds and family payments.

## Review round 65: the show's notification, and calling the conductor (28 Dec 2026)

Asked for by the owner: the movie ticket had no notification, and **Call conductor** went away with the 2-hour reminder (12 Dec 2026). **Approved and built,** with the call button white like Show ticket (owner).

- **29p · A show:** one notification, 30 minutes before it starts (owner), in the ticket's own colours: a countdown, the movie, the cinema, screen, seats and class. **Show ticket** opens the ticket, and **Done** removes it. It works as the train and bus ticket does: it stays until Done, and once the show starts it says the start time.
- **29p · The bus ticket:** a white round call button beside Show ticket and Done. It opens the phone's dialer with the conductor's number, and comes only when the bus SMS gave one. A train has none.
- **More than two seats** show as "C3 +2"; the ticket has them all.
- **The tab Travel is now Tickets** (owner, the same day), on the bar, the screen and the bus's notification. The older drawings still say Travel.
- **No "new ticket found" notification:** Loopd reads Gmail only while it is open, where Today shows the ticket.

## Review round 64: a light at the side, and a handle under the card (28 Dec 2026)

Asked for by the owner after their phone test of round 63: the slide moves well, but the red and green tint sat behind the card and could not be seen, and the "Delete, Tap a card to review, Save" line needed another design. Three ideas were drawn (29l to 29n). **The owner chose 29l's light, much narrower, with 29m's handle; both are built.** The colour over the card (29m) and the glowing edge (29n) were removed.

- **29l · The light:** a narrow band down that side of the whole screen, over everything, the card too. Green saves, red deletes, orange opens Review. It grows with the slide. It is brightest at the very edge and fades slowly and evenly (owner, 28 Dec 2026).
- **29l · The handle:** Delete at one end, Save at the other. It moves with the card; dragging it moves the card, and a tap on an end does the same as a slide. The words "Tap a card to review" are gone; a tap still opens Review.
- **The small cards on top:** payments, and everything else about money, are in the review orange (owner, 28 Dec 2026). Tickets keep their own colours, and the fan on Today stays as it was.
- **29o · On a list:** the same light in Travel, the Vault and the Agenda, always the full height of the screen (owner). It is one shared part (`LoopdThrow`).
- **Open app** (owner, the same day): opens the booking's own page in the BookMyShow app, not just the app. See ADR 0023.

## Review round 63: the owner's picks, and one slide to delete everywhere (28 Dec 2026)

29f, 29g, 29j and the new 29k. **The owner chose the fan, the recliner seat and 29j, and approved 29k with the Agenda added (28 Dec 2026). All four are built.** 29h (seal and tear) and the other two seats were removed.

- **29j · One card at a time:** no small Save or Delete tag on the card while it slides (owner); a green or red glow at the screen's edge shows which it is. The words under the card work without swiping.
- **A tap opens Review** for a payment, a train ticket or a bus ticket. A movie ticket has nothing to review, because its email says everything and the whole ticket is on the card. Swiping right on one that needs a look opens Review instead of saving it.
- **29k · Slide to delete:** the whole row is thrown away to the left and the list closes up, with Undo. No red button appears. It replaces the old slide in Travel (upcoming trips, shows and Earlier) and the Vault (Recent and inside a category), which is one shared part in the code. The Agenda had no slide before; it has the same one now, for tasks and payments (owner, 28 Dec 2026).

### Round 63, as built (28 Dec 2026)

What differs from the drawings, or was settled while building:

- **Today's front card is the first card in the Review Inbox,** so a tap opens the same one.
- **The words under the card** follow it: Dismiss for a card that isn't spending, and an orange Review in place of Save when it needs a look. A self transfer where only the amounts match has no Delete, because it would take two messages.
- **Question cards** (Same payment?, Is this lending?, Money back?, Lent) have no slide; the small cards on top move past them.
- **A complete train or bus ticket** is saved as its SMS says. When Travel has a ticket with that PNR, it changes that one, and Undo puts it back as it was.
- **By bank and By shop** are under the card, only when more than one payment waits. Looks Good all shows for a chosen bank, or when only one bank has payments.
- **Many seats** go under the screen, on as many lines as they need. The ticket's date has no year.
- **The bank's own upcoming debits and Book by days** in the Agenda can't be thrown away: they are not tasks.
- **With Reduce Motion on,** a card goes at once. A screen reader gets Delete as an action on each row.

## Review round 62: the fan, smaller seats, and Save and Delete that move (28 Dec 2026)

29f, 29g, 29h and 29j, redrawn after round 61. **The owner chose the fan, seat 2 and 29j (round 63).**

- **29f · Today, the fan:** the cards behind are turned a little, plain, each in its own colour. A tap opens the Review Inbox. With only one waiting there is no fan.
- **29g · Smaller seats, three designs:** 1 shell, 2 recliner, 3 round. The ticket shows 1.
- **29h and 29j now move,** in a loop of four steps: save a ticket, delete a ticket, save a payment, delete a payment, with Undo after each. With Reduce Motion on, they stand still.
- **Payments show their full card** in the Review Inbox (owner): name, amount, account and category. This replaces the short rows. One that needs a look has the orange edge and "Tap to review".
- **29i, lift and slide,** was removed (owner).

## Review round 61: new stacks, sofa seats, and a premium Save and Delete (28 Dec 2026)

29f to 29j, redrawn after round 60. **Changed again the same day, in round 62.**

- **29f · Today, three stacks.** No buttons on the card in any of them; a tap opens the Review Inbox. **Fan:** the cards behind are turned a little, like tickets held in a hand. **Wallet:** each card behind shows its name and its amount or date above the front card. **Side deck:** the next cards stand behind it on the right.
- **29g · The ticket, look A** (the owner's choice): date, time and tickets in one soft box, short dashes between the halves instead of dots, and half the space around the QR. With no QR, the seats are sofa chairs with their numbers, in the ticket's own colour; the booking ID and total are under them. The lower half is one part with two forms, for either app.
- **29h · Save and delete, idea 1, seal and tear:** a swipe right presses a green seal onto the ticket; a swipe left tears it along its own line. A payment's circle turns into the seal, or its row is crossed out. No coloured side panel.
- **29i · Idea 2, lift and slide:** a tap lifts the card over a blurred list, and a round knob slides to Save or Delete. A tap on either word works too.
- **29j · Idea 3, one card at a time:** the card is thrown right to save or left to delete, the next one comes up, and small cards on top show what is left.
- **In every idea:** Undo stays, a payment that needs a look opens for review instead of being saved, and there is a way without swiping.

## Review round 60: a clean stack and Save and Delete off the cards (28 Dec 2026)

From the owner's phone test of part 3. **Turned down by the owner the same day, except the ticket's look A:** edges under the card on Today, a coloured side panel when swiping, a bar at the bottom, and look B (a calendar leaf with a large booking ID). Redrawn as round 61.

## Review round 59: a ticket with no movie picture (28 Dec 2026)

The owner's District email has no movie picture (29e). **The owner chose option A on 28 Dec 2026, built on `feat/show-tickets`.**

- **One ticket for both apps** (owner, 28 Dec 2026): the app sets only its colours. The movie picture shows whenever there is one, from either app, and the ticket changes to the no-picture design when there is none.
- **Option A:** the name takes the picture's place, larger, over a faint film strip. **Option B:** the picture's place shows a small cinema screen with the movie's first letters.
- **District's email has the language and 2D/3D,** so they are chips beside the certificate. BookMyShow's has neither.
- **A poster is looked for first** on District's public movies page, for either app's booking (owner, 28 Dec 2026); option A is what shows when none is found.
- **As built:** District's email doesn't say what its QR holds, so its ticket has no QR yet. The screen, booking ID (larger) and total take the whole width.

## Review round 58: show tickets from BookMyShow (28 Dec 2026)

Phase 12, part 3, group 29. Its use: on the day of a show, its details are in Loopd without searching. **Approved by the owner on 28 Dec 2026 and built on `feat/show-tickets`.**

- **The ticket** follows a picture the owner sent (28 Dec 2026): the movie picture, name, certificate and place on top; date, time and number of tickets under a white line; round cuts at the sides, with no outline across them; then the QR code, screen, seats, booking ID and total. An earlier version without the picture and QR (dark or all red) was replaced the same day.
- **One ticket, two colours (29d):** BookMyShow red, from the owner's picture, and District purple. District's purple is a close match, not an official colour code. The names are plain text; no logos.
- **Only what the email says is shown.** BookMyShow's emails have no language or 2D/3D, so the chip is the certificate. With no picture (not downloaded, or the store build), the ticket changes to 29e's option A (round 59).
- **29 · Today** shows the full ticket on the show day only, with Open app under it.
- **29b · Travel** keeps upcoming shows with the trips, in date order, with a Shows filter. The card is the ticket's top part; a tap opens the full ticket. The show moves to Earlier the next day.
- **29c · Review Inbox** shows the full ticket, with delete and a green Save under it. Nothing is saved before that.
- **The total** is for information; the spend still comes from the bank's message, so it is never counted twice.
- **Not drawn, on purpose:** reminders, and adding a show by hand.
- **As built:** the total's amount is in Plus Jakarta Sans, because the bundled JetBrains Mono has no ₹. With large text the movie picture gets smaller, so the name keeps its room. Travel's Shows filter is there only when this build can read emails, or a show is saved.

## Review round 57: Profile with Copy (27 Dec 2026)

Phase 12, part 2, group 28. Its use: give a job form each answer with one tap. The five boards are one, `Profile.dc.html`, with a mode.

- **28 · Profile** opens from the picture on Today and from More: the filled links and job answers, each with a Copy icon (owner, 27 Dec 2026, in place of the word), which turns into a tick for a moment. The resume shows its name and date, with Share.
- **28b · The resume was deleted:** the row says Choose resume. One never chosen is not in the list.
- **28c · Edit profile** is the sheet used until now, with the new fields. It opens directly while nothing is filled in.
- **28d · Ask once for the links,** with Skip.
- **28e · Choose resume** lists the Vault's documents, after the Vault lock.
- The icon menu (Copy LinkedIn, Copy GitHub, and Add expense since 30 Dec 2026) is drawn by Android, so it has no board.
- **Approved by the owner on 27 Dec 2026.**

### 28f: the picture and name in Profile (27 Dec 2026, option A chosen and built)

Asked by the owner after trying the build. Three options (`ProfileHeadOptions.dc.html`), with nothing added to the picture and name:

- **A · Cover (chosen by the owner, 27 Dec 2026):** the Money card's ocean colours with Loopd's curve across the top of the sheet, the picture in the middle over its edge, the name under it. Edit and Close sit on the cover.
- **B · Name card:** the same colours on a card under the title, with the picture and name on it.
- **C · Big name:** no colour; the name large on the left and a square picture on the right.

Boards 28 and 28b still draw the first header, with the title and a small picture. In the app a screen reader still hears "Profile" before the name, and the cover with Edit and Close stays while the rows scroll.

### Profile, as built (27 Dec 2026)

What was settled while building:

- **Edit profile** no longer has the long note about using your real name, as drawn. The first open still has it.
- **A link that is not whole,** such as only a user name, is not saved: "Paste the whole GitHub link, such as github.com/yourname." `http://` becomes `https://`.
- **With no resume,** Edit's row says None and Choose.
- **An empty Vault** in Choose resume says to add the resume there first. "No resume in Profile" shows only when there is one.
- **While Choose resume is open** screenshots are blocked, as in the Vault, and it closes when Loopd leaves the screen.
- **Opening the resume** goes to its page in the Vault, and back from there is its category.
- **The question for the links** does not come when a link is already saved, waits for App lock, and never opens over another sheet: it comes the next time instead. Closing it in any way counts as Skip.
- **Email, phone and the intro** are hidden in Android's preview of what was copied. The two links are not.
- **Copy's tick is drawn** (owner, 27 Dec 2026): the copy icon shrinks away, green fills the button from its middle and the tick draws itself with a small pop and a light vibration, then the icon comes back. With animations off it just changes.
- **The sheets are as tall as their content** (owner, 27 Dec 2026), not the full height drawn, and scroll once that is over the screen.
- **If all answers are cleared,** the list closes, as there is nothing left to copy.

## Review round 56: "Repeat?" and debits the bank tells of (26 Dec 2026)

Phase 12, part 1, PR C, group 27. Its use: regular payments get into the Agenda with one tap, and the owner knows of a debit before it happens. The question card is 26b's; the rows are 25's.

- **27 · Repeat? the same amount:** "Repeat Skytel every 84 days?", with the days it was paid.
- **27b · Repeat? the amount changes:** "Usually about ₹225 · last 3 months".
- **27c · From your bank, Later:** a plain ₹ and "from your bank" for a debit that is not in the Agenda. One that is keeps its row, with "₹50 more than usual" or "₹20 less than usual" under its date.
- **27d · From your bank, on Today:** the owner's payment keeps Paid; the bank's row has none.
- **Approved with the middle amount and five fixes** (owner, 26 Dec 2026): 27d counts only overdue and today's items as due, with tomorrow's payment last; an amount that changes is the middle of the last three everywhere, "about ₹225" in the row; the rules' check on the owner's payments was to be reported; "less than usual" is as grey as the date and only "more than usual" is bold; rows with three lines have 2 dp more between them and equal space above and below.

### "Repeat?" and the bank's row, as built (26 Dec 2026)

What was settled while building:

- **How it repeats:** three payments that keep about the same date are monthly, or every 2 months. Three that are 28 days apart are every 28 days. Two are every so many months or yearly when they keep the same date within 3 days, and otherwise every so many days, as 84 for a recharge.
- **When it is too late to ask:** a week after the next date.
- **"Also buys other things there"** means another purchase there in the 90 days before the last payment.
- **Until three were paid,** an amount that changes is expected to be the last one. It is in whole rupees.
- **When the bank gives the amount** for one that changes, the row shows it without "about".
- **After No,** the toast says "Won't ask about Skytel again" with Undo. A repeating payment stopped or deleted is not asked about either, until its Undo.
- **The bank's row and a payment** are the same at the same shop within a week, or with the same amount within 3 days. A row goes when an expense of that amount is saved at that shop, or at any name within a day of its date, as a bank writes a shop in more than one way.
- **Its message read again** never brings back a row that was paid. A later message about it changes its amount and date.
- **If a payment added from the bank's row is deleted,** the bank's row shows again.

## Phase 12, part 1: repeating payments in the Agenda (26 Dec 2026)

Built from group 25 (round 54), approved by the owner on 26 Dec 2026, in one PR with the drawings. This is the first of three PRs: no matching of detected payments and no "Repeat?" questions yet. What differs from the drawings, or was settled while building:

- **Paid or skipped, a payment moves one time only,** so a second missed month still shows as not seen yet. Tasks still jump past today, as before.
- **Skip on every so many days** counts from the due date.
- **Deleting the saved expense** from anywhere opens the payment again; Undo closes it again. An older time opens on its own, without the repeat.
- **Stop repeating** saves what was changed in the sheet, closes it and says "Stopped repeating · last one Sun 20 Dec" with Undo. It shows for payments only; a task's repeat is ended with None.
- **Delete is the bin in the sheet's header** for tasks too, as in 25e, not a red row under Save.
- **Completed** says "Paid today" or "Skipped today" for a payment, and tapping it opens its sheet.
- **Today's card** reads "Agenda · 1 tomorrow" when a payment due tomorrow is all there is; tomorrow's payments are not counted in "due" or "more". A task ticked there stays crossed out only while there is room in the three rows.
- **The reminder's button is Paid.** It opens the expense form, and the reminder stays until that is saved. Snooze is kept.
- **The daily task summary and "tasks today" in the capture line** leave payments out. The week ahead answer shows them with the amount.
- **A small fix on the way:** changing only the words of a monthly task due on a shortened day (28 February) lost its 31st. It is kept now.

## Review rounds 52 to 54: Agenda and repeating payments (26 Dec 2026)

Drawn in the 18 `Agenda*.dc.html` boards, group 25, over the existing Tasks design. Its use: see what is coming and what is still to pay, and close it with one tap.

- **Round 52** showed the list, the new repeats, Paid, Skip, Stop, not seen yet and Today's card. The owner agreed with the logic, not the look.
- **Round 53** (owner's list): one-line rows with the category's icon and a small tinted Paid; Skip moved into the row's tap actions; the 30-day card with a line and dots, only in Later; one card per group with the date in each row; at most three rows on Today; Custom repeats; quieter Stop and Delete; the Paid moment; and **Tasks is called Agenda** everywhere, with the filters Today, Later and Completed.
- **Round 54** (approved, with changes): a new payment reminds on the due day at 09:00, with only On the day and No reminder; a plain ₹ icon until the first save as Paid; "This week" became Next 7 days; Today's card puts payments not seen yet first; and Paid is at least 44 px high with clear space around it.
- Small grey text has at least 4.5:1 contrast in both themes.
- Screens 1, 8, 9 and 9b say Agenda and Later too.

## Review round 51: Top shops as a podium (20 Dec 2026)

After the first phone test the owner moved Top shops off Money and onto the Spending trends page, drawn as a podium, 1 · 2 · 3 (20 Dec 2026). Money goes back to how it was. Drawn in `ShopPodium.dc.html` as SH1 in group 24: a fourth story card after By day of the week, the three shops paid most this month so far, Fuel, Rent, Subscriptions, Insurance and Investments left out; a tap on a shop opens its page (SH2, unchanged). Three styles, for the owner to pick:

- **A · Podium:** an amber card; white steps, the first in the middle and tallest, each shop's tile, name and total over its step, the step with its number and count.
- **B · Medals:** a night-blue card; the steps gold, silver and bronze with the total on them, and a medal with the number on each shop's tile.
- **C · Pillars:** a blue-violet card; round pillars like the weekday capsules, each shop's tile on top of its pillar, a crown over the first, names and counts underneath.

**The owner chose C, Pillars (20 Dec 2026).** A and B stay on the canvas as the options that were drawn.

## Phase 11, part 5: shop history (20 Dec 2026)

Built from round 50's shop page (SH2) and round 51's Pillars (SH1, C), approved by the owner on 20 Dec 2026, in one PR with the drawings (owner). Round 50's Top shops list on Money was built first, then taken off after the first phone test; Money is as it was. What differs from the drawings, or was settled while building:

- **Top shops leave out Fuel, Rent, Subscriptions, Insurance and Investments** (owner, 20 Dec 2026, after the first phone test): a payment in one of them is not counted for any shop there, though it still counts in Categories and everywhere else. A shop's own page still lists everything paid to it.
- **The pillars are this month so far,** "1 to 15 November", whatever Money shows, like the rest of the trends page. With fewer than three shops there are fewer pillars; with none the card is hidden. A shop whose purchases were all refunded is left out.
- **The pillars' heights are fixed by place,** not by amount, so the first always stands tallest.
- **The shop page's rows are Money's rows,** named by their day: "Sat 6 Dec" over "Food · 8:00 pm", with the coloured dot for how it was paid, not "UPI · Primary" (no method or account names in rows, owner, 13 Dec 2026). A refund is not listed; the purchase keeps its "₹X refunded" mark.
- **An earlier year's month** says its year: "December 2025".
- **The latest payment's spelling** names the shop on the pillars and its page.

## Review round 50: shop history (20 Dec 2026)

Phase 11, part 5, drawn in `ShopHistory.dc.html` (SH1 and SH2, group 24). Its use: see how much goes to one shop, and every payment there, without searching. The owner's answers before drawing (20 Dec 2026): a shop is its **Paid to** name with capitals and spaces ignored, and names are never joined; totals for this month and this year, each with its count; a person paid as an expense shows the same way, while lending stays in Dues.

**Changed after the first look (owner, 20 Dec 2026):** Top shops shows three, not five; the line under Paid to in the expense form is dropped, so the form is unchanged; and no existing screen is redrawn, so SH1 copies Money's Categories card as it is.

- **SH1 · Money:** **Top shops** under Categories, the three names paid most this month, leaving out Fuel, Rent, Subscriptions, Insurance and Investments, in the Categories card's style, each with its count and latest category. A tap opens the shop.
- **SH2 · One shop:** opens over the tabs, like Spending trends. The name and its latest category; **This month** ₹4,000 · 3 payments and **This year** ₹33,000 · 36 payments; then every payment, newest first, by month, each with its day, time and how it was paid. A tap on a payment opens that expense, as on Money. Totals follow Money's rules: a refund comes off, and a split bill counts your share (owner, 31 Dec 2026; its row keeps the **Split · ₹1,400 owed** mark).

Not drawn: the form line, Show all for shops, charts, renaming or joining shops, a shop's last price, and lending.

## Phase 11, part 4: split a bill (20 Dec 2026)

Built from round 49 (SP1 to SP6). What differs from the drawings, or was settled while building:

- **Only your share is spending again (owner, 31 Dec 2026), as SP3 and SP5 drew it. This replaces the next three points where they say otherwise.** A ₹2,100 bill split three ways counts ₹700 everywhere, and money paid back or written off changes nothing. The row shows ₹700 with **Split · ₹1,400 owed**, then **Split · ₹2,100 in all** once nothing is owed. On a card's bill the row shows ₹2,100, as the bill counts it whole. The form and the Split sheet say "Only your share is your spending".

- **The whole bill is spending until it is paid back (owner, 20 Dec 2026, after the first phone test; this replaces SP3's and SP5's "only your share is spending").** A ₹2,100 bill split three ways counts ₹2,100 in Money, its category, its account or card and the trends. Money paid back, or set against what the owner owed that friend, comes off the bill's own month, even when it comes in a later month. A share written off stays spending. A card's bill always counts the whole bill.
- **Wording that follows from it:** Save says **Save ₹2,100** and the toast "Saved ₹2,100 · Food · split with 2"; the Split row says "Their shares go to Dues · spending until paid back"; Split's totals say "your share" and "to Dues · until paid back", with "All ₹2,100 is your spending until they pay you back." (on a card: "Kiwi’s bill counts all ₹3,600. What they pay you back comes off your spending."); Add someone says "It is your spending until they pay you back."
- **The Money row** shows what counts now (₹2,100, then ₹1,400 after one friend pays ₹700) with **Split · ₹1,400 owed**, then **Split · ₹2,100 back** once everyone has paid (or **Split · ₹2,100 in all** when it was written off).
- **A friend's share is a loan linked to the bill** (`split_of`, database version 30), paid from the same bank, Cash or card. A plain loan still can't be paid by card; only a split's share can.
- **Take a friend out** with the **×** at the end of their row. It is greyed for a friend who has paid back, as the note under the totals says.
- **The Money mark** sits under the amount, where a refund's mark goes, not under the shop's line.
- **Not built:** SP1's "Shared it? Split it below" line under the amount; the Split row already says it.
- **Add someone** has a name box and the Dues list, without the contacts button: lending's person picker can't be used from the expense form, as lending already uses the form.
- **In Dues** a share reads "Lent ₹700", with "Saravana Bhavan · Split · 18 Dec · from Primary ••2210", and a tap opens the bill's form, so the split is changed in one place.
- **Delete:** deleting a split bill deletes its shares too; it is refused while a friend has paid back ("Someone in the split has paid you back. Delete that in Dues first."). Undo brings the whole split back, and undoing a Review Inbox split puts the payment back in the inbox.
- **Duplicates:** a payment the SMS or email reports again is matched by the whole bill, not by your share.

## Review round 49: split a bill (19 Dec 2026)

Phase 11, part 4, drawn in `SplitBill.dc.html` (SP1 to SP6, group 23). The owner's answers before drawing: a bill can be split from Add expense and from a detected payment in the Review Inbox; a split can be paid from any bank, Cash or a credit card; it stays one split that can be opened and changed later; shares are equal at first and any of them can be changed.

- **SP1 · The expense form:** a green **Split this bill?** row under the amber **Lent this to someone?** Lent moves the whole amount to Dues; Split is for a bill you shared.
- **SP2 · Split, equally:** the total and how it was paid; **You** and each friend, picked from Dues or typed as a new name (**Add someone**). Equal at first. Your share is what is left, never typed. Each friend says what Dues will show: "Will owe you ₹700", or, for someone you owe, "You will owe Arun ₹3,300". A bar shows your spending (green) against what goes to Dues (amber). **Use this split** goes back to the form.
- **SP3 · The form with its split set:** the row says who it is split with and how, under the amount "Your share ₹700 · ₹1,400 to Dues", Lent is hidden, and Save says **Save your ₹700**.
- **SP4 · Paid by card, one share changed:** a changed share is outlined in green and the chip becomes **Split equally**. The card's bill still counts all ₹3,600, as the owner paid the card for everyone.
- **SP5 · Money:** the expense shows only your share (₹700), with a small **Split · ₹2,100 in all** mark; the day's total and every spending total count ₹700.
- **SP6 · Edit the split later:** opened from the expense. A friend who has paid back is locked at what they paid back; to take them out, their money back is deleted in Dues first. A change here changes Dues too.

Not drawn: a friend's line in Dues reads as a loan does today, with the bill's name ("Lent ₹700 · Saravana Bhavan, split"), and opens the split.

## Phase 11, part 3: Dues (19 Dec 2026)

Built from round 48 (DU1 to DU5). What differs from the drawings, or was settled while building:

- **Lending is now Dues** everywhere the owner sees it: the Money segment, "See all in Dues" on Today's lent card, "Move it to Dues" in Transaction details, and "Add to Dues" in the Review Inbox.
- **One amount per person.** Money lent and money borrowed from the same person are set against each other, oldest first on both sides, and only what is left shows: lent ₹2,400 and borrowed ₹6,400 is "You owe Arun ₹4,000". Nothing is saved for this; it is worked out each time. Paying back the ₹4,000 settles both sides.
- **The person page (DU2) has one list,** newest first: lent, borrowed, money back, paid back and written off. Each opens its own edit sheet, so the separate History is gone (owner, round 48) but money back stays reachable. A loan or borrowing that was set against the other side says "Taken off what you owe" or "Taken off what Arun owes" rather than Settled.
- **Write off** is in the menu only while the person owes the owner, and writes off that net amount. A borrowing is never written off.
- **The statement to share** stays only for someone the owner has never borrowed from, as a statement for money owed was not wanted.
- **The borrow sheet (DU3)** says what happens next for anyone already in Dues: "After this you owe Arun ₹5,200", "After this Arun owes you …" or "After this nothing is owed either way". Lending more to someone the owner owes says the same.
- **The Review Inbox (DU5)** uses its existing cards rather than a list of answers. Money in from a person: "Yes, money back" (amber) and a new "I borrowed it" (pink). Money out: "Lent, paid back or expense?", with Paying back first and pink when the payee matches someone the owner owes, and only shown at all while the owner owes anyone.
- **Colours:** "You owe" is pink (`owe`, `oweTint`); amber stays for money owed to the owner; red stays for overdue and delete.

## Review round 46: spending trends (19 Dec 2026)

Phase 11, part 2 (proposal revision 3.6): month by month, each category this month against last, and spending by weekday. A new group 21, both themes, with the made-up November of the Money mockup (₹19,070 by 15 Nov), so the figures match screen 5a.

**Drawn again (owner, 19 Dec 2026):** the first drawing put a new green card on the Money tab in place of the Ocean card ("why u changed card in money tab"), and the owner did not like the trends page ("not good try different"). Now:

- **5d · The Money tab as built,** the Ocean card unchanged, with one new row under it: **Spending trends**, "₹2,920 more than by 15 October". A tap opens the trends page.
- **Three styles of the trends page were drawn. The owner chose A, story cards (19 Dec 2026),** and 5e shows it. B and C are removed from the canvas:
  - **A · Story cards:** three bold gradient cards, one thing each. Violet: November so far as a big amount over a smooth line through six months (this month dotted, the average dashed). Orange into rose: "Shopping is up ₹2,850, Fuel is down ₹330", then each category with what it was by 15 October. Green into teal: "Saturday is your big day", seven capsule bars.
  - **B · One chart at a time:** Months, Categories and Weekdays as tabs, each with one big chart on an Ocean-coloured card and three short rows under it. The board shows the three tabs one under another. Categories is a two-sided chart: less to the left in green, more to the right in orange.
  - **C · Bubbles and heat:** each month a bubble as big as its spending; this month's categories as one colour strip over the same days of last month's, with chips for the differences; and the last 8 weeks as a grid of days, brighter for more spent, with an average day under each column.

What the page decides, for the owner to check:

1. **The comparison is by the same day.** In the middle of a month, all of last month against half of this one would always look like less; so November so far is set against 1 to 15 October.
2. **Expenses only,** as on Money: refunds lower the month the purchase was in; lending, money in and card bills never count. Card bill adjustments count, as they are expenses under Bills.
3. **The weekday average uses the last 8 weeks.**
4. **No limits and no advice:** the page shows how spending changes, never a budget or a warning (owner, 19 Dec 2026: budgets removed).
5. **Where it opens:** only from the row on Money. Today's "December so far" card could open it too.

## Review round 47: the trends card on Money (19 Dec 2026)

After seeing part 2 (owner, 19 Dec 2026): **Categories stay on Money**, as they follow the period picked there (a day, a week or a past month) and the trends page shows only this month. **The trends page opens over the tabs**, like Screen time, so it has no tab bar. **The trends card under the Ocean card gets a new look**; the options sit beside 5d and 5e in group 21, both themes.

- The first three were A (a violet strip), B (three story tiles) and C (a big number). **The owner picked B and asked for more like it (19 Dec 2026)**; A and C are removed. Four B designs were drawn, and **the owner chose B4, story rings (19 Dec 2026)**; it is built. B1 to B3 stay on the canvas, not chosen:
  - **B1 · Three story tiles:** "Spending trends · See all", then three small tiles in the three cards' colours: this month against last, the category that went up the most, and the biggest weekday.
  - **B2 · Sliding tiles with small charts:** the same three tiles, larger, each with its own small chart (the six months as a line, last month against this as two bars, the seven weekdays as bars); the third peeks in from the edge and the row slides.
  - **B3 · Bento:** this month wide on top, with the six months as a small line; the category and the weekday side by side under it.
  - **B4 · Story rings:** one plain card with three round gradient rings, each with its icon and its figure under it.

## Review round 48: money you owe, as Dues (19 Dec 2026)

Phase 11, part 3 (proposal revision 3.7). Lending covers money you gave; this adds money you were given. The use cases were agreed with the owner before drawing (19 Dec 2026):

- **Owing and lending are different,** so owing does not go inside Lending. The Money tab's second segment gets one new name covering both: **Dues** (DU1), with the same screen named **Settlements** (DU1b) to compare. **The owner chose Dues and approved the round (19 Dec 2026)**; DU1b stays on the canvas, not chosen.
- **One amount per person** (owner, 19 Dec 2026): what was lent and what was borrowed offset each other. Lent Arun ₹2,400 and borrowed ₹6,400 from him: the list shows "You owe Arun ₹4,000".
- **Nothing on Today** for money you owe (owner, 19 Dec 2026).
- **No extras:** no statement to share, no "they let it go" and no typing it on the capture line (owner, 19 Dec 2026).

The screens, group 22, both themes:

- **DU1 · Money, Dues:** one card with both totals, Owed to you in amber and You owe in pink, and two buttons, **Lend money** and **I borrowed**. The suggested repayment row stays. Then **Owe you** and **You owe**, each person once with the amount left and a line saying where it comes from; the round button is **Mark received** (green, arrow in) for someone who owes you and **Pay back** (pink, arrow out) for someone you owe. Settled people fold into one row at the end, as "All paid back" did.
- **DU1b · Settlements:** the same screen with the other name.
- **DU2 · A person:** the offset amount on top ("You owe ₹4,000", "Borrowed ₹6,400 · you lent ₹2,400"), **Pay back** and **Borrow more**; then one list of everything lent and borrowed, each with how much is paid back. A tap on one opens its edit sheet (L2b for money lent, DU3 for money borrowed). No separate history: it repeated the list (owner, 19 Dec 2026).
- **DU3 · I borrowed:** the Lend money sheet turned round: from whom, amount, the account it came into or Cash, the date and what for. Under the amount, what you will owe after it, the offset included.
- **DU4 · Pay back:** the Mark received sheet turned round: to whom (with what you owe), amount, the account it was paid from or Cash, the date and a note.
- **DU5 · Review Inbox:** money in from a person gets a new first answer, **I borrowed it**, beside Yes, money back and Not lending. A UPI payment to someone you owe asks "Is this paying him back?" first: **Paying back**, It’s an expense, or I lent it. The picked answer is pink when it is about borrowing (I borrowed it, Paying back) and amber when it is about lending (Yes, money back, I lent it), as the third card shows (owner, 19 Dec 2026).

What the drawings decide, for the owner to check:

1. **The colour for "you owe" is pink,** not red: red stays for overdue and delete. Amber stays for money owed to you.
2. **Paying back the offset amount settles both sides.** Paying Arun ₹4,000 closes the ₹6,400 borrowed and the ₹2,400 lent.
3. **Borrowing and paying back are never spending or income,** as lending is: no expense, no category, and Money's spending and the trends stay the same.
4. **Write off stays for money you lent only;** a debt you owe is closed by paying it back.

## Phase 11, part 2: spending trends (19 Dec 2026)

Built from round 46 (5d, and 5e as story cards). What differs from the drawings, or was settled while building:

- **The row on Money** shows under the Ocean card whatever period is picked, as it is always about this month. It is hidden while nothing was ever spent.
- **Only days Loopd was recording are compared.** Months before the first expense ever saved are left off the line. Last month is compared, in the row and the categories card, only when it was recorded from its first day; until then the row shows "December so far ₹…", and the categories card is **This month so far**, with no changes and a line saying from when they start ("From 1 January, each category is set against the same days of the month before"). The average month counts only months recorded from their first day, and is hidden until there is one.
- **The same day:** today is set against the same day of last month, or its last day when it is shorter (31 March against 28 February).
- **This month so far** counts up to today; an expense dated later this month waits for its day.
- **Weekdays:** an average day of the 8 weeks before today, so each weekday counts 8 times and today waits until it is over. In the first weeks it starts at the first expense and says "An average day since 28 October". Averages are whole rupees.
- **Categories** are listed by what was spent this month, most first; one spent only last month comes last with ₹0. The heading says what went up the most and what went down the most; only one of them when the other did not happen.
- **Nothing spent yet:** the page says so in one line instead of the cards.
- **The trends card (round 47, B4):** the first ring is this month against last ("▲ ₹2,920 · than by 15 Oct"), or this month so far ("₹9,140 · Nov so far") while there is nothing to compare with. The middle ring shows the category that went up the most, else down the most, with its own icon; with nothing to compare with yet, the biggest category so far. The last ring is the biggest weekday. A screen reader hears the three as one line.

## Phase 11, part 1: a ticket from its PDF (19 Dec 2026)

Built from round 45 (T10 to T12). What differs from the drawings, or was settled while building:

- **Where the PDF is read:** a PDF shared into Loopd as a Ticket, or attached in Add trip while it is a ticket (not a planned trip). Opening or changing a saved ticket does not read its PDF again. A photo is only attached, as before.
- **The file row** keeps its words, "Ticket PDF · 2 pages", rather than naming who issued it.
- **The notes' marks** are a tick (T11) and an exclamation mark (T12) drawn as icons.
- **T12 keeps the title Add trip**, as the form is empty; T10 and T11 say Check this ticket. A PDF's sheet hides "I have a ticket / Planned, no ticket yet": a ticket's PDF is a ticket.
- **A bus's departure** is when the passenger is picked up, where the PDF says it (SETC and TNSTC's pickup time), else the bus's start.
- **The bus form** has Operator and Boarding point under Seat and PNR, also when checking a ticket from an SMS. The ticket page shows the boarding point under the ticket, as a train shows where boarding is allowed from. A typed berth is saved in capitals.
- **A waitlisted or RAC ticket** fills what the PDF gives: a waitlist has no coach or seat yet. Its status is not kept, as with the SMS.
- **An SETC ticket** waits for the travel-day SMS like TNSTC's: the owner's travel-day SMS comes from SETC's sender.
- **Android's text differs from the Mac's** (owner's phone test, 19 Dec 2026): an IRCTC slip can say "Booked From" and "CNF /S7/42/MIDDLE", and an SETC place breaks after its hyphen onto the next line. All three are read now; every ticket PDF on the owner's phone was checked through Android's own reader.
- **Saved tickets from SMS** had the seat number in Berth. The database update (version 28) moves a number-only train berth to Seat no., and the SMS reader now fills Seat no. with the number and Berth with LB, MB, UB, SL or SU.

## Review round 45: a ticket from its PDF (19 Dec 2026)

Phase 11, part 1 (proposal revision 3.6). The owner's real IRCTC, SETC, AbhiBus and redBus PDFs were read on the Mac with PDFium, the engine Android uses: all four hold real text with labels, so Android 15's own PDF reader (`PdfRenderer`, page text since API 35) can read them on the phone with no library and no network. Photos wait (owner, 19 Dec 2026). The PDFs stay in `private-sms/`; the drawings use made-up details only.

One new mode of the trip sheet (`TripSheet.dc.html`, `mode="pdf"`, with `pdf` set to `read`, `saved` or `unread`), three boards in group 11b, both themes:

- **T10 · Read:** a ticket PDF shared into Loopd (Ticket, V9) or attached in Add trip opens **Check this ticket**, "From the ticket PDF · nothing is saved until you tap Save", like a ticket from an SMS (T5). From, to, date, departure and arrival time, and the details (train number, class, coach, berth, PNR; a bus's seat and PNR) are filled in, with "Filled in from the PDF". Stations are codes for a train, as from the SMS. The arrival time is new on the drawing; the app already has it. The PDF is attached.
- **T11 · Already saved:** when a ticket with the same PNR is saved (usually from its SMS), a blue note says so and the button becomes **Add the PDF to this ticket**: it attaches the PDF and fills only what the saved ticket was missing, rather than saving a second ticket.
- **T12 · Couldn’t read:** a scanned PDF has no text. An orange note says so; the form is empty as today, with the PDF attached, and Save waits for from, to, date and time.
- **A bus's operator and boarding point** (owner, 19 Dec 2026): every bus PDF has them (the corporation for SETC and TNSTC, the travels' name for AbhiBus and redBus), so they are filled in and shown with the ticket's details, two new fields of the bus form.
- **A train's berth and seat** (owner, 19 Dec 2026): the berth is LB, MB, UB, SL or SU, and the seat no. is the number. "S7/80/UPPER" is coach S7, seat 80, berth UB. The drawing had the number as the berth; fixed. The app's reader puts the number in Seat no. and the berth's letters in Berth.

**Approved by the owner on 19 Dec 2026**, with the operator and boarding point shown and the berth fixed.

## Phase 10, part 3: text tools and examples (19 Dec 2026)

Built from screens 12b and 12d (`Capture.dc.html`, round 43) on the sheet as round 44. The tools are fixed rules in `packages/command_parser` (`tools.dart`); nothing is sent anywhere. Built differently from the mockups, or not drawn there:

- **A tool is the whole line:** "sort lines", "remove repeats" (or "remove duplicates"), "numbered list", "bullets", "tidy spacing", "upper case", "lower case", "title case", "pull amounts", "pull dates", "pull phone numbers" and "count words", each with a few other names. "sort out the bills" is not a tool.
- **The copied text is read only when a tool is typed,** then kept while the sheet is open, and read again when Loopd comes back to the front, so copying something after "Nothing is copied" works without closing the sheet.
- **Every tool tidies first:** spaces are collapsed and empty lines are left out, so "Copied · N lines" counts the lines with words on them.
- **The notes under the result:** "N repeated lines taken out." (or "No line was repeated."), "N amounts · total ₹X", and "None found in the copied text." when nothing is pulled out, with no button.
- **Copy result** copies the whole result, shows "Result copied" and closes the sheet. A long result shows its first 30 lines and "and N more".
- **Count words** counts the copied text as it is: words, lines with words, and every character.
- **The examples (12b)** are tappable chips in their module's colour; "who owes me" is lending yellow, as its answer is (part 2), not the travel colour drawn.

## Phase 10: the day and who was paid (19 Dec 2026)

After trying the line, the owner asked for "spent 305 on Swiggy on 24th November to Swiggy" to be read fully (19 Dec 2026). A payment now reads:

- **The day after "on":** "24th November", "24 nov", "nov 24", "24/11", "24-11-26", "24/11/2026", "yesterday", "monday" or "2 days ago". It is never a day still to come, so 24 Nov typed in December 2026 is 24 Nov 2026, and typed on 17 Nov 2026 it is 24 Nov 2025. It shows as a **Date** chip, and Add expense opens on that day at the time it opened.
- **Who was paid after "to":** the words up to the next "on", "from", "via" and the like, as typed. It shows as a **To** chip and fills who was paid in Add expense.
- **The account** is still found by its nickname, bank or last digits, with or without "from".
- **The category**, in order: the one used last time for who was paid, else its everyday words ("Swiggy" is Food); else a shop named before anywhere in the line; else a category's name typed ("food"); else everyday words in the rest of the line ("lunch", "tea"). Nothing found leaves it for the form.

## Phase 10: the + sheet as round 44 (19 Dec 2026)

Built from round 44's A with B's line (`CaptureSheetNew.dc.html`). Built differently from the drawing, or not drawn there:

- **Paste's hint is "Bank message"**, not "A bank message", so it stays on one line and the six tiles are the same height.
- **The button inside the line** says a few words: "Add ₹250", "Lend ₹600", "Received ₹2,000", "Add task" or "Save note". A screen reader still hears the whole label, such as "Add expense · ₹250". With nothing to open (an empty line, a question, money back from someone who owes nothing) it is a grey arrow that does nothing.
- **No Clear button,** as drawn: the keyboard's delete empties the line.
- **A summary's rows** sit on a raised card, now that the answer is no longer inside a box. A long answer makes the sheet scroll, and the line stays at its bottom.
- **The keyboard** pushes the whole sheet up, so the line stays just above it.

## Phase 10, part 2: answers and summaries (18 Dec 2026)

Built from screens 12 and 12c (`Capture.dc.html` and `CaptureSummary.dc.html`, round 43). Questions are worked out on the phone from the owner's data by fixed rules; nothing is saved and no button shows. Built differently from the mockups, or not drawn there:

- **Each answer takes its module's colour:** lending yellow, trips and the week ahead violet-blue, spending and the month green, tasks blue, Screen time its own colour. The mockup draws every question in the travel colour.
- **More questions than drawn**, all from proposal section 10: one friend ("what does Arun owe"), spending on a category, account or method over today, yesterday, this or last week, this or last month, a named month or this year, tasks today (overdue first) and screen time today. A month without a year is the last one, this month included.
- **The Ask section is removed** (owner, 19 Dec 2026, after trying it): the sheet ends with Paste a bank message, and a question is typed in the line. A new design for the sheet without it is drawn in round 44, for approval before it is built.
- **The week ahead** lists open tasks, tickets and card bills still to pay from today to six days on, by day and time; a summary shows at most six rows, and the small line counts them all.
- **The month so far** lists the three largest categories and Everything else; with four categories or fewer, each is listed by name.
- **A task comes first:** "task check screen time" is a task, not a question. A line with an amount ("spent 300 this month") is an expense, never a question.
- **Then:** the examples (12b) and the text tools came in part 3.

## Phase 10, part 1: the capture line (18 Dec 2026)

Built from screens 12 and 12e (`Capture.dc.html`, round 43). The rules are `packages/command_parser`, plain Dart with a fixture file of phrases. Built differently from the mockups, or not drawn there:

- **Every button opens its form filled in:** Add expense (3), Lend money or Mark received (L2, L3), New task (9c) and New note (8b). Nothing is saved from the line; the form's Save does that, with its usual toast and Undo.
- **The expense form:** a shop named in an earlier payment goes into who was paid. The rest of the line, such as "Lunch", goes into the note. Nothing typed for the account means the default account or card, as the form already does.
- **Chips take the method's colour:** Paid with and From are violet for a card and sky blue for Cash, as drawn for a card; the button stays green. Cash has no From chip.
- **A loan's chips** add For ("for bike repair") and From (a bank or Cash) when the line says them.
- **Money back** goes into the account the line names, or the default account, or Cash when there is no bank account. Mark received never asks for more than the friend owes.
- **Tasks:** the time chip is 24-hour ("18:00"), as everywhere in Tasks, not "6 pm". A typed time turns on the default reminder, as picking a time does. A time already past today is tomorrow's.
- **Not yet:** a question ("who owes me") or a line not understood shows the hint, with no button, until parts 2 and 3 bring the answers (12c) and the examples (12b). The Ask rows still say answers come in Phase 10.
- **Clear:** the × in the line empties it, as drawn.

## Phase 9, part 4: Today's Screen time card (12 Dec 2026)

Built from the Screen time card on Today (screen 1, `Main.dc.html`). Built differently from the mockup, or not drawn there:

- **Where it sits:** after Tasks and before Lent to friends (the Phase 9 plan); the mockup draws it after Spending, with Lent to friends before Spending.
- **Real app icons and names**, as on Screen time; an app with no icon shows its letter on a grey tile, not the mockup's coloured tiles.
- **Shown only when it has something to say:** on Android, with usage access on, once an app was used for a minute today. It is not something that needs attention, so All clear can show below it.
- **A screen reader** hears it as one button: "Screen time today, 3 h 12 m. YouTube 57 m, WhatsApp 46 m, Instagram 30 m".

## Phase 9, part 3: a day picked (12 Dec 2026)

Built from round 35 (W5 and the changes to screen 11). Built differently from the mockups, or not drawn there:

- **A screen reader** hears each bar as a button, such as "Wednesday 9 Dec, 4 h 50 m", marked selected when picked. A dashed day is read as "Sunday 6 Dec, no figures yet" and is not a button.
- **"Average 3 h 47 m / day"** moves under "Last 7 days" onto a second line when the text is large, rather than running off the card.
- **Picking a day while This week is showing** switches Most used back to the day, with that day's apps (owner, 12 Dec 2026, after trying part 3). The drawing on the canvas does the same.
- **The pick lasts** while Screen time stays open, also when Loopd comes back to the screen. If the picked day leaves the seven days at midnight, today shows.

## Phase 9, part 1: Screen time (12 Dec 2026)

Built from screen 11 (`Wellbeing.dc.html`) and round 34 (W1 to W4), with the figures read from Android's usage events (ADR 0020). Built differently from the mockups, or not drawn there:

- **Real app icons and names** from the phone, where the mockups draw letters (owner, 12 Dec 2026). An app Android no longer knows shows its letter and the last part of its package name.
- **Every app used for a minute or more** is listed, most used first; the mockup shows five. With none yet: "No app was used for a minute yet."
- **Closing W1 or W2 without usage access goes back** to where Screen time was opened from. Nothing else is drawn for a Screen time without access.
- **More's tile** says today's total ("3 h 12 m today", screen 10), or "Tap to set up" while usage access is off. It opens Screen time over the tabs, as Today's hourglass does; Back returns to where it was opened. On iOS both are hidden (proposal section 9).
- **The line under the seven days:** "9% less than last week. Heaviest day: Wednesday." once Android has 14 days; with 7 to 13 days, the heaviest day and "The comparison with last week starts once Loopd has two weeks."; with fewer, W3's "3 days so far. …"; with none, "No figures yet. They fill in as you use your phone." The comparison is the last seven days against the seven before them, cut at the same time of day, so a morning is not compared with a whole day.
- **Saved days (part 2):** each finished day is saved once, so the figures last longer than Android keeps them. Nothing on screen changed for this.

## Phase 8, part 4: the weekly automatic backup (12 Dec 2026)

Built on Backup & restore (10f), with these changes:

- **The weekly row** says "Once a week, while the phone is charging" (round 33). Its switch is **off until turned on**; the mockup draws it on.
- **A weekly run that fails** is said in the page's red error box, the one Back up now uses: "The weekly backup didn’t finish." and the reason, such as "The backup folder is full. Free some space there, then back up again." It goes once a backup succeeds, the folder is changed, or the switch is turned. Nothing else on the page changes while a weekly run works in the background.

## Phase 8, part 3: sharing into the Vault, Share and expiry reminders (11 Dec 2026)

Built from screens V7 to V10 (`VaultDoc.dc.html`, `VaultExport.dc.html`, `ShareFile.dc.html`, `VaultExpiry.dc.html`), round 33. Built differently from the mockups, or not drawn there:

- **Other in place of Travel (owner, 11 Dec 2026):** the Vault's seven default categories are now Identity, Finance, Insurance, Vehicle, Medical, Education and **Other**, last, with a dots icon, as Misc has among expense categories. Tickets live in the Travel tab, and a passport in Identity, so a Travel category was not needed. On a phone that had Travel, its documents move to Other, in Travel's colour, and Travel goes; an older backup is changed the same way when it is restored. The plane leaves the Vault's icon choices (10e) and the dots take its place. 10b, V2, V3 and 10e still draw Travel.

- **Share in place of Export a copy (owner, 11 Dec 2026):** a document's page (V7) has **Share** where Export a copy was drawn. It opens Android's share sheet with a readable copy, named after the document ("Passport.pdf"), for the app you pick, such as WhatsApp or Gmail. The first time, it asks V8's question for sharing, "Share a readable copy?", with **Share** and Cancel; Cancel asks again next time. A photo is shared as it came: JPEG, PNG, WebP or HEIC. Loopd keeps that one copy in its private cache, which only the app you picked may read, until the next share or the next start. Export, which saved a copy to a folder you chose, is not built.

- **V9 is Save to Loopd's sheet in its file mode,** the same sheet as 8c (one widget with a mode). The file card shows the file's own name when Android gives one, or "Shared PDF" or "Shared photo", and its pages and size. Closed as it is, nothing is saved, and the encrypted file is deleted at the next start.
- **Document** opens Add a document (V5) over the page you were on, with the file attached and its own name in the Name box ("e-ticket-24-dec.pdf" becomes "E ticket 24 dec"). It does not ask for the Vault lock, because it shows only the file you just shared; opening the Vault afterwards still does.
- **The expiry reminder (V10):** the title counts the days when it comes: "expires in 31 days", or fewer for a date set within a month ("in 8 days", "tomorrow", "today"). It stays until it is tapped or swiped, and goes when the document expires, is deleted, or loses its expiry date. A new expiry date starts again. Its own notification channel, "Vault documents", can be turned off apart from the others.

## Review round 5: category sheets, theme switch, capture sheet (16 Nov 2026)

| Feedback | Change |
| --- | --- |
| Sheet for Expense categories | 10c: a sheet listing all categories with icon, colour and this month's spend, and a "New category" button |
| New category sheets | 10d (expense) and 10e (Vault) share one component, `CategorySheet.dc.html`: a live preview, name, eight colours and an icon grid. Expense uses bright colours and money icons; Vault uses deep colours and document icons |
| Dark theme switch too light | The switch is dark purple when on |
| Capture sheet looked clumsy | Rebuilt around one input. As you type, it shows what it understood as labelled chips (amount, category, paid with, from), and one coloured button to save. Questions ("who owes me") show the answer in place. Below: five round shortcuts and three ready questions |

**Implementation note:** the capture sheet's chips show the offline assistant's rules at work, so it is never presented as AI. It is plain pattern matching on amounts, keywords and account names (plan section 10).

## Review round 6: settings screens (16 Nov 2026)

| Feedback | Change |
| --- | --- |
| Dark theme switch too dark | Now a medium purple, between the first and second tries |
| Screen for Backup & restore (label renamed by the owner) | 10f: a status card with a working "Back up now" (progress, then "Backed up just now"), where backups are saved, weekly automatic backup switch, passphrase, a size breakdown of what is inside, Restore and a passphrase warning |
| Screen for Task reminders | 10g: master switch, default reminder lead, snooze length, morning summary, quiet hours, and a live preview of how a reminder will look |
| Screen for Export logs | 10h: a privacy note, time range, which parts to include with line counts, a redacted preview and an Export button with the file size |

All three are one component, `SettingsPage.dc.html`, with a `page` of `backup`, `tasks` or `logs`. In More, tapping the Task reminders label opens its screen while the switch still turns reminders on or off.

**10h as built (30 Dec 2026, Phase 14, part 4):** a sheet, like Backup & restore and Task reminders. These wordings changed, in the drawing too: "SMS detection" is "SMS and bank emails", because Gmail was added later; "App errors" is "App and errors", because it also holds when Loopd and its database opened; and the note says the private details "are never in it", because they are not written in the first place. The button is "Share logs" and opens Android's share sheet with the text file, in place of a save screen (owner, 30 Dec 2026: the file is for finding a problem, not for the owner to keep). With nothing logged, the preview says "Nothing was logged in this time." and the button is off.

Decisions that change the plan, to be folded into the proposal:

- **A credit card paid through UPI is a Credit Card expense.** The method is where the money comes from. The card shows "paid by UPI QR". The SMS rule checks for a card before UPI markers.
- **Sender headers are matched on the six-letter bank code** (for example `YESBNK`), ignoring the two-letter prefix, which only names the telecom route. The same bank arriving under several prefixes is one sender.
- **A UPI payment to a person asks "Lent" or "Expense"** on its card.
- **Lending has no due dates by default.** Today shows the amount still out and repayments so far.
- **Card bill payments arrive as two messages** (a bank debit and a card credit for the same amount). They pair into one settlement, as section 5 already plans.

## Update after the owner's answers (16 Nov 2026)

> **Replaced in part:** the Cash in hand, Update cash and ATM rows below are history. Since round 10 (spend only, 23 Nov 2026) Loopd keeps no Cash in hand.

Not a review round: these changes come from the owner's answers to the open points in the plan. Only small parts of existing screens changed.

| Answer | Change |
| --- | --- |
| Track cash | Add expense has a third method, **Cash** (3c). Choosing it replaces the account list with Cash in hand, showing the balance and what is left after this expense |
| Show cash in hand | Accounts and cards (4) opens with a Cash in hand card: balance, the last ATM withdrawal and an Update cash button. Today's Spending card splits into UPI, Credit Card and Cash, with a Cash in hand row that opens Accounts |
| Cash from the ATM | The Review Inbox (2) has an ATM withdrawal card with a Cash chip and "Moves to Cash in hand". Looks Good moves the money; it is not spending. Today's badge reads 5 New |
| Travel times follow the trip | Ticket details (6b, 6c) show the four stages at 24 hours, 12 hours, 3 hours and 15 minutes before departure. The "Travel reminder times" row is removed from More |
| Task times are the owner's choice | Task reminders (10g) has a "Daily summary at" choice (07:00, 08:00, 09:00, 21:00). Quiet hours now say they apply to tasks only; travel and payment alerts still come |

The owner's own edit on the canvas, kept in this folder: the Capture sheet shortcut "Loan" is now "Lent", and the shortcut labels use a regular weight.

## Built as design tokens (Phase 1, 17 Nov 2026)

The colours in the mockups are now `lib/design_system/loopd_colors.dart`, read in code as `context.colors`. Where mockups disagreed slightly, the code follows the majority:

- Soft tints use the opacity most mockups share; the capture sheet's slightly stronger tints are not kept.
- Vault is blue: `#7C9BFF` as an accent on dark, `#3B5BDB` for solid tiles and in light. The slate in the Lending mockup is not used.

A test checks that every text colour has at least 4.5 to 1 contrast on every surface, in both themes.


## Component review (Phase 1, 17 Nov 2026)

The owner checked the component gallery on the phone. Changes from the mockups:

| Feedback | Change |
| --- | --- |
| The review stack did not read as three cards | Each waiting card now shows a clear 10 px edge below the one in front: up to two edges, each narrower, and the back one slightly faded. Tapping the edges (a 44 px area kept clear of the card's buttons) opens the Review Inbox |
| Button text a little large | Button labels are 14 px Bold (the mockups had 15 px) |
| "Back up now" | Has a cloud-upload icon before the label |
| How a disabled button should look | Three looks were compared on the phone: a soft tint, an outline, and the whole button faded. The owner chose **faded**: a disabled button keeps its own colours at 40% opacity |
| The sheet showed two handles | One handle (a gallery bug, fixed in the sheet component) |

## Phase 1 screens (17 Nov 2026)

Built from the mockups, with these additions for a phase where no features exist yet:

- **Today's empty state:** an "All clear" card, which is not in the mockups. Today hides every card that has nothing to say, so with no data it would otherwise be blank.
- **More:** each row shows which phase builds it ("Phase 2", or "Later" for App lock, which the plan does not place yet). Switches for features not built yet (SMS detection, Task reminders) are faded and cannot be turned on. The Dark theme switch works. The tiles show their phase instead of counts.
- **Capture sheet:** the input, the five shortcuts and the three questions are in place. Shortcuts and questions say which phase builds them. Typed text is not understood until the offline assistant (Phase 10).
- **Icons:** Material icons stand in for the mockups' line icons, except the tab bar, which is drawn from the mockup paths.


## Changed 8 Dec 2026 (owner): default categories

- **Fun is now Movies**, with the film icon. On a phone that already has Fun, it is renamed on the next start and its star becomes the film, unless the owner's own category already has the film or the name Movies.
- **Two new defaults: Insurance** (a shield with a tick, soft blue) **and Investments** (a rising chart, mint green), placed after Subscriptions and before Misc. So there are fourteen defaults. On a phone that already has categories they join after the rest. One whose colour the owner already uses takes the first free colour. Neither is added while the owner has a category of the same name, or when all twenty-five colours are in use.
- **A default category keeps its name.** Edit category shows the name greyed out and read-only, with the note "A default category keeps its name. You can change its colour and icon." Only categories the owner added can be renamed. A default renamed before this change gets its own name back on the next start. The list's line now reads "Tap one to change its colour or icon. You can rename the ones you added."
- **Misc is always last** (owner, 8 Dec 2026): in the list, in the expense form and in Move to. A category the owner adds goes just before it, and the list's most-spent-first order never moves Misc up.
- The shield and the chart are new icons drawn in the same style. There are now twenty-seven icons for twenty-five colours, so a category always has a choice of icon. There are still at most twenty-five categories.
- The canvas mockup (`CategorySheet.dc.html`) still shows the first twelve icons; only its list line was changed. This note is the reference.

## Changed 9 Dec 2026 (owner): TNSTC bus tickets

Asked for by the owner after a pasted TNSTC booking SMS was not read as a bus ticket. Built in `fix/bus-ticket-sms`, for the owner's approval. Made-up PNRs, seats and phone numbers only.

- **The bus form (T1 bus, T5):** **Operator** and **Route** are no longer asked: the route, bus number and conductor's phone come in TNSTC's journey-day SMS, 12 or 6 hours before the bus leaves. **Ticket ref** is now **PNR**. A bus asks only for the seat and the PNR. A route or operator saved before stays. `TripSheet.dc.html` is changed to match.
- **The booking SMS:** TNSTC's booking message ("PNR NO.", the places, Journey Date, Time, Seat No. and Class) is read, by SMS or pasted. It waits in the Review Inbox's Tickets section (T4) with its places, day, time and seat, like a train ticket. Its card shows the seat, and "pasted" when it was pasted.
- **The PNR joins them:** when the journey-day SMS comes, its conductor's phone, bus number, route and platform are added to the saved ticket with the same PNR, as before; if the booking still waits in the Review Inbox, they are added to it instead of a second card.
- **Paste (S15):** a pasted ticket message shows its ticket card, with **Add to Review Inbox** in the Travel colour (new Tweaks mode `ticket` in `PasteSms.dc.html`). A pasted journey-day message for a saved ticket says which ticket it adds to, and its button reads **Add to my ticket**. One already read says Already in Loopd; one for a day already over says "This journey is over" and adds nothing.
- **The pass (6c):** a bus with no operator still waits for the journey-day SMS when its PNR looks like TNSTC's (a letter and digits).

## Review round 44: the + sheet without Ask (19 Dec 2026)

**Approved (owner, 19 Dec 2026): A, with B's line at the bottom.** The six tiles stay on top, and the line moves to the bottom of the sheet as in B, with its button inside it ("Add ₹250 →"); what was understood (the chips, or a question's answer) shows just above the line. The owner took the box at the top out on the canvas, which C also used, so C now shows only its button when an expense is typed.

Earlier: after trying Phase 10, part 2, the owner took out the Ask section (the three ready questions with a preview) and asked for a different look for the sheet (owner, 19 Dec 2026). A question is still typed in the line and answered there (12, 12c). `CaptureSheetNew.dc.html` draws three layouts, with a `line` tweak (empty, or an expense typed) and both themes, in group 2 under the capture boards. Every layout keeps the same parts: the line, its chips or answer, the button, the five shortcuts and Paste a bank message. Made-up amounts and names only.

- **A · Tiles:** the line on top, then six tiles in two columns, each in its module's colour with what it is for: Expense (UPI, card, cash), Lent, Trip, Note, Task, and Paste (a bank message). The sheet is about half the screen.
- **B · Line at the bottom:** the shortcuts on top as coloured pills, Paste a bank message as the sixth, then the line at the bottom, near the thumb, with its button inside it ("Add ₹250 →"); the chips show just above it.
- **C · Compact:** the line, then one row of six round buttons with short names. The sheet is short and most of Today stays in view.

## Review round 43: the offline assistant's missing screens (18 Dec 2026)

**Approved (owner, 18 Dec 2026):** text tools work on the copied text, in the sand colour, and Mark received goes into the default account, which the form lets you change.

Drawn before Phase 10 is built, as in Phase 9. Screen 12 already showed the chips, the button and the three Ask answers; these four states were not drawn. They are one component, `Capture.dc.html`, with a `state` of `unknown`, `summary`, `tool` or `repay` (12b to 12e, at the end of group 2). Each is 980 px tall, because the sheet scrolls in the app. Made-up names, amounts and digits only.

- **12b · A line it doesn't understand:** "Not sure what that is", then eight examples in their module's colour. Tapping one fills the line. It shows once the line has a second word, so a half-typed first word still shows the hint. A question it can't answer shows the same examples instead of "Not sure yet".
- **12c · A summary:** typing "week ahead" shows the week's tasks, trips and card bills as rows, each with its module's dot. "month so far" shows the month's total and its top categories, and "lending by person" shows each friend's balance. These are fixed templates filled from your data, not written text.
- **12d · A text tool:** it works on the text you copied in another app. A one-line box can't take several pasted lines. Type the tool's name: sort lines, remove repeats, numbered list, bullets, tidy spacing, upper, lower or title case, pull amounts, dates or phone numbers. The card shows the result, and the sand button says **Copy result**. "count words" answers in place, with no button. If nothing is copied, it says so and shows no button (Tweaks: nothing copied). Android shows its own small notice when Loopd reads what was copied.
- **12e · A friend pays back:** "Arun paid 2000" shows Friend, Amount and Into (your default account), what Arun still owes after this, and the amber **Mark received · ₹2,000**, the words Lending already uses. The oldest loan is paid first. Paying more than is owed marks only what is owed. A name with nothing owed says so and suggests "lent … to …".
- **Confirming:** every button opens the form that already exists, filled in: Add expense (3), the Lent or Mark received sheet, New task (9c) or New note (8b). Nothing is saved from the line itself, so those forms are not drawn again.

## Review round 42: the spending card without a chip (13 Dec 2026)

**Chosen (owner, 13 Dec 2026): R · Ocean, built.** The card for all spending on Today and Money (and Show all, which shares it) is `LoopdOceanCard` (`lib/design_system/components/loopd_ocean_card.dart`): teal into blue, three soft waves rolling along the bottom (still with reduced motion), no chip or waves, the same in both themes. Today: the month so far and how many expenses top left, Today's amount as a pill top right, the total, and UPI, Card and Cash as pills on one line. Money: the period ("Spent in November") on top, the total and the pills. One account's card on Money's sheet (a tap on a card under Spent from) is the card from Accounts and cards (`WalletCard`), with what it spent in the period bottom right and the period under it; a bank account shows the amount in place of UPI (owner, 13 Dec 2026). This replaces the graphite card with the chip and waves (rounds 24 and 26), and `LoopdMetalCard` is gone.

Earlier: The owner kept M from round 41, without the chip and waves, and asked for other styles beside it to choose from, all without them. `SpendingCardNoChip.dc.html` in group 20, next to round 41's board. Made-up amounts.

- **M · Indigo aurora, no chip (the owner's pick so far):** as in round 41, with a slightly bigger amount.
- **R · Ocean:** teal into blue, three soft waves rolling along the bottom, the methods as pills.
- **S · Two parts:** orange into rose into purple with the amount, and a frosted band along the bottom with the methods as three columns.
- **U · Berry with a big ₹:** deep pink into rose, a large faint ₹ behind the amount.
- **V · Your month in colour:** diagonal stripes in UPI green, Card violet and Cash blue, each as wide as its share of the month.

## Review round 41: the spending card in colour (13 Dec 2026)

**M chosen, without the chip and waves (owner, 13 Dec 2026); compared again in round 42.** The owner turned down all three dark cards of round 40: "no need to be in black try diffrent". `SpendingCardColour.dc.html` in group 20 has four colourful ones; the card looks the same in both themes, and Money uses it with the period's total and no Today pill. Made-up amounts.

- **M · Indigo aurora (recommended):** indigo into violet with teal and pink light drifting through it and a fine grain; the chip just left of the waves, as on every card; one thin UPI, Card and Cash bar with the amounts under it.
- **N · Pearl:** a pale iridescent pearl that shifts colour slowly, with dark text; chip and waves; the methods as three pills.
- **O · Emerald and gold:** Money's green, deep, with two thin gold lines, a gold amount and gold waves beside the chip.
- **Q · Sunrise, no chip:** orange into pink into violet, a bigger amount, and the methods as three tiles.

## Review round 40: the dark card, the toast and marking a bill as paid (13 Dec 2026)

**Chosen (owner, 13 Dec 2026): P3 and T1, built. J, K and L turned down** ("no need to be in black"), redrawn in round 41. Three boards in group 19, each with three options; made-up amounts.

- **Built, P3:** the bill's ringed "Paid" tick is gone. The sleeve ends in two equal buttons, View expenses (outlined) and Mark as paid (green).
- **Built, T1:** the toast is frosted glass at the top, as before, with a disc by kind (green tick for saved or done, red cross for deleted or removed, orange "!" when something went wrong, blue "i" for news), the message in bold, the part after " · " as a quieter detail line, Undo as a pill, and a line along the bottom that runs out with the time left. Swipe it up or tap it to dismiss it.

- **`DarkCardOptions.dc.html`, the dark card on Today and Money:** J · brushed metal, with the chip just left of the waves as on every card and one thin UPI, Card and Cash bar (recommended); K · aurora glass with no chip, the methods as three glass tiles; L · titanium with the chip and waves top left and a ring of each method's share.
- **`ToastOptions.dc.html`, the toast:** T1 · frosted glass from the top, a coloured disc, a detail line, Undo as a pill and a line that drains with the time left (recommended); T2 · a black island growing from under the camera; T3 · a card with a colour edge. The board also plays T1 at the bottom for comparison. Recommended place: the top, as now (owner, 18 Nov 2026), clear of the tab bar, the + button and the sheets' Save buttons.
- **`BillPaidOptions.dc.html`, Today's bill:** the green ringed tick at the top right read as "already paid". P1 · an outlined "I've paid this" button with an empty circle beside View expenses (recommended); P2 · a dashed empty circle with "Not paid"; P3 · View expenses and Mark as paid as two equal buttons. In every option the green tick shows only once it is done, with Undo.

Also changed on the owner's word (13 Dec 2026), built: each expense in Money's lists shows its category and time under it ("Food · 9:12 am"), with the dot's colour for how it was paid; the method and account names are gone.

## Review round 39: a credit card's optional due date (13 Dec 2026)

**Approved by the owner (13 Dec 2026) and built.** Asked by the owner (13 Dec 2026): a card's bill was shown as overdue the day after its billing date, while the bank gives until its own due date, 18 days later. This changes the decision of 9 Dec 2026 ("Billing date, not due date", below) for cards that have a due date. One new board, `CardDueDate.dc.html`. Made-up card, dates and amounts.

- **D1 · A Due date row** in the card's details, under Billing date: optional, "Not set" until it is set.
- **D2 · The Due date sheet:** how many days after the billing date the bill is due, with − and +, the next bill's due date shown, Clear and Save. Banks set it this way, so it stays right in February. A first drawing also offered "Day of the month"; the owner found it confusing and it was taken out (13 Dec 2026).
- **D3 · The bill on Today:** between the billing date and the due date the badge says "Due 5 Jan" and the bill is not overdue; after the due date, unpaid, it is overdue.
- **The card's new face (owner, 13 Dec 2026), built:** wherever a credit card is drawn with its chip and tap-to-pay waves (Today's bill card, the wallet in Accounts and cards, the card's details), the name and bank stay top left, the bill's days move from bottom right to top right, the amount moves to bottom right with the due date under it, and the last four digits stay bottom left. The chip moves from beside the name to just left of the tap-to-pay waves (owner, 13 Dec 2026), and the waves move up, clear of the amount. Cash follows the same layout; a bank account keeps its seal top right and UPI bottom right. Then, the same day (owner): a card's running bill shows its days in full, "17 Nov – 16 Dec", in place of "Since 17 Nov"; in the Cards stack each card behind shows only its top row (name, bank and days), with the chip and waves hidden, and the last card in full; a bank account shows its bank in bold on top and what it is for (Primary, Savings) under it. The chip and the tap-to-pay waves are one shared piece of the design system (`loopd_card_chip.dart`), the gold chip of Today's dark card, used on every card Loopd draws: the dark cards on Today and Money, the wallet, Today's bill, the Add card preview, the Accounts banner and the small cards beside a payment. The older boards (A1, B1 to B6) still draw the earlier face.
- **What changes:** overdue from the day after the due date; without one, from the day after the billing date, as now. The bill still covers the days up to the billing date. It comes on Today the day after the billing date and stays until paid. The 9:00 am reminder moves to the due date (11:30 am since 2 Jan 2027).

## Review round 38: pull down to check bank emails (13 Dec 2026)

**Option H chosen by the owner (13 Dec 2026) and built.** When nothing can be checked, the pull shows why instead ("Gmail isn’t connected" or "Gmail needs a new app password", with "Set it up in More › Bank emails"); when a mailbox can’t be read, the answer is an orange mark in place of the green tick. Asked by the owner (13 Dec 2026): bank emails are no longer checked each time Loopd comes back; the owner pulls Today down to check them, with a refresh that feels premium rather than a turning arrow. One new board, R1 (`PullRefresh.dc.html`), with three options, each playing the whole pull on a loop: pull, let go, the check, and the result. A light vibration tick says the pull went far enough. Made-up times and counts.

- **G · Colour ring (recommended):** a ring draws itself in the modules' colours as you pull, like the ring round the profile picture; it spins as a bright comet while the mail is read, then turns into a green tick.
- **H · Envelope scan:** an envelope grows as you pull; its flap opens and a beam of light scans it while the mail is read; then a green tick.
- **I · Orbit:** the six module colours swing out as you pull, orbit fast while the mail is read, then fold into a green tick.

Beside it, the words follow the pull: "Pull to check bank emails" with the last check's time, "Let go to check", "Reading bank emails…", then what was found ("2 new payments to confirm" or "No new bank emails").

## Review round 37: your picture on Today, redrawn (13 Dec 2026)

**Option F chosen by the owner (13 Dec 2026), and built without the ring round the picture (owner, 13 Dec 2026); the board still draws the ring.** None of round 36's options was chosen, and the owner asked for a new design. P1 (`TodayProfileOptions.dc.html`) now holds three new options in place of A to C, each with and without a picture. The picture sits in a thin ring in the modules' colours, like the loading light on Today. Drawn stand-in picture, made-up name.

- **D · In place of the waving hand:** "Hi", your picture the size of the words, then your name. With no picture, the hand stays.
- **E · A larger picture above the greeting:** your picture on its own line at the top, beside the Screen time and theme buttons, and the greeting under it. With no picture, the header is as now.
- **F · Beside a two-line greeting:** "Hi" with the hand in small type over your name in large type, your picture on the left. With no picture, the header is as now.

A tap on the picture opens the Profile sheet in each.

## Review round 36: your picture on Today (13 Dec 2026)

**None chosen (owner, 13 Dec 2026); redrawn as round 37.** Asked by the owner after trying the fixes before Phase 10: once a picture is set in More › Profile, Today should show it, with a design to approve first. One new board, P1 (`TodayProfileOptions.dc.html`), with three options, each drawn with and without a picture. The picture is a drawn stand-in and the name is made up.

- **A · Before the greeting (recommended):** the picture sits left of "Hi, Asha"; a tap opens the Profile sheet. With no picture, the header is as it is now.
- **B · At the right end:** after the Screen time and theme buttons; a tap opens the Profile sheet. With no picture, nothing is added.
- **C · In place of the theme button:** the theme is switched from More › Dark theme. With no picture, the initial shows there in a dashed circle, and a tap opens Profile to add one.

## Review round 35: Screen time, a day picked (12 Dec 2026)

**Approved by the owner and merged on 12 Dec 2026**, and built in Phase 9, part 3 ("Phase 9, part 3" above). Asked by the owner after trying Phase 9, parts 1 and 2 on the phone (12 Dec 2026): tapping a day's bar did nothing, the busiest day's time sat alone over its bar, "a day" was unclear, the hour numbers did not sit under their hours, and the unlocks should be at the top right. Changes to screen 11, and a new board, W5. Made-up apps and figures.

- **Tap a day's bar (W5):** the top card shows that day: its name ("Wednesday 9 Dec"), its total, its unlocks and its hours. Most used shows that day's apps; the switch's first choice reads the day ("Wed"), with "Wednesday 9 Dec" under the heading. This week stays Monday to today. Tap Today's bar, or the picked bar again, to go back to today. A dashed day (no figures) can't be picked. Leaving Screen time forgets the pick.
- **Only the picked day says its time** over its bar, in the bar's bright colour; the others are the soft colour with no label. It used to label today and the busiest day, so a busy Monday's "10h09" stood alone. The busiest day is still named in the line under the chart.
- **"Average 3 h 47 m / day"** at the top right of Last 7 days (it said "3 h 47 m a day"). W3: "Average 3 h 26 m / day · 3 days".
- **Unlocks at the top right** of the top card, on the same line as "Today", over the total.
- **Hour numbers under their own hours:** 00, 06, 12, 18 and 23 each sit centred under that hour's bar (they were spread evenly across the card).

## Review round 34: Screen time, Phase 9 (12 Dec 2026)

**Approved by the owner and merged on 12 Dec 2026**, and built in Phase 9, part 1 ("Phase 9, part 1" above). Drawn for Phase 9 before the code, from proposal section 9 ("Digital Wellbeing"). Made-up apps and figures. The owner kept screen 11 and Today's Screen time card as they are, and asked for this round (12 Dec 2026).

- **Allow usage access (W1):** the first time Screen time is opened (from More's tile or Today's hourglass) without usage access, this sheet shows over it. Usage access is not an Android question: **Open Usage access** opens Android's Usage access list, where Loopd is turned on (proposal section 9). Three lines say what Loopd does with it: the figures stay on this phone in the locked database; they are read only when Screen time or Today is opened, plus one small summary a day; and trends build up from today, because Android keeps only a few days.
- **Still off (W2):** when you come back and usage access is still off. Loopd can't tell why, so the sheet covers the usual reason: for an app installed from a file, Android greys out the switch until "Allow restricted settings" is tapped in Loopd's app info, as for SMS (S2). **Open app info** and **Open Usage access**. If restricted settings were already allowed for SMS, Android doesn't ask again (step 3 straight away).
- **The first days (W3):** screen 11 when Loopd has fewer than seven days. Days with no figures are dashed outlines, the average says over how many days ("3 h 26 m a day · 3 days"), and the line under the chart says the comparison with last week starts once Loopd has two weeks. On the first open, Loopd reads what Android still kept, so this shows only if Android kept less than a week.
- **Most used: Today or This week (W4):** the apps list on screen 11 gets a **Today | This week** switch (proposal section 9: the week's most-used apps). This week is Monday to today, like Today's week strip, with each app's time and opens for those days. The heading says "Most used", with "Since midnight" or "Mon 7 Dec to today" under it.
- **Screen 11's average** is now worked out from its bars: 3 h 47 m a day (it said 3 h 46 m). Round 35 writes it "Average 3 h 47 m / day".
- **Not drawn:** Android's own Usage access list and app info page. Without usage access, Today shows no Screen time card (a card with nothing to say is not shown), and the More tile still opens Screen time, with W1.
- **Not known yet:** how many days of usage HiOS keeps, and whether Android opens Loopd's own row in the Usage access list or the whole list. On the owner's phone, Loopd may already have usage access from the Phase 0B test (Loopd Spikes is part of the same app), so W1 may not show there.

## Review round 33: the Document Vault, Phase 8 (11 Dec 2026)

**Approved by the owner on 11 Dec 2026, with both suggestions.** Drawn for Phase 8 before the code, from proposal section 8 ("Document Vault"). Made-up names, files and dates. The owner kept 10b, 10e and 10f as they are (11 Dec 2026).

- **No Add button in the Vault's header (owner, 11 Dec 2026):** Loopd's floating + already shows on every page, so the header's Add made two plus buttons. A document is added from inside a category (**Add to Identity**, V3, which also picks the category), from the empty Vault's two buttons (V2), or by sharing a file into Loopd (V9). The header keeps only the title and the count. This changes the approved 10b.
- **Vault locked (V1):** opening the Vault asks for the fingerprint, face or PIN at once, with Android's own prompt. V1 is what shows behind it, and what stays if the prompt is closed: Unlock asks again. It asks each time the Vault is opened; it stays open while you move between the Vault, a category and a document, and locks when you leave the Vault or Loopd leaves the screen.
- **Vault lock (screen 10, More):** a new switch under App lock in Privacy and backup, on by default: "Fingerprint, face or PIN each time you open the Vault". Off, the App lock alone guards the Vault (proposal section 8). It can be turned off only while App lock is on (owner, 11 Dec 2026).
- **Empty Vault (V2):** the seven categories with "None yet", and a card with Choose a file and Take a photo. 10b drawn with its tweak set to empty.
- **A category (V3):** its documents, each with a PDF or JPG tile as in 10b's Recent list, and its pages or "Photo", with the expiry date. A document expiring within 30 days has an amber chip with the days left; an expired one a red Expired chip. **Edit** opens the category sheet (10e) filled in. As for expense categories, the seven default names can't be changed, only their colour and icon; a category you added can be renamed, and deleted only when it has no documents (owner, 11 Dec 2026).
- **Add a document (V4, V5):** Add opens a small sheet: **Choose a file** (Android's file picker, a PDF or a photo up to 20 MB, as for tickets) or **Take a photo** (the phone's camera app; the photo goes only into the Vault). Then the name, a category (the seven and New) and an optional expiry date, which shows when its reminder comes. The green **Save to Vault** keeps an encrypted copy (ADR 0010); the original file stays where it is.
- **Document details (V6):** the same sheet with Save changes, and the red **Delete document** at the end. Delete has Undo, as for notes.
- **A document open (V7):** a PDF's pages (swipe between them) or the photo, with its expiry date above. Screenshots are blocked while the Vault is open, and Loopd is hidden in the app switcher (proposal section 8). **Details** opens V6.
- **Export (V8):** Export a copy asks once whether to write a readable copy: "The copy is not encrypted …". **Choose where to save** opens Android's save screen; Loopd sends nothing itself. After the first time, Export goes straight to the save screen (ADR 0010). **Built as Share instead** (owner, 11 Dec 2026): see "Phase 8, part 3".
- **A shared file (V9):** a PDF or photo shared into Loopd now asks **Ticket or Document** (owner, 11 Dec 2026). Ticket opens Add trip with the file attached (T1), and you fill in the journey, as before. Reading the journey from the PDF is postponed (`TO-DO.md`, item 11). Document opens V5 with the file.
- **Expiry reminder (V10):** one notification at 9:00 am, a month before the expiry date (owner, 2 Jan 2027; 14 days before until then), with an alarm clock like the other reminders (ADR 0008). On the lock screen it says only "A document expires soon". A tap opens the document, after the Vault lock. A date less than a month away gets its reminder at 9:00 am the next morning; a date already past gets none.
- **Changes while building part 1 (owner, 11 Dec 2026):** a picked file's own name fills in the Name box ("passport-scan.pdf" becomes "Passport scan"), and the file card shows the file's name, as V5 draws it; a name you typed is kept. A document row in a category (V3) or in Recent (10b) swipes left to show Delete, with Undo, as a trip does in Travel; V3's note says so. Delete in the details sheet (V6) stays, and a category's Delete stays in Edit, only for your own empty ones.
- **Backup & restore (10f):** the weekly row now says "Once a week, while the phone is charging" (owner, 11 Dec 2026); it said "Every Sunday at 02:00".
- **Not drawn:** Android's own fingerprint prompt, file picker, camera, date picker and save screen.

## Review round 32: text into Notes and Tasks (Phase 7, part 4, 11 Dec 2026)

**Approved by the owner on 11 Dec 2026, and built in Phase 7, part 4 ("Phase 7, part 4" above).** Screens 8c and 8d, from proposal section 8 ("Quick capture" and "Note to task"):

- **Save to Loopd (8c):** text shared into Loopd from another app, or picked with "Save to Loopd" in another app's text-selection menu, opens one sheet. It shows the text and asks what to save it as: **Note** (a new note with the text), **Task** (the first line as the task, the rest as its details, due today) or **Bank message** (the paste sheet, S15 to S17, as before). When the text holds a payment, Bank message comes first, in green, with what was found. Nothing is saved until Save on the next sheet. Until now, shared text opened the paste sheet straight away (round 15); the owner chose to be asked first, one tap more for a bank message (11 Dec 2026).
- **A note line to a task (8d):** long-press a line in a note, a checklist item or a line of text, and the text menu gains **Make a task**. It opens Add task with the whole line as the task, due today. The line stays in the note (owner, 11 Dec 2026).
- **Not drawn:** the + sheet's Note and Task shortcuts (screen 12) open Add note (8b) and Add task (9c), which are drawn. Typed lines such as "note gate code" are the offline assistant's (Phase 10).

## Review round 31: Lent this? in Transaction details (10 Dec 2026)

Asked for by the owner. Drawn before the code, for the owner's approval. Made-up names and digits.
- **Not a payment is removed (owner):** Transaction details (2b) no longer has "Not a payment · ignore messages like this", and its sheet (S10) goes with it. It is on the removed list in `TO-DO.md`. Messages already ignored with it stay ignored, as before (there was never a list to bring them back); the owner can ask to bring them back.
- **Lent this? (2b), option B (owner's pick, 10 Dec 2026):** a Lending card right under the amount, in the Lending colour (amber): a person icon on an amber tile, "Lent this to someone?", "Move it to Lending · never spending" and an arrow. Tapping it closes the form and opens the lending sheet with this payment's message attached (L6 with the message, `LendSheetSms.dc.html`), as "I lent it" does. Nothing is saved until Save there; once saved, the payment leaves the Review Inbox and is never spending. Closed without saving, the payment stays in the Review Inbox.
- The owner was shown three options on `LentThisOptions.dc.html`: A, an Expense | Lent switch above the amount; B, this card; C, a small "Lent?" button beside Save. A first drawing, a small pill under the original message, was not liked.
- It shows for any payment out, including one that was not sent to a person, such as a shop's QR paid for a friend. It does not show on a card bill adjustment.

## Review round 30: bank emails fetched from Gmail, Phase 6 (8 Dec 2026)

Drawn before the code. **Approved by the owner on 8 Dec 2026. Built in Phase 6, part 6 (9 Dec 2026).** They follow the owner's change of 8 Dec 2026 (ADR 0019): reading Gmail's notifications was not reliable on the owner's phone, so the personal build fetches bank emails from Gmail itself, read-only, with an app password, each time Loopd opens and on Check now, and only emails that arrive after a mailbox is connected. **E1 to E5 (round 28) are removed**, with More's Bank emails switch. Made-up names, addresses and digits only. In the personal build only; the store build has none of these screens or rows.

- **More (10):** Bank emails becomes a row instead of a switch: "Checks Gmail for bank alerts when you open Loopd", with On when a mailbox is connected. It opens E10, or E7 before any mailbox is connected.
- **Start (E7):** what Loopd does (read-only, only the banks' alerts, new emails only, never in the background), then each saved alert email with Connect, and how many accounts and cards have none.
- **Connect (E8):** three steps to make a Gmail app password, a field for the 16-letter code (hidden, with Show), and where it is kept. Open Google Account opens App passwords in the browser. Connect is faded until the code has 16 letters; Loopd then signs in once to check it.
- **Not accepted (E9):** the field turns red with the reason. The tweak shows the other two: the account can't use app passwords, and no internet. Connect stays faded until the code is changed.
- **On (E10):** each mailbox with when it was last checked and who uses it. A mailbox whose app password stopped working is orange, with Reconnect (E8). Check now checks every mailbox at once. A connected mailbox opens E11.
- **One mailbox (E11):** who uses it, when it was last checked and what is read; New app password (E8) and Disconnect, which forgets the app password on the phone.
- **Alert email (E6):** its tip now says "Connect this address in More › Bank emails, and Loopd fetches its bank emails from Gmail."
- **As built (9 Dec 2026):** Android's back on E8 or E11 returns to the list (the mockup has no back arrow). Check now shows a short toast with what it found. A side-by-side button whose label is a little too long, such as "Open Google Account", shrinks its label slightly instead of cutting it.
- **Not drawn:** the Review Inbox card for an email looks the same as one from an SMS and says "Detected from email". Checking shows nowhere else; a failed check is shown only on More and E10.

## Review round 29: card bills on Today (8 Dec 2026)

Asked for by the owner on 8 Dec 2026, for Phase 6, part 5 (after bank emails, because it reads the same card payment SMS and emails). Drawn before the code, for the owner's approval. Made-up cards and amounts. **Approved by the owner on 8 Dec 2026: A1 and A8 first, then B1 to B6.** B1 to B5 were redrawn the same day: the owner asked for the wallet's own card, with states that work on every card colour. Then they were changed again: the badge says when the bill is due, the sleeve stays hidden until the card is tapped, and B4 and B5 got new sleeves.

**Built so far (9 Dec 2026, `feat/card-bill-due`):** the bill itself, the wallet's Due badge (A1) and the 9:00 am notification (A8, the due case). Part paid, A8 says what is left (not drawn).

**Built, B1 to B4 (9 Dec 2026, `feat/card-bill-today`):** the bill card on Today, after the payments to confirm and before Trips this week, with the sleeve and its animations as drawn. Built differently from the mockup or not drawn:
- The card is the wallet's own, 176 px tall like the wallet, not 168 px. Its period tag replaces "Credit card". The week strip does not mark the due date in violet.
- **Part paid (B4)** shows as soon as a payment towards the bill comes, even more than 1 day before the due date, as the mockup's example does (2 days before). The Paid tile says when the last payment came.
- **Overdue (B3)** with part paid says "You paid ₹X of ₹Y. ₹Z is still to pay." An overdue bill stays until it is paid, or until the next bill comes on Today 1 day before its own due date.
- **A late payment** pays what was left of the last bill first, so it is not counted towards the next bill too. A8 counts it the same way.
- **View expenses** opens the card's expenses for the bill's days, such as 18 Nov – 17 Dec, "On this bill".
- On a small phone with large text the card's amount and badge are scaled down so the name still shows; this also applies to the wallet.

**Changed after the owner's phone test (9 Dec 2026):**
- **Billing date, not due date** (changed by round 39, 13 Dec 2026: a card can now also have a due date)**:** the card's date is renamed **Billing date** everywhere (4b, 4c, A5, A6 and its sheet, 4e). Each bank has its own due date, so Loopd does not keep one: the owner pays by the billing date, and the bill is **overdue from the day after it**. With a billing date on the 18th, a bill is the card's expenses and payments from 18 Nov to 17 Dec, both included: as on the bank's statement, a spend or payment on 18 Dec belongs to the bill of 18 Jan (owner, 13 Dec 2026: ICICI left a spend on its billing date out of that day's statement; until then the billing date's spending was that day's bill, owner, 9 Dec 2026). The notification and Today's badges keep the words "due today" and "due tomorrow".
- **Mark as paid (owner, 9 Dec 2026):** the bill's sleeve has a round tick at its top right, beside the title, a green ring with a green tick, not filled (green, as for Save and Looks Good; owner, 9 Dec 2026), with "Paid" under it in the sleeve's own text colour (the owner chose it, 9 Dec 2026, over two equal buttons or a text line). Screen readers hear "Mark as paid". It is for a bill paid where Loopd could not see it, such as the owner's ICICI card, which showed a November bill as overdue because Loopd did not have its 13 Nov payment. The bill then counts as paid: it leaves Today, its due-day notification is taken away, and nothing of it carries into the next bill. A toast says "Kiwi bill marked as paid" with Undo. It records no money. This replaced a first fix that never showed bills from before Loopd began watching as overdue. Not drawn on the canvas.
- **Several bills are one stack (owner):** two or more bills on Today are one stack, like the payments to confirm: the next cards peek out below the top one, with no dots (owner, 9 Dec 2026). Dragged, the top card follows the finger, tilting, and the cards behind stay as they are. Past 78% of the card's width it goes to the back by itself in one smooth arc: it carries on out a little, shrinking, until it is clear of the stack, then slides in behind it to the back place, while the next card comes forward and grows to the top place. Let go sooner, it slides back (owner, 9 Dec 2026). The line under it reads "Tap for details · swipe for more". Not drawn on the canvas.
- **The wallet's badge (A1)** says "Due today" or "Due tomorrow" on those days, and the date otherwise (owner).

**Built in `feat/card-bill-adjust` (10 Dec 2026): B5, B6 and A8's "more" mode.**
- **Paid more (B5)** shows on Today when the payments towards a bill come to more than its expenses: the "Check bill" badge with an orange dot, an orange sleeve, "Paid ₹310 more than your expenses", the tiles Paid − Expenses = Extra, the adjustment as a dashed row, and Review or Looks Good. It comes before the other bills in the stack and has no Mark as paid tick and no View expenses link. Looks Good saves the adjustment as a spend on that card, with a toast and Undo; Review opens it in the expense form.
- **The adjustment** is saved on the billing date (or on the payment's day, if that is earlier), so it falls inside the bill it belongs to. Its category is Bills, or Misc if Bills was deleted. It is kept up to date as payments come: if a later payment or expense changes the extra, the waiting adjustment changes too, and it goes if there is no extra any more. A bill with no expenses gets no adjustment. A bill marked as paid gets none either.
- **A payment just after the billing date** (such as a fee paid the next day) pays the last bill's leftover first; what it pays beyond that is that bill's extra, not part of the next bill.
- **The notification (B6)** comes once, when the payment SMS is read, even with Loopd closed: "Kiwi card bill paid: ₹310 more than your expenses", with Review and Dismiss. Dismiss sends the adjustment away, as on the Review Inbox.
- The adjustment is not one of Today's payments to confirm or the Review stack: it shows only as B5 on Today, and in the Review Inbox list.
- **Known limit:** if Loopd missed some of a bill's expenses, such as from before it began reading SMS, the bill can show as paid more. Dismiss it.

- **The wallet (A1):** the due date is no longer text after the bank's name. It is a small badge under the card's amount, "Due 5 Dec" with a calendar icon, on every card colour. Only this changes on Accounts and cards; their spending works as before.
- **The bill (owner):** with the due date on the 18th, a bill is that card's expenses from 18 Nov to 17 Dec, refunds taken off. The due day starts the next bill. This total is worked out for Today only.
- **Paid (owner):** a card's own "payment received" SMS or email names the card's ending, so the bill clears by itself. Every payment since the last due date adds up. No Paid button.
- **Today's card (B1 to B4):** from 1 day before the due date, the card as the wallet draws it (A1), with the bill's total and a badge. The badge reads "Due tomorrow" (B1), "Due today" in white (B2), the date once it has passed, such as "Due 18 Dec" (B3), what is left to pay (B4), or "Check bill" with an orange dot (B5). The **sleeve** under the card shows the state. It is hidden at first: tapping the card slides it down from under the card, slowly, as it fades in (about 0.6 s, eased), and tapping again folds it away. A small "Tap the card for details" line under the card does the same. Once the sleeve is mostly down, its content comes in (owner, 8 Dec 2026): on B1 to B3 the words slide in from the left and View expenses from the right; on B4 and B5 the whole content pops in from the centre and bounces, like the Delete icon on a swiped ticket. Folding it away is quick, with no bounce. With reduced motion on, the app skips these. The sleeve is outside the card, so its colour reads the same on every card colour: plain for due tomorrow (B1), violet for due today (B2), and for overdue a deep wine panel with a red edge and red icon, light pink in the light theme (B3, until a payment comes; owner asked for a colour other than plain red, 8 Dec 2026). Overdue also puts a white OVERDUE stamp on the card itself; white reads on every card colour. B3 shows it on a reddish card on purpose. Paid less shows two tiles side by side (B4): Paid, with the date, and Left to pay, in violet, with the due date. Paid in full: the card goes.
- **Paid more (B5, B6):** a notification asks to check the bill (B6). On Today the card's sleeve turns orange, the needs-review colour, with the sum written out (Paid − Expenses = Extra, the extra in orange), the spend that would be saved as a dashed row, and Review or Looks Good (B5). The difference also waits in the Review Inbox as "Kiwi card bill adjustment", under Bills (Misc if Bills was deleted). Looks Good saves it as a spend on that card, because it is money spent (owner). It is never saved without it.
- **The 9:00 am notification (A8, owner; 11:30 am since 2 Jan 2027):** on the due day, with the bill's total; none when it is already paid. It was on hold since 8 Dec 2026 and is now part of this.

## Review round 28: bank emails, Phase 6 (8 Dec 2026)

**E1 to E5 and More's switch were removed on 8 Dec 2026 (round 30, ADR 0019); E6 stays.** Drawn before the code. **Approved by the owner on 8 Dec 2026 (#91).** They follow the spike's result (ADR 0018): bank emails become cards when Loopd opens, with no live notification for an email. Made-up names and addresses only. In the personal build only; the store build has none of these screens or rows.

- **More (10):** a new **Bank emails** switch under SMS detection, "Reads bank alerts from Gmail's notifications". Its name opens E4, or E1 when access isn't allowed yet. When the reader is paused, the hint says so and opens E5.
- **Setup (E1 to E3):** one sheet with a mode, the same widget as SMS setup (S1 to S4). E1 says what is read and that cards come when Loopd opens. E2 is the restricted-settings guide, shown only if Android blocks access. E3 asks to set Gmail notifications to All for each saved alert email, because the spike showed no notification without it.
- **On (E4):** the saved alert emails and which accounts and cards use them, and how many have none (opens Accounts and cards). A note says that a Gmail notification opened or cleared first can't be read, and to paste the email instead.
- **Paused (E5):** when the reader stays disconnected after Loopd opens: turn Loopd off and on in Notification access, or restart the phone. **Paste an email** opens the paste sheet (S15), which takes an email's text as well as an SMS. The fix is Not Yet Verified (ADR 0018).
- **Alert email (E6):** an optional row on Add bank account, Add credit card (4b, 4c) and their details (A5, A6), after the digits. It opens a sheet with every address already saved on another account or card, None, and Another address. Save is faded until a typed address looks like one.
- **Not drawn:** the Review Inbox card for an email looks the same as one from an SMS.
- **Built, part 1 (alert email, 8 Dec 2026):** E6 and the Alert email row on 4b, 4c, A5 and A6, in the personal build only. Built differently from the mockup: Save is faded only while Another address is picked and empty; an address that doesn't look like one is refused when Save is tapped, and the red note goes as soon as you type. An address is saved in lower case, as Gmail shows it. The row uses the same spacing as Bill due date. The tip under the list points to More › Bank emails since part 2.
- **Built, part 2 (the reader, 8 Dec 2026):** More's Bank emails switch and E1 to E5, in the personal build only. Built differently from the mockup: the sheet scrolls on a small phone or with large text; E1 skips to E3 when notification access is on already; E3's address chips are hidden when no alert email is saved; Open Gmail says so when Gmail isn't on the phone. A card from an email says "Detected from email" instead of "Detected from SMS"; otherwise it looks the same.
- **Built, parts 3 and 4 (8 Dec 2026):** no screen changes. A payment told by SMS and by email shows as one card, from whichever came first. Paste an email works in the paste sheet (S15).

## Review round 26: the top of Today's Spending card (7 Dec 2026)

The owner asked for a different top to the Spending card on Today, without the word "Spending". Three options are on the canvas (`TodayCardOptions.dc.html`): A, the chip and tap-to-pay waves; B, the month in spaced capitals; C, the app's name where a bank's logo goes. **The owner picked A (7 Dec 2026)**, and screen 1 now shows it: the chip on the left and the waves on the right, with no words. A screen reader still hears "Spending".

The owner then asked for the same on the Money tab's card (5a, and Show all, 5b, which shares it): no "Spent in November" on top, the chip on the left and the tap-to-pay waves on the right, as on Today. The period is above the card, and a screen reader still hears it.

## Review round 27: the Book by reminder (7 Dec 2026)

Drawn before the code, for the owner's approval (`BookByNotice.dc.html`, T9). A planned trip (T2, T3) gets one notification on its Book by day, at the time booking opens: 8:00 am for a train, 10:00 am for a bus, and for Tatkal 10:00 am (AC) or 11:00 am (Non-AC) on the day before travel, or the time set with **Remind me at**. It shows the route, the travel day, the booking and when it opens, in the travel colours of the journey reminders. **I booked it** opens the sheet to add the ticket with the route and date filled in; tapping the notification opens the planned trip. It is swiped away and does not come again. A trip whose Book by day has passed gets none. Approved by the owner (7 Dec 2026).

- **Built (7 Dec 2026), with the ticket page details below in one pull request.** Built differently from the mockup: the card uses the phone's font, like the journey notifications; the line with the stations' full names is left out, because a trip keeps only what was typed for From and To; without exact alarms it comes 10 minutes earlier, like the journey notifications. Tatkal says **Book now** and "OPENS NOW" only when the reminder is at the time Tatkal opens; at a time picked with Remind me at it says **Book today**. If the phone was off at that time, it still comes later that day, but not after it. A reminder still showing is taken away when the Book by day ends, when the ticket is added, and when the trip is deleted. It has its own notification channel, "Book by reminders". **I booked it** opens the planned trip with the sheet to add its ticket over it. The words on the white button (**I booked it**, and **Show ticket** on the ticket notification) are drawn as a picture: HiOS's dark mode lightened them as text until they could not be seen (owner, 8 Dec 2026).

## Changed 7 Dec 2026 (owner): Today's Lent to friends

- More room under the card's first row, the title and the total out.
- When more people owe than the card lists, a plain "5 more" was replaced by a strip: the faces of the next three overlapped, how many more friends and what they owe between them ("4 more friends", "₹2,950 out"), and See all, which opens Lending. Made-up names and amounts in screen 1.

## Review round 25: Spent from without sideways scrolling (7 Dec 2026)

The owner now has four banks, four cards and Cash, and the row of cards under "Spent from" (5a) kept scrolling sideways. They asked for a different design. Made-up accounts; in every option a tap shows only that account's spending, as now.

The first three (a grid of small cards, a ranked list, and pills grouped by method) were turned down, the pills most of all. Three new options are on the canvas (`SpentFromOptions.dc.html`). **The owner picked D, the wallet (7 Dec 2026)**, and 5a now shows it.

- **D · Wallet (picked):** the cards stacked like a wallet, each in its bank's colour with its name, kind and amount; the last shows whole, with its digits.
- **E · Switch and cards:** a switch for UPI, Card and Cash with their totals, and under it that group's cards two to a row, each with a small gold chip, amount and last digits.
- **F · Share bar:** one bar split by every account, then a two-column key, biggest first, with each share and kind.

Later the same day the owner asked for these changes, and they are built:

- **The metal card on the Money tab and Today too.** 5a shows it in place of the plain total card. Today's Spending card (screen 1) is the same graphite card, with the month so far as the large figure, today beside it in a small frosted panel with a green dot and TODAY, and the methods as pills.
- **A real chip.** The plain gold square on the card is now a chip with contact lines, on Today, the Money tab and Show all.
- **Only accounts that spent.** The wallet leaves out an account with nothing spent in the period; with nothing spent at all, "Spent from" is not shown.
- **A tap opens Show all.** Tapping a card in the wallet opens that account's expenses for the period (5c) instead of filtering the Money tab. The tab always shows everything, so its "Show all" button to clear a filter is gone.

## Review round 24: the card on top of Show all (7 Dec 2026)

The owner asked for a richer, premium card on top of Show all (5b, 5c), without the words "All accounts and cards". Three options are on the canvas (`SpendCardOptions.dc.html`), each with all spending and with one account chosen. **The owner picked B, the metal card (7 Dec 2026)**, and 5b and 5c now show it.

- **A · Glow:** a soft gradient in the Money colour with a glow, the month and the number of expenses, the total, and a bar split into UPI, Credit Card and Cash with their amounts. A chosen account takes its bank's colour.
- **B · Metal card (picked):** shaped like a payment card (1.75 to 1), graphite with a sheen and a small gold chip in both themes; "Spent in November", the total, and the methods with spending as coloured pills (UPI green, Card violet, Cash sky blue). A chosen account becomes that bank's card in its colour, with its nickname, bank, last digits and "spent in November"; Cash is sky blue with "Paid in cash".
- **C · Ring:** a plain card with a ring split by method beside the total and a legend with shares. A chosen account shows a small card of its own and its share of all spending.

## Review round 23: two journey notifications (7 Dec 2026)

Asked for by the owner on 7 Dec 2026, before the journey reminders are built (Travel part 3). Drawn before any code, waiting for the owner's approval. Everything shown is made up.

- **Two notifications, not four stages (owner):** the reminders at 24, 12 and 3 hours are gone. A trip now has a **reminder 2 hours before** departure and the **ticket 15 minutes before**. Each sounds once.
- **The reminder (T8)** has a live countdown to departure ("Leaves in 1:59:42"), on a coloured card: a train is deep indigo and violet with a rail pattern, a bus is deep blue and indigo with a road pattern. The round icon is white, as before, on a glass circle. It shows only the route, the stations and the departure time: no ticket details and no **Show ticket** (owner, 7 Dec 2026). A bus has **Call conductor** once its travel-day SMS has come.
- **The ticket (T8 and 7)** replaces the reminder at 15 minutes: the reminder is removed and the ticket is posted in the same look, with the countdown, coach, berth and PNR, **Show ticket** and **Done**. It stays until Done, whether Loopd is open or closed. The lock screen (7) is redrawn in this look; the Reminders list on the ticket page (6b, 6c) has two rows.
- **Android's limits:** Android draws the top row of a notification (Loopd, Travel, the time), so the card sits under it. The countdown is Android's own timer, so it keeps ticking while HiOS has Loopd frozen. Android 15 and 16 let any notification be swiped away while the phone is unlocked; the owner kept the 17 Nov choice that a swiped ticket stays gone (7 Dec 2026). Locked, it can't be swiped and survives Clear all.
- **At departure (proposed):** the countdown stops and reads "Left at 23:30", from an alarm at departure; the ticket stays until Done.
- **Built in Travel part 3 (7 Dec 2026):** both notifications, "Left at", T7 and the two-row Reminders list on the ticket page (shown while the trip is to come). Built differently from the mockup: the card uses the phone's font, as notifications can't use Loopd's; without exact alarms the Reminders list says "2 hours 10 minutes before" and "25 minutes before"; a bus has no **Call conductor** yet, as it needs the travel-day SMS (part 4). Show ticket opens the ticket's page when no PDF or photo is attached.

## Review round 22: money in from a person, and one person row (6 Dec 2026)

Asked for by the owner after testing Lending on the phone. Drawn before any code, waiting for the owner's approval. Everything shown is made up.

- **Money in from a person always asks (L4c, owner):** a credit that names a person, such as "credited ... by DEEPA S", comes to the Review Inbox as **Is this lending?** when Loopd can't match the name to someone who owes you. Until now it was shown only as money in, to dismiss. The card is orange, with the bin, **Not lending** (not spending: it leaves the inbox) and **Yes, money back**. A name that matches someone who owes you still shows **Money back?** with Record as repayment (L4), as before.
- **Yes, money back (L3b)** opens Mark received with the amount, the bank and the date and time filled in from the SMS. Loopd can't be sure who sent it, so the person is left empty, in orange: "Pick who paid you", with what the SMS says under it. Save works once a person is picked.
- **One person row, no heading and no chips (L2, L2b, L3, L3b, L6, owner):** a loan or repayment is for one person, so the sheet shows a single row with the person's first letter, name, what they owe now and **Change**. With nobody picked yet, it is a dashed row, "Pick who you lent to" or "Pick who paid you". The headings "Who did you lend it to?" and "Who paid you back?" are gone.
- **Add to Lending from an SMS (L6, owner, 6 Dec 2026):** the name in the SMS is filled in the person row, "From the SMS · new in Lending" (or what they owe, when they are already in Lending), with **Change**. This replaces round 17's rule that a name from the SMS is only offered. Money back (L3b) still leaves the person to pick, because a credit SMS can't say for sure who sent it.
- **Pick a person (L8, L8b)** is a sheet with a search box and a list, one row for each person with what they owe; tap a name to use it. For money back it lists only people who owe you. For a loan it lists everyone, offers **Add "Meena R"** for a name typed in, and keeps the contacts button.
- **Editing (L2b):** the row shows the person with a lock and "A loan stays with its person", the rule from round 17: to move it, delete it and add it again.
- **Open point:** if nobody owes you, L8 has no one to list, so money in that is not a repayment (borrowing, a gift) is answered with **Not lending**. Loopd doesn't record money you borrow (round 17).

## Review round 21: Travel, Phase 5 (3 Dec 2026)

Drawn before any Phase 5 code and approved by the owner on 3 Dec 2026. The Travel list (6), the two ticket pages (6b, 6c) and the lock screen (7) were approved in round 2 and are not changed. These follow proposal section 7. Everything shown is made up.

- **One sheet with three modes (T1, T2, T5),** like the expense form: Add trip, Plan a trip and Check a ticket. Train or Bus at the top. Only from, to, date and departure time are needed; the details (train number, class, coach, berth and PNR, or operator, route, seat and ticket reference) are optional. Save is green.
- **The ticket file (T1):** "Attach the ticket PDF or photo". It is kept encrypted on the phone and opened with no internet. A PDF or photo shared into Loopd from another app opens this sheet with the file attached, and its details are typed in.
- **A planned trip (T2, T3)** has a travel date and a Book by date, and no departure time, so it has no journey reminders yet. One reminder comes on the Book by date at the time booking opens (owner, 3 Dec 2026): **8:00 am** for a train, **10:00 am** for a bus. A train asks **General or Tatkal**; Tatkal then asks **AC or Non-AC**, and the reminder comes at **10:00 am for AC and 11:00 am for Non-AC**, when Tatkal booking opens. The time can be changed with **Remind me at**, so this is the one travel reminder with a time setting. Tatkal moves the Book by date to the day before travel, since Tatkal opens only then (owner, 3 Dec 2026). T2 shows Tatkal Non-AC; the same sheet shows General and the bus. **I booked it · add the ticket** opens the sheet with the route and date filled in.
- **Tickets from SMS (T4):** a booking SMS from the railway or the bus operator comes to the Review Inbox, in its own Tickets section, with the bin and **Review** only, never Looks Good (owner, 3 Dec 2026): the SMS has no ticket PDF, so it is always opened to check and attach the file. When something is missing, such as the departure time, the card and its Review button are orange, and that field is orange in T5. **Save ticket** works once it is filled in. Any notification for a ticket SMS has Review only.
- **The travel-day bus SMS** (bus number, platform and the conductor's phone) is added to its saved ticket by the ticket reference, as section 7 says, without coming to the Review Inbox. It comes to the inbox only when no saved ticket matches. This is the one detected change that is not confirmed first, because it only adds to a ticket you already saved (owner, 3 Dec 2026).
- **Show ticket (T6)** opens full screen at full brightness, with **Ticket PDF** or **Big pass** (the route, coach, berth, class and PNR in large type). With no file saved, only the pass shows.
- **Allow alarms (T7)** is asked once, after the first ticket is saved. Android needs it for the 15-minute ticket. **Not now** moves that last reminder to 25 minutes before, so it is never late.
- **Journey reminders (T8):** the round icon is white on the travel colour (owner, 3 Dec 2026). One notification for each trip, changed at stages 1 to 3 (24 hours, 12 hours and 3 hours before), with **Show ticket**. A bus adds **Call conductor** once its travel-day SMS has come. Stage 4 is the lock-screen ticket (7). A stage whose time has passed is skipped. **Changed 7 Dec 2026 (round 23):** two notifications, 2 hours and 15 minutes before.
- **Changed after the owner's test (6 Dec 2026):** the Travel list (6) has no **+ Add trip** button; the + button adds a trip on this tab. A saved trip keeps its kind, so editing it has no Train / Bus switch. A trip under **Earlier** can't be opened or changed. Each one is its own card; swiping it left slides the whole card a little (64 px, about 0.2 s), showing a red bin pill beside it with a small gap; once the card is past halfway the bin pops in from the pill's centre with a bounce (owner's pick, 6 Dec 2026). Tapping the bin deletes it, with Undo after.
- **Changed 7 Dec 2026 (owner):** upcoming trips, tickets and planned ones, swipe left to Delete the same way, with Undo. A tap still opens the ticket or planned trip.
- **Built in steps (Travel part 2, 6 Dec 2026):** the ticket pages (6b, 6c) and Show ticket (T6) come first. Each part of the page arrives with what fills it: chart status, the boarding note, the bus number, platform and conductor with reading ticket SMS (until then the status chip says Booked, and the bus shows its route and seat); the Reminders list with the journey reminders; the Ticket PDF button and view with ticket files. Show ticket shows only the Big pass until a file is saved, as T6 says. **+ Arrival time** opens a time picker and is saved on the ticket.
- **Built in Travel part 4b (7 Dec 2026):** a railway ticket SMS, or a TNSTC journey-day SMS with no saved ticket, comes to the Review Inbox's Tickets section (T4), below self transfers, and to Today's stack when no payment waits. Review opens Check this ticket (T5). A ticket SMS whose PNR matches a saved ticket changes that ticket instead of adding one. What the SMS doesn't say (from, to, the date or the departure time) is orange, and Save ticket waits for it. Unlike the T5 mockup, the sheet keeps **+ Attach the ticket PDF or photo**, because the SMS has no file. The note under T4 is a design note, not shown in the app. A ticket for a day already over is not kept. What the SMS adds (chart status, boarding station, bus number, conductor's phone and platform) is saved on the ticket and shown on its page in part 4c. Pasted ticket SMS and notifications for ticket SMS come later (pasted ones came on 9 Dec 2026, with TNSTC's booking SMS).
- **Built in Travel part 4c (7 Dec 2026):** the ticket page shows what the SMS added. A train's status chip says **Chart prepared** once the railway SMS says so (otherwise Booked), and **Boarding allowed from MSB only · from the railway SMS** sits under the pass when the SMS names a boarding station. A bus's pass adds **Platform** and **Bus no.**; under it, **Conductor** with the phone number and a round call button. Call conductor opens the phone's dialer with the number filled in; nothing is called until you press call, so Loopd needs no phone permission. Only TNSTC sends a travel-day SMS, so only a TNSTC bus still to come shows "Bus no. On the day" and the Conductor card before it comes, with the call button faded. The bus reminder (T8, 2 hours before) gets **Call conductor** once the number has come; the ticket notification keeps Show ticket and Done, as in T8. A long value, such as a bus number, takes two columns of the pass and shrinks to fit.
- **Built: Today's Trips this week (8 Dec 2026),** from screen 1. It shows every ticket still to come in the next seven days, today included, soonest first, second on Today after Waiting for confirmation. A planned trip has no ticket yet, so it is not on the card. The soonest is large, with the codes at each end, the train or bus between them on a dashed line, then the day, time and how far away, and the train number, class, coach and berth (a bus: route and seat). The others are a row each with the train or bus in a tile. **Chart prepared** is the chip at the top when the soonest train's chart is prepared; a bus shows its bus number and platform, and the round outlined **Call conductor**, once the travel-day SMS has come. A tap opens the ticket in the Travel tab. Built differently from the mockup: the stations' full names under the codes are left out, because a trip keeps only what was typed for From and To; each row also shows its departure time.
- **Changed after the phone test (owner, 8 Dec 2026):** the route line between the two station codes is short, about four dashes either side of the train or bus, as in the mockup, and not stretched from end to end. The **Backup** nudge is now the last card on Today, after Lent to friends (proposal section 3).
- **Ticket files (Travel part 2b, 6 Dec 2026):** the trip sheet attaches a PDF or a photo of the ticket (T1), and a PDF or photo shared from another app opens a new ticket with it attached. Each file is encrypted on the phone at once (ADR 0010), up to 20 MB. A removed file, or the file of a deleted ticket, is deleted at the next start, so Undo still works. Backups carry ticket files from 8 Dec 2026 (ADR 0011). A backup made before then has none: after restoring it, a ticket says its file is not on this phone and can be attached again.
- **Changed after the phone test (owner, 7 Dec 2026):** the **Big pass is dropped**. The ticket page's pass already shows the same. **Show ticket** opens the attached PDF or photo, and shows only when one is attached; otherwise the button is **+ Attach the ticket PDF or photo**, which attaches it at once. The sun in Show ticket is a button that turns full brightness off and on. A loader, "Adding the ticket, kept encrypted…", shows while a file is added. The ticket form has an optional **Arrival time** row under Departure time. A train's second details row is **Berth | Seat no. | PNR**: the berth and the seat number are kept apart (schema 18 moves a saved train's berth out of its seat).

## Review round 20: no bank or card pick before Yes (3 Dec 2026)

Asked for by the owner: the bank or card picked before Yes was never saved, so it is not asked for. It changes S12 and S13 in the app only: the canvas still shows the pick.

- **Yes works at once** on "Self transfer?" when the SMS names only the owner (S12), and on "Card bill?" when the bank's SMS doesn't say which card (S13). Nothing is saved, as before, and Undo stays.
- **Gone with it:** "Which of your banks got it?" or "Which card did you pay?", the list of banks or cards, the dashed "Which bank?" in the sheet, and the Add bank or Add card button. A bank or card is added from Accounts and cards instead.
- **Kept:** the route (the person's name, or "Which card?" for a bill), what each SMS said, the note, **No, a payment** and **No, I lent it**.

## Review round 19: Yes, self transfer on the notification (3 Dec 2026)

Asked for by the owner after their notification test. It changes N2 in the app only: the canvas still shows Review alone.

- **"Is this you?"** (a payment sent to the owner's own name) has a **Yes, self transfer** button before **Review**. It does what **Yes, a self transfer** does in Loopd: nothing is saved and it leaves the Review Inbox. It runs in the background without opening Loopd, like Looks Good, and needs the phone to be unlocked. There is no message after and no Undo.
- **No bank is picked.** In Loopd, Yes then waited until the owner picked the bank that got the money (S12). That pick was never saved, so the notification skips it, and round 20 removed it from Loopd too (owner, 3 Dec 2026).
- **Only "Is this you?"** (owner, 3 Dec 2026). "A self transfer, or a payment?" (only the amount matches), "Card bill?" and unclear payments keep Review alone: one of them may be a real payment, and the notification has no Undo.

## Review round 18: Accounts and cards (1 Dec 2026)

Asked for by the owner after using the app with many banks and cards. These are changes to the app only: the canvas still shows the old layout.

- **Add account or card** (A1) is a round, floating + at the bottom right, the same size as the one on the tabs and with 30 px more space below it and 15 px more on its right, instead of a dashed button after the last card. It stays there while the cards scroll, and the last card can be scrolled clear of it.
- **It doesn't disturb the opening motion.** It is not there at all until the cards have finished dealing in. Then it rises from below the screen, fast at first and slow at the end (520 ms). It goes when a card opens, and comes in the same way after Back. With animations turned off on the phone, it is simply there. (The owner tried a button fixed at the top, then one that slid in from the right, and chose this.)
- **The top edge of the cards stays rounded while they scroll.** It used to be cut off flat.
- **One HDFC Bank** (4c): "HDFC Bank Credit Cards" is removed from the list. It came from the first sample list and had the same SMS code as HDFC Bank, so it did nothing of its own. A card already saved with that name keeps its name and colour, and its SMS still match.

## Review round 17: Lending (1 Dec 2026)

**Approved by the owner on 1 Dec 2026, with L4 redesigned the same day, and built in the same pull request (waiting for the owner's test).** The owner asked to keep the code simple: Loopd shows which bank money went from or came into, and never tracks or works out a bank balance. Everything here is made up.

- **The bank is only a label** (owner). Each loan shows the bank it went from, and each repayment the bank that got it, or Cash. Both are shown in the person's history. The only amount Loopd works out is what each person still owes. Loans, repayments and write-offs never change spending totals.
- **Choosing the bank:** it is filled in from the SMS when the account is clear. If it isn't clear, nothing is picked. When you add one yourself, your default account is picked. It can be changed.
- **L1** shows the total owed to you and the people, with the largest amount first. The green arrow is Mark received. People who owe nothing are under "All paid back". There are no due dates or interest.
- **One sheet** for L2, L3 and L6. A repayment can be any amount up to what the person owes, and pays back the oldest loan first unless another is chosen. Save is green.
- **People** are picked from the list or the phone's contact picker, or typed. A name in an SMS is only offered: in L6, nobody is picked until you tap a name.
- **Review Inbox (L4):** a payment to a person keeps its single orange Review button, which opens L5. "I lent it" opens L6, and "It’s an expense" opens the usual form (2b). Money in from someone who owes you offers Record as repayment, which opens L3. Nothing is saved until Save. When this is built, L4's Lent section replaces S14, with Add to Lending.
- **L4, redesigned** (the owner was not satisfied with the first one): one card for all three kinds. It has a big circle with the person's first letter and a small arrow for money in or out, then the amount, the same bank strip as Today's card, and one row of buttons with the main one widest. The headings are Money back?, Lent or expense? and Lent · not spending. Money back? also shows what the person owes now and after the repayment. L4 shows one of each kind together. In the app, Money back? comes first, a payment to a person stays under its bank (S5), and Lent stays last.
- **Person page (5):** the history column is now "Still owed", not "Balance", so it isn't taken for a bank balance. Write off (L7) is in the ⋯ menu. It isn't a repayment or spending, and it stays in the history. The statement opens the phone's share sheet. Loopd sends nothing itself.
- **Today (1)** shows the same amounts as L1, and the suggested repayment shows which bank got it.
- **Built differently from the mockups:**
  - "All paid back" is "Nothing owed", because some may have been written off. It opens under its row.
  - Tap a history row to change or delete it. A changed one says Edited, and a write-off can be removed. This is the plan's "corrections" (proposal section 6), which the mockups don't show.
  - "Lent" and "back" cover open loans only, so they always differ by what is owed.
  - Today lists three people, then "2 more". With large text or a narrow screen, L4's main button has its own row.
  - With no default account, no bank is picked. Cash is picked only when no bank is saved.
  - The Review Inbox now says "Nothing is saved until you confirm it."

## Review round 16: bank accounts with 3 digits (1 Dec 2026)

**Approved by the owner on 1 Dec 2026, and built the same day in one pull request with this design (#55). The owner tested it on the phone and said all the steps work.** Some banks, such as ICICI Bank, show only the last 3 digits of an account in their SMS. Loopd needed 4 to save an account and ignored the 3 in the SMS. Every number here is made up.

- **Bank accounts take 3 or 4 digits** (4b, A5): "Last 3 or 4 digits". With fewer than 3 and the bank list closed, Add says "If your bank’s SMS shows only 3, enter those." Credit cards still need four (4c, A6). Three digits are never padded with a zero, so the preview shows `864`. They can be changed to four later, and past expenses stay on the account.
- **Matching** compares endings at the same bank, for the same type. An SMS with 3 digits matches a saved account that ends in them, and an SMS with 4 matches a saved 3-digit account when its last 3 are the same. Four against four must be equal. If none fits, or more than one does, Loopd doesn't choose, even if the bank has only one account. If more than one fits a payment, Review asks "Which account was it?". A missing digit is never filled in.
- **An SMS with 2 digits** matches only when that bank has one saved account or card of that type and the ending fits. With no digits, the old rule stays. A pasted payment still needs four digits to pick its account. Before a card is saved, joining two messages about its bill still needs all four.
- **The same ending at the same bank is blocked:** 742 can't be saved beside 7742, in either order. Type 742 in A13, or 124 in A5, to see the red note. If the saved account has 3 digits and the new one has 4, the note asks for the saved account's fourth digit first. Exactly the same digits are still blocked at any bank.
- **An example SMS** (A13, A14; the owner asked for one when an account has only 3 digits). The box shows only in Add, for a listed bank account with 3 digits. Loopd first looks for one itself, when SMS detection is on and allowed: it checks that bank's account SMS from the last 90 days, never card SMS. If it finds none, or detection is off, it offers **Paste**. The clipboard is read only when Paste is tapped.
- **The example is optional and only a check.** Add works without it. Loopd uses its normal rules on the SMS, compares the digits, and shows only the part with the digits, and the date for one it found. It doesn't learn a new format. The SMS isn't saved, and nothing is added to the Review Inbox. Digits change only when the owner taps Use.
- **Its eight states** are in Tweaks on A13 and A14 (`example`): looking, found, four digits (Use 4864), none found, detection off, matches, different digits (Use 927, or Paste another), and can't be checked. Different digits may be another account, so they are orange and never block Add. A pasted SMS must name the bank, because it has no sender.
- **Messages already waiting** in the Review Inbox have their digits read again from their kept text, then are matched again. Payments saved in Money don't change.
- **Two accounts in one SMS:** it can name the other side's account too. Short digits count only when they are masked and next to a word such as "account" (or "card", when a card was used), and not when they are the other side's. They are used when they come before any four.
- **Built differently from the mockup:** the buttons are the app's usual 48 px ones, and Use is narrower than Paste another. Loopd waits 0.4 seconds before it looks, in case a fourth digit is coming. If it doesn't choose because the SMS shows only 2 digits, but a saved account could fit, Review also asks "Which account was it?". The SMS of a credit card, a debit card or a card bill is never an example. On iOS, only Paste is offered (Not Yet Verified).
- The sheet scrolls if it doesn't fit. Nothing here changes how totals are added up: they use the saved account, not its digits.

## Review round 15: paste or share a bank message (30 Nov 2026)

**Approved by the owner on 30 Nov 2026, and built the same day (#54, merged). The owner has not reported each test step, and sharing from a real app is Not Yet Verified.** The plan already decides that pasted or shared text goes through the same parser and makes the same card. It needs no SMS permission, and it is the only way to read a message on iOS (Not Yet Verified).

- **One sheet, five modes:** empty (S15), payment found (S16) and no payment found (S17). **Unclear** and **already in Loopd** are in its Tweaks (`step`). A sixth, **ticket**, came on 9 Dec 2026.
- **Where it opens:** a new row, **Paste a bank message**, on the + sheet (screen 12), between the shortcuts and Ask. Sharing a message's text to Loopd from another app opens the same sheet, filled in (from Phase 7, part 4, after Save to Loopd, 8c, asks what it is: round 32). If Loopd is locked, it is unlocked first. The sheet never opens by itself, even when something is copied.
- **The clipboard** is read only when Paste is tapped. The text is read as soon as it is in the box, so there is no Read button.
- **Payment found:** it shows the shop, amount, date, and the account or card. **Add to Review Inbox** puts it there, like a payment from SMS. It is not spending until the owner confirms it there. Nothing is added by pasting or sharing alone.
- **Unclear:** orange, with a dashed "?", and the question is answered in Review. Pasted text has no sender ID, so the bank comes from the text. If it can't be matched to a saved account or card, Review asks. It is never guessed.
- **Already in Loopd:** the same message is not added twice, whether it came by SMS or was pasted before.
- **No payment found:** OTPs, offers, reminders and failed payments are skipped, as for SMS. Nothing is added, and the text is not kept. **Add expense myself** opens Add expense. It was "Type it in", which the owner found unclear.
- **Built differently from the mockup:** the card uses the same parts as Today's. The shop is shown as the message writes it, the avatar shows its category once that is known, and whole rupees have no ".00". A date without a time shows as 12:00 pm, and a long line under the account is cut short, as on Today. In the Review Inbox, a pasted message that names no bank is under **Pasted**.
- **Asked in Review:** "UPI or card? The message doesn’t say", "Which card was it?" or "Which account was it?". After Add, the Review Inbox opens. If the expense was already typed in by hand, the sheet closes and a message says so.
- One message at a time. A message's text is kept only while its item waits in the Review Inbox, as for SMS.

## Review round 13: payment notifications (30 Nov 2026)

Designed for Phase 3 (screens N1 to N5), one component, `PaymentNotice.dc.html`, with a view: ready, unclear, notspending, several or locked. The owner's comments and answers up to canvas version 124 (30 Nov 2026) are included. **The owner approved the design on 30 Nov 2026, and it is built in the same pull request.** Everything in it is made up.

- **Android's own style:** Android and HiOS draw the buttons, so they are plain text buttons, and their look can differ. At most three fit, and icons on them are not shown.
- **No category picker (owner):** a payment can be in any category. Android allows three buttons and has no simple full list, so the two category buttons tried first are removed. The category is picked in Loopd.
- **A shop is remembered (N1, owner):** the first payment at a shop is **orange**, "New shop · pick a category", with only **Review**. Once it is saved with a category in Loopd, the next payment at that shop is **green** and shows only the category, for example "Snacks", with **Looks Good**, **Review** and **Delete**. Each shop has its own category, so many shops can share one. The last category chosen for a shop is used, and Review changes it for one that is different. Nothing is saved until the owner confirms. A shop is matched by the name in the SMS, so the same shop under two names is learned twice. In the app, a payment with no category can still be saved as Misc.
- **The tick is on the card, not the button (owner's canvas comment, 30 Nov 2026):** the button says only **Looks Good**, and the tick is in the green circle. "as last time" is removed.
- **A big circle, no coloured background (owner's canvas comment, 30 Nov 2026):** the soft coloured panels tried first are removed. A large circle on the right says what it is: **orange with !** needs Review, **green with ✓** is ready, and what is not spending has its own icon and colour (below). The icons are dark on bright circles, the same in both themes. The words say it too, so it never depends on colour alone. The circle is Android's own large icon (`setLargeIcon`), so no custom layout is needed. The phone's theme colours the card, Android draws the buttons, and the button colours are only a hint it may ignore. **On the lock screen (N5) the circle and its icon are smaller** (owner's canvas comment, 30 Nov 2026): 36 px and 20 px, instead of 52 px and 30 px. Android sets the space for a large icon, so the lock screen's own version draws a smaller circle with clear space around it. That version shows only when the phone hides sensitive content. When it shows all content, Android uses the normal notification, with the normal circle. How HiOS shows the circle is checked on the phone. The group (N4) has no circle, but each payment in it does.
- **Remembering shops:** saving from the Review Inbox, or with By shop, already remembered the shop's category (`merchant_memory`). **Three gaps fixed in this part:** (1) Looks Good with no category saves Misc and also remembers it, which would wrongly turn the next one green. Misc never counts as a known category here, and a Misc the owner did not pick is not remembered. (2) After a rename in Review, the category is remembered only under the new name, so the next SMS does not match. Remember it under the name in the SMS. (3) Changing the category later in Money must update what the shop remembers.
- **One tap, no message after (owner):** Looks Good saves the payment and Delete removes it from the inbox, without opening Loopd. The notification goes away, with no "Saved" or "Deleted" message and no Undo. A saved payment can be changed or deleted in Money.
- **Something to answer (N2):** an unclear payment, "Self transfer?" or "Card bill?" has only **Review**, which opens that question in Loopd. Nothing can be saved from the notification. **Changed 3 Dec 2026 (round 19):** "Is this you?" also has **Yes, self transfer**. **Changed 6 Dec 2026 (owner):** every payment notification, to review too, has **Delete** after **Review**; on "Self transfer?" it takes both messages, like Dismiss in Loopd. The canvas still shows Review alone.
- **Not spending (N3, owner):** money in, ATM cash, and a sure self transfer or card bill also notify, with **Dismiss** and **Review**. There is never a Looks Good. No message follows Dismiss.
- **Icons for what is not spending (N3):** the owner's canvas comment (30 Nov 2026, "change it") did not say what was wrong. **This answer was approved with the rest:** the same grey "i" on all four is replaced with a blue down arrow for money in, a sky blue banknote for ATM cash (Cash's colour), blue arrows for a self transfer, and a violet card for a card bill (Credit Card's colour). Every title starts with the amount, as for payments, for example "₹45,000 · Money received", and routes use an arrow ("Savings → Primary").
- **More than one (N4):** grouped. Tapping the group opens the Review Inbox. There is no Looks Good all.
- **Lock screen (N5, owner):** it shows the amount and shop. If the phone hides sensitive content, it shows nothing else. If the phone shows all content, Android can also show the account, category and buttons. Every button that changes something needs the phone to be unlocked first.
- **App lock (owner):** on an unlocked phone, the details and all the buttons work even with App lock on. Review opens Loopd, which asks for the lock.
- **Always the same as the inbox:** if a second SMS makes a payment a self transfer, or it is dealt with in the app, its notification changes or goes away. Saving uses the same check as the app, so an old notification can't save something that is no longer ready.
- **Opening Loopd clears them (owner, 30 Nov 2026):** once Loopd is open and unlocked, every payment notification goes away, however it was opened. The payments still wait on Today and in the Review Inbox, and are not announced again. While App lock is asking, nothing is cleared or counted as seen.
- **No notification** for payments brought in by the first import, or while Loopd is on the screen, where Today shows the card.
- **Show on the lock screen? (N6, owner's phone test, 30 Nov 2026; in the app):** notifications were allowed, but HiOS kept them off the lock screen until the owner turned that on in its settings. Android has no question for this, and Loopd can't turn it on or reliably tell whether it is on. So right after the owner taps Allow on Loopd's own question, a sheet explains it and what others could then see, with **Not now** and **Open settings** (`NoticeSetup.dc.html`). It is shown once on each phone, and never over another sheet. **Not for someone who had already allowed notifications (owner, 30 Nov 2026):** they may have set this up already, and Loopd can't check. Closing it any other way counts as Not now.
- **Permission (owner, 30 Nov 2026):** asked once, when SMS detection is on and Loopd is open and unlocked, so also for someone who already has it on. If it is refused, payments still wait in the Review Inbox.
- **HiOS limit (ADR 0007):** when Loopd is frozen in recent apps, it does not receive the SMS broadcast, so the notification can't arrive on time. The payment still reaches the inbox the next time Loopd runs, if its SMS has not been deleted. The owner agreed on 17 Nov 2026 to try closing Loopd's process shortly after it leaves the screen. That is tested on the phone, with its effect on opening speed, before it is kept.

## Review round 12: pairs and Not a payment (30 Nov 2026)

Designed for Phase 3 (screens S7 to S10), one component, `ReviewPairs.dc.html`, with a view: list, transfer, unsure or ignore. The owner approved both rules on 30 Nov 2026, and the code is in the same pull request. Numbers, names and messages are made up.

- **Between your accounts (S7):** a section above the banks. Each row is one pair: two messages with the same amount, within 3 days, in two different saved accounts (owner, 21 Nov 2026). It shows where the money went ("Primary → Kiwi") and why the two were paired. A pair is never part of Looks Good all or By shop.
- **A sure pair (S8):** a card bill told by both the bank and the card, or a transfer whose two messages have the same reference number. It has **Dismiss**; opening it shows both halves.
- **An unsure pair (S9):** an own transfer where only the amount and the days match. Paying a shop ₹500 and getting ₹500 from a friend the next day looks the same, so it gets one orange **Review** and no quick Dismiss. A bill the bank did not name as one, but the card did, is also unsure ("Card bill?"). If more than one message could be the other half, nothing is paired, and the payment gets an orange Review ("A payment, or a self transfer?") instead of a green tick.
- **Keep separate** (first named Not a pair) shows the two messages separately again, and they are not paired again. **Dismiss both** has one Undo.
- **Not a payment (S10):** opened from "Not a payment · ignore messages like this" in Transaction details (2b). "Like this" means the same sender and the same words; only numbers and dates may differ. Who was paid never differs, so a UPI id or a payee's phone number must match exactly: ignoring one `paytmqr…@paytm` message does not hide other shops. It shows the pattern, and how many other waiting messages match, before anything is ignored. Only a hash of the pattern is kept. There is no list of ignored patterns: Undo is the only way back.
- **Also counted as one:** Today's badge, the Review Inbox badge and the SMS setup summary (S4b), which has a "Between your accounts" row when pairs were found. Today shows the newest one first, whether it is a payment or a self transfer.
- **After the owner's first test (30 Nov 2026):** the word "pair" was confusing, so the screens say **Self transfer**, "two SMS shown as one" and **Keep separate**. Today has its own card (**S11**): the two banks with an arrow between them, "Both accounts are yours, so this is not spending.", **Details** and **Dismiss**. It has no category and no Looks Good. An unsure one has an orange border, a question and one orange **Review**. The inbox rows and the opened sheet show the same two banks. A money-in message dismissed earlier still counts as the other half, shown as "dismissed", and is used for one transfer only.

### Second test of round 12: your name (30 Nov 2026)

This replaces the "Between your accounts" section, its rows, and the words "pair", "Keep separate" and "Dismiss both" above. Every name and number in the mockups is made up.

- **Why:** the owner's bank sends one SMS for a transfer to themselves. It names the person ("to ASHA KUMAR") but not the account, and no second SMS came. So there is nothing to pair, and the name is the only clue.
- **10o redrawn (owner's canvas comment, 30 Nov 2026; in the app):** the name form is a bottom sheet instead of a card in the middle. A new logo and "Loopd" are centred in the space above it. In the app it is part of the screen, so it can't be closed without a name, and the logo is hidden when there is no room for it, such as with the keyboard open on a small phone. **The logo is chosen (owner, 30 Nov 2026):** option A, one line that loops into a handwritten l and ends in a green dot, on a #3B5BDB tile. It is on its own board (`LogoOptions.dc.html`) and on 10o. The other options are removed. The owner agreed (30 Nov 2026) to use it as the Android app icon, with a one-colour version for themed icons, and on Android's opening screen. The iOS icon has not changed.
- **Your name (10o):** asked once, on the first open, over the rising icons of 10n-b with nothing about the lock. The form is on a card, so no icon passes behind the words (now the sheet above). The note says to use the real name, as the bank writes it, not a nickname and not only a surname. **Continue** needs a name in English letters. It can be changed in More › You › Your name, and what waits is then checked again. It stays on the phone.
- **Today header (owner chose option B, 30 Nov 2026; in the app):** "Hi Asha" is the large title, on one line with the two round buttons, because the tab bar already says Today. A waving hand is between "Hi" and the name (owner, 30 Nov 2026). It is an icon, not an emoji, in the title's colour: white in dark mode, and dark in light mode, where white could not be seen. A screen reader hears only "Hi Asha". It uses the first word that is not an initial, and a long name ends with "…". Below it are a smaller "Today", the month, and **this week**, Monday to Sunday as in Money: each day's number, with its short name below. Today is white on the logo's blue, because green, orange and red already mean something. No day can be tapped. When a week covers two months, the month shown is today's. This replaces the date above the title (review round 1). Today moves to the new day at midnight and when Loopd is opened again. The other option, one date card, was not chosen, so its board is removed. Screens 1 and S11 show the new header.
- **Matching:** whole words, in any order, ignoring case, titles and initials. One shared word is enough to ask, because a name given as "Asha" matches only part of "ASHA KUMAR". **Even a full match is never sure:** someone else can have the same name, so only the owner can confirm it.
- **Review Inbox (S7):** one simple **Self transfer** section above the banks, with the route from one bank to the other. When the SMS names only a person, that name takes the second bank's place, with "Part of your name" or "Matches your name". Card bills are in the same section, and its title says so.
- **Actions:** sure has **Dismiss**. Found by name has the red bin and an orange **Review**. Only the amount matches has **Review** alone, because deleting it would take two messages, and one may be a real payment. There is no green tick, because green saves and a self transfer saves nothing.
- **Review** asks one question: **Yes, a self transfer** (nothing is saved) or **No, it's a payment** (it goes back under its bank and is never asked about again). Both have Undo.
- **S12 asks for the To bank (owner, 30 Nov 2026; in the app):** the SMS names no bank, so To starts as a dashed "?" and "Which bank?". The choices are the owner's other saved bank accounts, with the bank and last four digits, never the one it was sent from. **Another bank was removed** (owner, 30 Nov 2026). Nothing is picked for you, and **Yes, a self transfer** works only after one is picked. Nothing goes to the ledger. The pick answers for that one message only and is not saved (owner, 30 Nov 2026). With no other bank saved, one **Add bank** button opens the Add sheet, and the new bank can then be picked. A long bank name is shortened before the last four digits. The row in S7 and the card in S11 still show the name. **Changed 3 Dec 2026 (round 20):** nothing is picked, and Yes works at once.
- **S13 uses the same sheet for a card bill (owner, 30 Nov 2026; in the app):** when a bank's SMS says card bill but not which card, and no card SMS pairs with it, To is "Which card?" and the choices are the saved credit cards only. **Yes, a card bill** works only after one is picked. It is not spending, and nothing goes to the ledger. There is no I lent it here. With no card saved, one **Add card** button opens the Add sheet. If the new card pairs the bill with the card's own SMS, the sheet shows both, and Yes dismisses both. **Changed 3 Dec 2026 (round 20):** nothing is picked, and Yes works at once.
- **Lent (S12 and S14; owner, 30 Nov 2026; in the app):** the "No" answer on S12 is split into **No, a payment** and **No, I lent it**. A lent payment stays in the Review Inbox in its own **Lent** section, last, and is never spending. It is not counted as New, is not on Today, and cannot be saved with Looks Good or from the form. Ignoring messages like it leaves it alone. **Not lent** asks about it again, and both have Undo. It is not a loan record: that is Lending (Phase 4), which takes these over. Only S12 offers it for now. Income, borrowing and repaying your own loan are not included.
- **Money in with no name (owner, 30 Nov 2026; in the app):** rows and Today's card say "From" and the sender's name, or "From Unknown" when the SMS names nobody. A code, a branch or another word is never shown as the name. The notification shows no name and still says "Money received".
- **Today's card (S11)** is the usual card, with the route in place of the bank strip, and no category or Looks Good.
- **A bank with no nickname is named once.** The card said "Indian Bank · Indian Bank", because a blank nickname falls back to the bank's name.

## Review round 11: SMS setup (28 and 29 Nov 2026)

Designed for Phase 3 (screens S1 to S4), one component, `SmsSetup.dc.html`, with a step: allow, blocked, import or done. It is a sheet like the backup sheets, opened when SMS detection is turned on in More.

- **Allow (S1):** "Turn on SMS capture" with three promises: read on this phone only (no internet), nothing is saved until Looks Good, OTPs and offers are skipped and OTP text is never kept. Green **Allow SMS access**.
- **Restricted settings (S2):** the personal build is installed from a file, so Android refuses SMS the first time (ADR 0007). Three numbered steps: Open app info, ⋮ then Allow restricted settings, come back and Try again. A blue note says the option only shows after this first refusal. **Try again** and blue **Open app info**.
- **Bring in recent payments (S3):** the current month by name, for example **November** (default; owner, 29 Nov 2026: the name, not "This month"), Last 3 months, or Only new messages. "Expenses you already typed in are matched, not added twice." **Bring them in** shows a progress bar ("Reading 640 of 1,162 messages").
- **Payments found, first try (S4a):** "48 payments found", then three tiles: 41 ready to confirm (green), 5 need a look (orange), 2 not spending. A note that HiOS may pause Loopd, so a card can arrive a little after its SMS (ADR 0013).
- **Payments found, by bank (S4b, chosen by the owner, 29 Nov 2026):** **By bank**, one row per bank with its mini card, accounts and cards, count, and a small orange dot when something in it needs a look (owner, 29 Nov 2026: a dot is enough). Tapping a bank opens S5 filtered to it.
- **Button name** (owner, 29 Nov 2026): "Review 48" is now **Open**, centred and green like the sheet's other main buttons (it opens the Review Inbox), because Review is the orange button for one unclear item.
- **Fits the sheet** (owner, 29 Nov 2026): the grab handle and the bottom padding always show; when the bank list is long it scrolls inside the sheet.
- **Review Inbox after an import (S5, owner, 29 Nov 2026):** with many cards at once, payments are grouped **by bank**. Filter chips at the top (All, then each bank with its colour and count). Each bank is one section: mini card, name, "16 payments · ₹14,567", a small orange dot when something needs a look (owner, 29 Nov 2026), then compact rows. Rows that need a look come first with an orange **Review**, then not-spending rows with **Dismiss**, then ready rows with a green tick (Looks Good). A section shows three rows, then "Show all 16 from YES BANK". Tapping a row opens the transaction details. The Undo toast sits at the top. The everyday Review Inbox (screen 2, a few new cards a day) keeps its stacked cards.
- The split bar with its legend was tried on S4b and removed (owner, 29 Nov 2026). S4a stays on the canvas, not chosen.
- Setup opens only from More › SMS detection; there is no Today card for it (owner, 29 Nov 2026).
- Numbers are made up.
- **By shop (S6, owner, 29 Nov 2026):** a By bank | By shop switch under the title. By shop lists each shop paid more than once (such as "SATHYA D · 4 payments · 1–15 Nov · Misc", with the banks it was paid from and the total). **Pick category for all 4** shows the categories, with Cancel to close them; one tap saves every ready payment of that shop with it, with one Undo, and Loopd remembers it for that shop's next payments. Unclear ones from the shop stay, with a line saying how many.
- **Looks Good all** (owner, 29 Nov 2026): a bank with two or more ready payments has a green "Looks Good all 14" button under its header. One tap saves all its ready ones, with one Undo; unclear and not-spending ones stay. Nothing is saved without a tap, and money sent to a person still asks (it may be a loan, Phase 4).
- **Delete on an unclear row** (owner, 29 Nov 2026): next to its orange Review, a small red bin deletes it from the inbox without opening it, with Undo. Not-spending rows keep Dismiss; Transaction details keeps Delete from inbox.
- **Built** in the same pull request as this design (owner, 29 Nov 2026: design and code together): `lib/features/review/`. Today's review stack and the Transaction details form (screen 2b, the expense form in review mode) are built with it. Delete in the form is the red outlined button at the end, not the header icon the old mockup shows (owner, 21 Nov 2026).

## Phase 2 close-out fixes (28 Nov 2026)

Drawings brought in line with what was built and with spend only:

- **A5, A6:** the Bank row has its small arrow and opens the searchable bank list; the last four digits are a field; the SMS line updates as you type; digits used by another account of the same kind show the red error note.
- **Review Inbox (2):** the ATM card no longer moves money to Cash in hand (see round 10).
- **Money tab (5a, 5c):** the Cash mini card reads "Paid in cash", as in the app, and its corner label is **CASH**, not "IN HAND" (owner, 28 Nov 2026; app changed too).
- The **Cash in hand** and **Update cash** notes in "Update after the owner's answers" and "Phase 2, part 2" are history: round 10 replaced them.

## Review round 10: spend only and the Accounts wallet (23 Nov 2026)

Designed for Phase 2, part 8 (screens A1 to A12). This replaces the Accounts and cards sheet (screen 4) and the balance, income, transfer and card bill screens tried during this review.

- **Spend only** (owner): Loopd records spending. It keeps no bank balances and no Cash in hand, and has no income, transfer, card bill or Update cash screens, because a bank balance typed by hand would not stay in step with the real bank.
- **Wallet (A1):** credit cards, bank accounts and Cash in one stack, each showing what it spent this month. The cards deal in one by one when the sheet opens.
- **Bill spend and the bank seal (owner, 10 Dec 2026; built in code, not drawn on the canvas):** a credit card with a billing date shows what it spent on the bill running now, from the day after its last billing date up to today, billing date included, the same days as its bill on Today. Its tag reads "Since 6 Nov" in place of "Credit card", the opened card says "Spent since 6 Nov", and View expenses lists that bill. A card without a billing date, and Cash, still show this month. A bank account shows no amount on its face. In its place sits a round hologram seal in soft rainbow foil with a ₹ in the bank's colour, at the heart of an engraved rosette of fine waving rings, as on a banknote; the rosette replaces the dot grid. The opened bank account still shows its month's spending. The banner keeps the month's total.
- **Cards and accounts apart (owner, 7 Dec 2026):** the wallet shows three stacks, **Cards** (credit cards), **Accounts** (bank accounts) and **Cash**, each under its own small title, with space between and 16 px above the first title. The titles step aside with the other cards when one is opened.
- **Banner:** the T1 design in soft periwinkle (`#E3E6FF`), with "Accounts & cards", the month's total and three pastel cards that fan open.
- **Card looks:** a credit card has a gold chip, tap-to-pay waves and soft circles. A bank account has a bank icon and a fading dot grid. Cash is sky blue with a dashed border.
- **Opening a card (A2 to A4):** the card moves to the top while the others slide down and fade away, leaving none below it. Then the spending tile with its ring, the bill due tile and the actions rise in. Back plays this in reverse: the content fades, the card comes down, and the others return to their places.
- **Actions:** View expenses opens the Show all expenses sheet (5c) for that account. Details opens A5 or A6. Cash has no details.
- **Details (A5, A6):** nickname, bank, last four digits, bill due date for a card, default and Remove. The Bank row opens the same searchable list as Add account. Digits already used by another account of the same kind are blocked. Past expenses stay on the account and show the new details (owner, 24 Nov 2026).
- **Bill due date (A7, A8):** an optional day from 1 to 31 on each card; a shorter month uses its last day. The reminder comes at 9:00 am on the due date every month and is built in Phase 5.
- **Refunds (A9 to A12):** added from Edit expense, which lists them and opens each one (owner, 31 Dec 2026), or opened from a green refund in the Money list when its purchase is in another month. A refund lowers the month of its purchase. Deleting an expense that has refunds lists them and asks Keep or Delete all, and Undo brings them all back.
- **Delete** (owner): no icon in the header of an edit page. A red outlined button at the end of the form says what it deletes.
- **Other bank SMS** (owner): ATM, transfer, salary and card bill messages come to the Review Inbox, to dismiss or correct. The Review mockup's ATM card was redrawn on 28 Nov 2026: an ATM chip, "Not spending. Dismiss it, or Correct it if it was a payment.", and Correct and Dismiss buttons. The full Phase 3 design may refine it.
- **Email is not used.** Reading mail needs the internet, and Loopd has no internet permission.

## Review round 9: app lock (21 Nov 2026)

Designed for Phase 2, part 7 (screens 10m and 10n), one component, `AppLock.dc.html`, with a mode (settings or locked) and a background (glow or icons).

- **App lock (10m)** is a sheet from More → App lock that fits its content: "Fingerprint, face or your phone's PIN to open Loopd.", a **Lock Loopd** switch whose line says what it does ("On · asks after 1 min away"), then **Lock again after Loopd is away for: Now · 1 min · 5 min · 15 min**, with 1 min the default. Turning it on asks for the fingerprint or PIN once, to be sure it works.
- **Recent apps and screenshots** (owner, 21 Nov 2026): only while App lock is on, Loopd is hidden in the recent-apps view and screenshots are blocked; a blue note on the sheet says so. With App lock off, screenshots work.
- **Loopd is locked (10n-b, chosen by the owner):** a paper-light background with a faint dot grid (deep charcoal in dark mode), and a dozen of Loopd's own line icons (₹, wallet, card, train ticket, note, task tick, shield, calendar), each in a soft tile in its module's colour, rising slowly and tilting a little, fading in at the bottom and out at the top, each at its own speed (16 to 26 seconds). On top: the floating blue lock tile, "Loopd is locked", "Unlock with your fingerprint, face or PIN." and a blue **Unlock** button; the phone's prompt also opens by itself. A failed try says "Not recognised. Try again, or use your PIN." Everything holds still when the phone asks for less motion. The first option (10n, blurred colour shapes and slow rings) stays on the canvas, not chosen.
- It asks when Loopd starts fresh and when you come back after the chosen time; background work (reminders, SMS, backups) carries on while it is locked. The lock guards opening the app; it is not the encryption (ADR 0009).

## Review round 8: backup sheets (18 Nov 2026)

Designed for Phase 2, part 6 (screens 10i to 10l), around the Backup & restore page (10f, unchanged). All four are one component, `BackupSheet.dc.html`, with a mode: setup, restore, change or forgot. They are ordinary sheets that fit their content (no empty space; the keyboard lifts them), with 8 px between the title and the description, and no close button: swipe down or press back.

- **Set up backup (10i):** passphrase and "Type it again", each with a show button; two live checks that turn green, "At least 12 characters" and "Both match"; **Choose a folder** opens the phone's folder picker and then shows the folder with Change; a note that the passphrase is never stored, can be reset on this phone with fingerprint or PIN, and is needed on a new phone; green **Turn on and back up now**, enabled only when both checks pass and a folder is chosen.
- **Restore from a backup (10j):** the chosen file (name, date, size, parts) with Change; the backup's passphrase; a red note that restoring replaces everything, and that what is on the phone stays until the restore is checked; red **Replace with this backup**. It then ticks off five steps (unlocked, all parts checked, restored into a safe area, money and data checked, switched over) and ends with **Restart Loopd**. A wrong passphrase shows "That passphrase doesn't open this backup." in the red error box. Restore has no "Forgot" link: a backup always needs the passphrase it was made with.
- **Change passphrase (10k):** opened from Change on the Passphrase row. Current, new and again, with the same checks; **Forgot it?**; a note that older backups still need the old passphrase; green **Change and back up** makes a fresh backup at once (a new backup key, ADR 0011).
- **Forgot passphrase (10l):** opened from Forgot it?, on this phone only. "Confirm it's you" with Check (fingerprint, face or PIN), then the new passphrase; a note that older backups still need the old one. The backup key is re-wrapped, so new backups use the new passphrase (ADR 0011).
- **Back up now reads the backup back before it says "Backed up", and only the last three backups are kept** (owner, 18 Nov 2026; moved from Phase 7 to Phase 2).
- Built in three pull requests: 6a setup and Back up now, 6b restore, 6c change and forgotten passphrase.

## Review round 7: the Money tab (18 Nov 2026)

Designed for Phase 2, part 5 (screens 5a, 5b and 5c) and reviewed in two rounds. The numbers are the made-up November from Today (₹19,070 so far).

- **Header:** the title "Money", a round wallet button that opens the Accounts and cards sheet, and the Expenses | Lending segments. The chosen segment fills with its module colour: Expenses in Money green, Lending in amber. Lending is designed and built in Phase 4; until then its segment says "Lending is built in Phase 4".
- **Period:** Day | Week | Month pills (the chosen one in Money green) and ‹ › to step through earlier periods; › is faded on the current one.
- **Total card:** "Spent in November", the total, then the UPI / Credit Card / Cash bar with each amount. A method with ₹0 is left out of both the bar and the amounts.
- **Refunds always count in the purchase month** (owner, 18 Nov 2026, replacing the switch chosen on 17 Nov): a refund lowers the month its purchase was in, so totals never move between months. A failed payment reversed later by the bank is the same: once confirmed, the reversal cancels the original. In the list, a refund sits on the day it came back, in green ("+₹2,499"), tagged "Counts in Oct" when its purchase was in an earlier month.
- **Spent from:** a row of mini cards in each bank's colour, one per account and card plus Cash, each with the period's total. Tapping one filters everything below it ("Spent in November from Kiwi", "Categories · Kiwi", "Expenses · Kiwi"); tapping it again or Show all clears it.
- **Categories:** the top five with tile, amount, a bar and the share of the total; **Show all N** opens screen 5b.
- **Expenses:** newest first, grouped by day with each day's total; each row has the category tile, the shop, a dot in the method colour with how it was paid ("UPI · Primary", "Kiwi · UPI QR", "Cash"), and the amount. Tapping one opens the expense sheet as **Edit expense**. The app loads more as you scroll; **Show all N** opens screen 5c.
- **Show all (5b, 5c):** one tall sheet with two views, Categories and Expenses. The title, then "November 2026 · 6 categories", then the chosen account or card as a card (or "All accounts and cards"; since round 24, the metal card with "Spent in November"), then the full list. No close button, as on the category sheet: swipe it down or press back.
- No hint texts ("tap one to filter", "tap one to edit") on the screen.

## Phase 2, part 2: Accounts and cards (18 Nov 2026)

> **Replaced in part:** the Cash in hand, Update cash and ATM rows below are history. Since round 10 (spend only, 23 Nov 2026) Loopd keeps no Cash in hand.

Built from screens 4, 4b and 4c, with these additions the mockups do not show:

- **The section above the cash card is titled "Cash"**, not "Cash in hand" (owner, 18 Nov 2026), because the amount on its right ("₹255 in Nov") is this month's cash spending, while the card shows the balance.
- **Negative amounts** put the minus after the ₹: ₹−305, not −₹305 (owner, 18 Nov 2026).
- **A sheet, not a page** (owner, 18 Nov 2026; the mockup draws screen 4 as a full page). It opens from the Accounts and cards row in More, which shows no count (the mockup's "4 · 5" is dropped), and Today and the Money tab will open the same sheet (`showAccountsSheet`). It is a tall sheet over the whole app, tab bar included, with a title, the subtitle and a Close button instead of Back. It keeps one height from the start and shows its list only once everything has loaded, so nothing jumps into place. Close it to switch tabs, so More always comes back as More. The Add, Update cash and account sheets open on top of it.
- **Every sheet opens over the tab bar** (owner, 18 Nov 2026), wherever it is opened from, so no sheet stays behind on a tab you left.
- **Cash in hand before the first count:** the card shows ₹0 and "Count your wallet to set it" (owner, 18 Nov 2026). The line under the amount shows the newer of the last count ("Counted 18 Nov") and the last money in from a bank ("₹2,000 from ATM · 12 Nov"). A cash expense does not change that line.
- **Update cash** (named Update count in the mockup; owner, 18 Nov 2026): a sheet with one large amount field and a plain Save. Before saving it shows what Loopd has and that the count replaces it ("₹150 less than Loopd has. Your count replaces it; the difference is not spending."). There is no adjustment (owner, 18 Nov 2026).
- **Tapping an account or card:** a small sheet with its bank, digits and sender code, "Make default" and a red "Remove". Remove asks once more and says the past expenses stay under the name.
- **Add sheet:** the last four digits are required; the nickname is optional and falls back to the bank's name. The default switch starts off, even for the first one (owner, 18 Nov 2026). The type switch slides its coloured half across to the tapped side. Searching "sbi" finds "State Bank of India (SBI)". A missing bank is offered as a coloured "Add “Zeta Bank” as a new bank" row; once chosen, its card is grey and a soft strip says its SMS are not linked yet but expenses can be added by hand. A listed bank gets the same strip in the sheet's colour, naming its sender code. The arrow and a tap outside a field put the keyboard away. The last four digits must be new among bank accounts, and separately among cards, whatever the bank (owner, 18 Nov 2026): as soon as four digits that are taken are typed, a red line says "Primary already ends ••2210. Each bank account needs its own last four digits." and Add stays off. A bank account and a card may share digits. Form errors use one shared look, `LoopdErrorNote` (owner, 18 Nov 2026): a soft red box with a red border and an error icon on the left.
- **Empty sections:** with no accounts or cards, only the dashed Add button shows, and the section total is hidden.
- **Default on a credit card:** a solid white "Default" pill next to the nickname, in the card's colour, so it shows on any bank colour (owner, 18 Nov 2026).
- **Capture button:** steps aside while any sheet or dialog is open, on every tab (owner, 18 Nov 2026). **Changed 6 Dec 2026 (owner):** on Money it opens Add expense, or Lend money while Lending shows (on a person's page, for that person); on Travel it opens Add trip. Today, Planner and More keep the capture sheet with every choice.
- **Toasts** ("Added Savings", "Cash in hand is now ₹2,350") slide down at the top of the screen, under the status bar, over pages and sheets alike (owner, 18 Nov 2026). The Review mockup's toast with Undo sits at the bottom; when the Review Inbox is built (Phase 3) it moves to the top too.

## Phase 2, part 7: app lock (21 Nov 2026)

Built from screens 10m and 10n-b (`AppLock.dc.html`, round 9):

- **More → App lock** shows On or Off and opens the sheet. Turning it on first checks that the phone has a fingerprint, face or screen lock ("Your phone has no screen lock yet…" otherwise) and asks for it once; a cancelled check leaves it off.
- **Loopd is locked** covers the whole app, sheets and toasts included; nothing underneath can be touched or read aloud. The check opens by itself when Loopd starts locked; after that, Unlock asks again.
- **When it asks:** on a fresh start, and on coming back after the chosen time away (Now, 1, 5 or 15 minutes). Screens Loopd opens itself (the folder picker, the fingerprint prompt) do not count as time away, so picking a backup folder never locks you out.
- **Recent apps and screenshots:** hidden and blocked only while App lock is on (Android's `FLAG_SECURE`, and no recents screenshot).
- **The lock screen** is built from vectors and Flutter animation: the dot-grid paper, the rising module icons and the bobbing tile. A soft halo of the paper sits behind the words, so a passing icon never makes them hard to read. Everything holds still when the phone asks for less motion.

## Phase 2, part 6c: the passphrase (20 Nov 2026)

Built from screens 10k and 10l, one sheet with two views, opened from Change on the Passphrase row of Backup & restore:

- **Change passphrase (10k):** current passphrase, Forgot it? (on the left, under the box), new passphrase and Type it again with the two green checks. A wrong current passphrase shows "That isn't your current passphrase." in the red error box. **Change and back up** makes a new backup key with the new passphrase and, as soon as the sheet closes, a fresh backup with it (ADR 0011). Older backups still need the old passphrase.
- **Forgot your passphrase (10l):** the back arrow, or the phone's back, returns to Change. "Confirm it's you" with **Check** opens the phone's own fingerprint, face or PIN prompt; the new passphrase boxes appear only after it passes. **Save new passphrase** wraps the same backup key with the new passphrase, so new backups use it; backups made before still need the old one. The check counts for two minutes and for one reset only.

## Phase 2, part 6b: restore (20 Nov 2026)

Built from screen 10j, opened from Restore from a backup file on the Backup & restore sheet:

- **Choosing:** the backups in the backup folder are listed newest first and the newest is chosen, shown as its file name and "Backed up Sun 15 Nov, 02:00 · 43.6 MB · 1 part". **Change** lists every backup and offers Another folder. On a new phone (no backup folder yet) the sheet first asks to **Choose the folder with your backups**; a folder with none says so.
- **Passphrase of this backup**, the red note, and the red **Replace with this backup**. A wrong passphrase shows "That passphrase doesn't open this backup." in the red error box; a backup made by a newer Loopd, or one that fails its checks, says so too, and nothing changes.
- **The five steps** tick off as they finish. The last reads **Ready to switch over** rather than the mockup's "Switched over": the restored data is checked, re-encrypted with this phone's key and left ready, and Loopd switches it in when it starts again. **Restart Loopd** does that. The old data is moved aside first and deleted only once the restored data opens; if it does not open, the old data comes straight back. The sheet cannot be closed while a restore runs.
- A backup from another phone does not bring that phone's backup folder with it; backup is set up again on this one.

## Phase 2, part 6a: backup (19 Nov 2026)

Built from screens 10f (Backup & restore) and 10i (Set up backup), with these changes:

- **Backup & restore is a tall sheet, not a page** (owner, 19 Nov 2026; the mockup draws 10f as a page). More opens it, like Accounts and cards: it covers the whole app, tab bar included, and has no back or close button; swipe it down or press back. Set up backup opens on top of it. **Changed 6 Dec 2026 (owner):** it is only as tall as what it holds, like the other backup sheets, and scrolls when that is more than the screen.
- **Before setup** the blue card says "Backups are off" with **Set up backup**; Save to, the weekly switch, the passphrase and what is inside appear once backup is set up.
- **Back up now** steps through Copying your data, Encrypting it into the folder, Reading it back to check it and Keeping the last 3, then the card turns green: "Backed up just now". After seven days it is blue again with "A backup is due". A failure shows in the red error box, and a failed run leaves no files in the folder.
- **What is inside** shows the last backup's size as "Money, notes and tasks" until the Vault and tickets arrive.
- **One backup is two files** in the folder: the index (`.lpdb`) and its part (`.lpdp`); a large backup has more parts. With the last three kept, the folder holds at most six of Loopd's files, and Loopd never touches anything else there.
- The weekly switch stays off with "Comes in Phase 8" (Phase 7 before 8 Dec 2026) (its battery and charging conditions are still to decide); Restore and Change passphrase say they come in the next update (parts 6b and 6c). **The weekly switch works from Phase 8, part 4:** see "Phase 8, part 4".

## Phase 2, part 4: expense categories (18 Nov 2026)

Built from screens 10c and 10d (`CategorySheet.dc.html`, expense mode), with these additions:

- **One tall sheet** opened from the Expense categories row in More (the row no longer says "Phase 2"). The list, New category and Edit category are views of the same sheet, with a back arrow to the list, as in the mockup. The phone's back button also returns from the form to the list. **There is no close (X) button** (owner, 18 Nov 2026): swipe the sheet down, or press back on the list. Tapping a row opens it as **Edit category** (rename, recolour or change the icon; from 8 Dec 2026 a default category cannot be renamed), with "Save changes", faded until something changes.
- **Most spent first (owner, 7 Dec 2026):** the list is ordered by this month's spending, highest first. Categories with nothing spent keep their usual order after them, so a new one still goes last.
- **The icons are drawn from the mockup's own paths**, so they match it exactly.
- **No two categories share a colour or an icon** (owner, 18 Nov 2026), and the categories table enforces it. The icons grow from twelve to **twenty-five** (phone, car, plane, film, book, graduation cap, paw, dumbbell, scissors, Wi-Fi, lightning, shirt and Misc's dots, drawn in the mockup's style), and the palette from eight to **twenty-five colours**, one for each icon. New category shows only the colours and icons no category has; Edit category also shows its own. So there are **at most twenty-five categories**; the limit is the number of icons. Four defaults that shared a colour moved to new ones: Fun, Rent, Subscriptions and Gifts.
- **Misc** is a default category (grey, three dots), last in the list on an existing install. It is where a deleted category's expenses go unless the owner picks another.
- **Deleting categories** (owner, 18 Nov 2026): only categories the owner added can be deleted; the defaults always stay. **Gifts is no longer a default** (owner, 2 Dec 2026), so there are twelve. It is removed from an install where no expense uses it, and otherwise stays as the owner's own category.
  - Below the list, beside New category, a red round delete button starts choosing; so does a long press on a category you added, and Edit category of one you added has a red delete button in its header.
  - While choosing, the title is "Delete categories". The categories you added shake (tick circle and tile, about four degrees each way with a small hop; still when the phone asks for less motion) and show a red tick circle; the defaults are faded with "Default". The bottom button reads "Delete 2 categories".
  - A short sheet then asks "Delete 2 categories?" with one line, "3 expenses will move to Misc.", which follows the chip chosen under "Move to" (every remaining category; Misc first chosen), and "Keep" or "Delete". Without expenses the line is "No expenses to move."
  - Each moved expense and refund is saved as an edit, as if recategorised by hand. The toast says "Deleted Tea · expenses moved to Misc". The deleted category's name, colour and icon are free again.
  - At the limit, the note "You have 25 categories, the most there can be. Delete one you added to make room." shows at the bottom, and the button reads **Delete categories** instead of New category. The expense form's "+ New" says the same in a toast.
- **Names** are required, at most 20 letters, and unique ignoring case and spaces: typing one already used shows "You already have a category called Food." in the red error box, and the button stays faded. A new category starts on the first free colour and the first free icon, and goes last in the list.
- **A renamed category keeps its past expenses.**
- **The expense form** ends its category grid with a dashed "+ New" chip. It opens New category on its own (no list, no back arrow); adding it returns to the form with the new category chosen. The number pad closes first; once New category is fully up, the name field opens the letter keyboard; back on the form no keyboard is open, and the amount is kept (owner, 18 Nov 2026).

## Phase 2, part 3: the expense form (18 Nov 2026)

Built from screens 3, 3b and 3c (`AddExpense.dc.html`, add mode), with these changes:

- **A tall sheet, not a page** (owner, 18 Nov 2026), like Accounts and cards: a title with Close on the right instead of the mockup's centred title and X on the left. It covers the tab bar, keeps one height from the start and draws the form only once the accounts, cards, Cash in hand and categories have loaded. The capture sheet's Expense shortcut closes the capture sheet and opens this one.
- **Save** sits under a hairline at the bottom of the sheet and stays above the keyboard. It reads "Save ₹250" once an amount is typed and stays faded until there is an amount, an account or card, and a category.
- **The account or card** starts on the default; with no default and only one account, on that one; otherwise nothing is chosen until you tap one. With none at all, the list is replaced by a line ("No bank accounts yet. UPI is paid from one.") and the dashed Add button, which opens the Add sheet on top.
- **Category** shows every category in the three-column grid (the mockup shows six); the category sheet arrives in part 4. Nothing is chosen at first. A long name, such as Subscriptions, shrinks a little to fit.
- **Date and time** reads "Today, 10:29 am", "Yesterday, 9:15 pm" or "13 Nov, 10:29 am", and opens the date picker, then the time picker. A time still to come is refused with a red note.
- **The amount** is grouped as you type (1,23,456), with at most two decimals.
- **Default pill** (owner, 18 Nov 2026): the same pill as on Accounts and cards, green for a bank account and violet for a card, instead of the mockup's grey tag. On the chosen row, whose background is already that tint, the pill sits on the plain surface so it still shows. An account removed since an expense was saved shows a grey "Removed" pill.
- **Undo:** after a save, a toast at the top says "Saved ₹250 · Food" with Undo for four seconds. Editing an expense (the same sheet, titled "Edit expense") adds a red delete button next to Close; Delete has Undo too. Expenses are opened for editing from the Money tab's list once it is built (part 5).

## Review of the Phase 1 screens (17 Nov 2026)

Changed in the app and on the canvas (version 57), with nothing else on the canvas changed:

| Feedback | Change |
| --- | --- |
| SMS detection hint did not match the mockup | The app uses the mockup's text: "Turns bank messages into cards to confirm" |
| More tiles | App: the large faint picture sits off the bottom-right corner as in the mockup (120 px, 14% white), a shield for Vault and a timer for Screen time; the small icons stay a folder with a star (Vault) and an hourglass (Screen time). Canvas: Vault's small icon is now the folder with a star instead of the padlock |
| Capture sheet: the input's border and button were missing | App: the input has a visible border, and the Save button sits under it, faded until the assistant understands typed text (Phase 10) |
| Task shortcut colour looked like Expense green | Rose was tried and rejected; from three options in the gallery the owner chose **blue**: `#60A5FA` dark, `#1D4ED8` light, tints `rgba(96,165,250,0.16)` and `#DBEAFE` (canvas version 60) |

Canvas version 58 brings the component review into the mockups too: Today's review stack shows two clear 10 px edges (94% and 88% wide, the back one at 75%), and "Back up now" on the Backup & restore page has the cloud-upload icon and fades to 40% while a backup runs (the faded disabled look). The capture sheet's input border is green in the app, as in the mockup. The Task colour is blue (canvas version 60). The capture button stays on every tab (owner confirmed).
