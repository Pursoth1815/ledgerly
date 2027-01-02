# The full phone check (Phase 14, part 6)

**Next to run.** It was paused on 30 Dec 2026 for Phase 13, which was finished on 31 Dec 2026, so it now covers everything once.

Everything still Not Yet Verified, collected on 30 Dec 2026 from `proposal-status.md` and the ADRs, for the owner's Tecno (HiOS 16.3, Android 16). iOS is not in it: it stays Not Yet Verified or Coming Soon.

Each line ends as **Passed**, **Failed** (fixed, then tried again), or **Waiting** for a real event. Waiting lines do not hold up release 1.0. Results here never hold real names, amounts or digits.

## Already sure (30 Dec 2026)

| Check | Result | How we know |
| --- | --- | --- |
| Every database update on the owner's own data | Passed | Version 37 opens and shows the owner's data |
| Backup and restore with tickets, notes and Vault files | Passed | The restore drill, compared by the owner |
| Exact alarms, usage access, notifications and Battery: Unrestricted are allowed | Passed | Read from the phone |
| Background jobs are scheduled | Passed | Read from the phone. That they run is in session 5 |
| Today opens within 1.5 s; Money moves smoothly with 10,000 payments | Passed | Part 5 |
| Copying a link or answer from Loopd's icon menu | Passed | The owner, 27 Dec 2026 |
| A phone 320 wide (large display size) with 150% text | Passed in tests | The tab bar was cut by 16 px, an old known problem; fixed in this part |

## Used every day (the owner's word)

| # | Check | Result |
| --- | --- | --- |
| D1 | A payment SMS becomes a card by itself, with its notification | |
| D2 | The notification's own buttons | |
| D3 | Sliding a card right to save and left to delete | |
| D4 | Bank emails arrive from Gmail, and an SMS and its email show once | |
| D5 | Dues: lend, borrow, money received | |
| D6 | Split a bill | |
| D7 | Notes and the Agenda, with ticking | |
| D8 | App lock and Vault lock | |
| D9 | The + line understands what is typed | |

## Session 1: reminders (evening, about 10 minutes, and a look the next morning)

| # | Check | Result |
| --- | --- | --- |
| 1.1 | A task reminder comes on time with sound, Loopd closed and the phone locked | |
| 1.2 | Done on it ticks the task | |
| 1.3 | Snooze brings it back | |
| 1.4 | A reminder still comes after the phone was restarted, without opening Loopd | |
| 1.5 | A payment's reminder, and its Paid button | |
| 1.6 | Quiet hours hold a night reminder until 07:00 | |
| 1.7 | The daily summary comes at its time | |

## Session 2: sharing (about 10 minutes)

| # | Check | Result |
| --- | --- | --- |
| 2.1 | Text shared from another app opens Save to Loopd | |
| 2.2 | "Save to Loopd" in another app's text menu | |
| 2.3 | A bank message shared into Loopd, also while Loopd is locked | |
| 2.4 | A PDF or photo shared into the Vault | |
| 2.5 | A Vault document shared to another app opens there | |
| 2.6 | Make a task from a note's line | |
| 2.7 | An entry of the icon menu dragged to the home screen | |

## Session 3: the Vault, locks and logs (about 5 minutes)

| # | Check | Result |
| --- | --- | --- |
| 3.1 | A photo taken with the camera is saved in the Vault | |
| 3.2 | A screenshot inside the Vault is blocked | |
| 3.3 | Export logs shares its file | |
| 3.4 | TalkBack reads Today and Money, and opens a card | |

## Session 4: Screen time against Android's own (about 5 minutes)

| # | Check | Result |
| --- | --- | --- |
| 4.1 | Yesterday's total and the top three apps are close to Digital Wellbeing's | |
| 4.2 | Yesterday's unlocks are close | |
| 4.3 | A day from two weeks ago still shows | |

## New in Phase 13 (when you are out)

| # | Check | Result |
| --- | --- | --- |
| N1 | Parked here outside: how long it takes, and Open in Maps opens near the vehicle | |
| N2 | Parked here in a basement: a photo does it | |
| N3 | Decide for me's cards move smoothly, and the vibration comes with the answer | |
| N4 | Add expense in the menu on Loopd's icon | |

## Session 5: 24 hours on battery

| # | Check | Result |
| --- | --- | --- |
| 5.1 | From a full charge, 24 hours of normal use: Loopd in the background uses under 1% of the battery | |
| 5.2 | The log of that day: the daily Screen time job ran with Loopd closed, and no crash or freeze | |

Before the check, 2.5 hours on battery with much testing: 0.05% in the background, 0.3% on screen.

## Loopd Tester (after sessions 1 to 5)

| # | Check | Result |
| --- | --- | --- |
| T1 | A friend's phone (Android 15 or newer) installs it from the shared file | |
| T2 | Set up Loopd there: every switch ends on, or says why not | |
| T3 | Payment SMS and a ticket's reminder arrive there | |
| T4 | The friend's exported log reaches the owner | |

## Waiting for a real event

- **Payments:** a card refund SMS by itself; an RBL SMS and email together; ICICI's account debit, standing instruction and debit still to come; the next APY, SIP and PLI messages; the first alert email from Indian Bank and Federal Bank; an SBI card SMS.
- **Alarms:** a card bill, a document and a Tatkal ticket ringing on their real day, also after a restart.
- **Card bills:** the 11:30 am notification on a real due day, also after a restart; "Bill ready"; paid more than the bill.
- **Tickets:** a TNSTC journey-day SMS adding the bus number and conductor's phone; a booking by SMS; the train, bus and show notifications on a real journey; a real show's email, its picture, and its QR code at the door.
- **Planner:** the first real "Repeat?" question (January 2027 at the earliest).
- **Vault:** a document's reminder, a month before it expires.
- **Backup:** the weekly backup while charging with Loopd closed (due a week after the last one, so from 6 Jan 2027).
- **Logs:** a real crash or freeze in the log; the clean-up after 30 days (from 29 Jan 2027).
- **Icon:** each festival icon on its day (New Year on 1 Jan 2027 is the first) and its opening screen.
