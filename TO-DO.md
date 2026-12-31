# TO-DO.md

Postponed features for the personal app (Loopd).

Nothing in this file is part of the roadmap. No phase allocates time to it. An item moves into the plan only when you decide to schedule it.

Last updated: 2026-12-30

## Postponed

### 1. Multi-device sync
- **What:** Keep the same data on more than one device.
- **Why it waits:** Needs user accounts, a server and conflict handling. The app is single-device and fully offline by design.
- **Before starting:** Decide whether a server and its running cost are acceptable. The database already uses UUID keys, so no re-keying is needed.

### 2. Google Play release
- **What:** Publish a store build.
- **Why it waits:** SMS access on Play needs the "SMS-based money management" exception, which is reviewed case by case and is not assumed. Usage access also needs store review and disclosures.
- **Before starting:** The store flavour without SMS code exists from Phase 0. Write a privacy policy and complete the permission declarations.

### 3. iOS verification on a real iPhone
- **What:** Run and verify every feature currently marked "Not Yet Verified" or "Coming Soon".
- **Why it waits:** No iPhone is available.
- **Covers:** Reminders and their actions, the 64-pending-notification scheduler, sharing into the app (Swift share extension), the app-switcher cover screen, biometric lock, file import, home-screen widgets (Swift).

### 4. iOS Shortcuts bridge for bank messages
- **What:** A user-made Shortcuts automation that passes a matching message's text to the app, which then shows the usual transaction card.
- **Why it waits:** Cannot be built or verified without an iPhone. It is set up by the user and is not automatic SMS detection.

### 5. Journey chip in the status bar (Android 16 Live Updates)
- **What:** A live chip and lock-screen card while a journey is under way.
- **Why it waits:** Needs Android 16. Your Tecno Pova Curve 5G runs Android 16 (HiOS 16.3, confirmed 17 Nov 2026), so it is possible; it waits until you schedule it. The final ticket notification already meets the requirement. Not chosen for Phase 12 (26 Dec 2026); HiOS may not show these chips, so it is tried on the phone first.

### 6. App timers or a focus mode in Digital Wellbeing
- **What:** Limits or blocking on top of the usage figures.
- **Why it waits:** Needs heavier permissions (accessibility or overlay control) and is a separate feature.

### 7. Images and rich formatting in notes
- **What:** Pictures, headings and styled text inside notes.
- **Why it waits:** Notes are plain text first to stay fast and simple.

### 8. About screen
- **What:** A screen in More with the version, the privacy promise and the iOS status.
- **Why it waits:** Not needed yet (owner's decision in the design review, 16 Nov 2026). The README covers it meanwhile.

### 9. Ideas from 19 December 2026
- **What:** The last price paid at a shop, shown in Add expense; a bill photo on an expense; no-spend days; a wishlist that opens Add expense when you buy; a spending calendar; one plain line on Today from fixed rules; a category's own page.
- **Why it waits:** Suggested for Phase 12, not chosen (owner, 26 Dec 2026).

### 10. Home-screen widgets
- **What:** Next trip, today's tasks and this month's spending on the home screen.
- **Why it waits:** Notifications, reminders and Today already do their work, and a widget shows its figures outside App lock (owner, 30 Dec 2026).

## Removed, not postponed

These are out of scope and must not come back under another name:

- Payment hand-off to Google Pay or other payment apps
- Google Sheets as a live backend
- PNR scraping
- Paid booking APIs
- Custom keyboard
- Interest calculations
- Unsupported SMS access techniques (notification scraping, accessibility reading). Reading Gmail's notifications for bank emails was allowed on 8 Dec 2026, then removed the same day because it was not reliable (ADR 0019). Bank emails are fetched from Gmail instead (Phase 6)
- Paid AI integrations and any cloud AI dependency (including a proxy, API keys, usage metering)
- Global Search
- Parser Health and Reminder Health screens
- Automatic saving of detected transactions without confirmation
- A 30-minute final travel reminder, and clearing the ticket notification by the clock
- Archived accounts and cards
- Folders in Notes
- Due dates and overdue states in Lending
- "Choose" pickers and a disabled Looks Good on unclear review cards
- On-device AI text features (ML Kit GenAI proofreading, rewriting, summarising), declined on 16 Nov 2026
- Fixed clock times for travel reminders, and a travel reminder time setting (stages follow the departure time)
- Travel reminders at 24, 12 and 3 hours before departure, replaced by one reminder with a countdown 2 hours before (owner, 7 Dec 2026)
- Bank and card balances, opening and verified balances, and Cash in hand with Update cash (spend only, 23 Nov 2026)
- Income, own-transfer, ATM and card bill entries (spend only, 23 Nov 2026)
- "Not a payment · ignore messages like this" in Transaction details, and its sheet (S10), replaced by Lent this? (owner, 10 Dec 2026)
- The Ask section on the + sheet: three ready questions with a preview of the answer (owner, 19 Dec 2026). Questions are typed in the line instead
- Budgets: monthly and category limits with alerts (owner, 19 Dec 2026). Spending trends show how spending changes instead
- Bank statement CSV import (owner, 19 Dec 2026)
- Investments: a section with what was put in, by month and by fund or scheme (owner, 26 Dec 2026). A SIP, PLI or APY is only a repeating payment in the Agenda
- Job mail alerts from Gmail (owner, 29 Dec 2026). The background test failed: the phone runs most checks only when Loopd is opened
- The floating bubble over other apps (owner, 30 Dec 2026): it needs an overlay permission and a permanent notification. Add expense is in the menu on Loopd's icon instead
- A hotspot card with a QR code (owner, 30 Dec 2026): Android's hotspot settings can usually show one already
- One photo a day, a picture diary with a month calendar (owner, 31 Dec 2026), dropped before any drawing

## Moved into the plan

- Tracking money you owe, and reading a ticket's details from its PDF, are in Phase 11 now (proposal revision 3.6), with spending trends, split a bill and shop history. Recurring items and upcoming debits moved to Phase 12 (revision 3.7) and are its part 1, repeating payments in the Agenda (revision 3.8).
- Where did I park and Decide for me were Phase 13, finished on 31 Dec 2026.
