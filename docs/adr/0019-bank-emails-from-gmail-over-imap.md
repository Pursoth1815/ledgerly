# 0019 Bank emails fetched from Gmail over IMAP

Status: Accepted (owner, 8 Dec 2026). Supersedes ADR 0018. Screens approved on 8 Dec 2026 (round 30, E7 to E11); not built yet.

## Context

ADR 0018 read bank alert emails from the notification Gmail shows. Built as Phase 6, part 2 (#94), it did not hold up in the owner's phone tests on 8 Dec 2026:

- With Gmail and Loopd closed and the phone unlocked, the email became a card. With the phone locked, Gmail showed no notification, so Loopd had nothing to read.
- When Gmail had another of the owner's accounts open, no notification came for the alert address.
- Read-only `adb` checks found that HiOS kills Gmail when it is swiped from Recent apps ("remove task app with kill"). Gmail was already exempt from standby and on the doze whitelist, and its mail channels were on. Turning off "Manage app if unused" and pinning Gmail made it work some of the time, not every time.

Whether a notification appears is up to Gmail and HiOS, so Loopd cannot make it reliable. The owner asked for a different way and for the notification reader to be removed, keeping the email parsing (parts 3 and 4).

## Decision

The owner chose to let Loopd fetch the bank emails itself (8 Dec 2026):

- **Sign-in: a Gmail app password**, one per mailbox. The owner makes it in their Google Account (it needs 2-Step Verification) and pastes it into Loopd once. Each mailbox is one of the alert emails saved on the accounts and cards (part 1).
- **When: each time Loopd opens or comes back to the screen**, plus a **Check now** button. Nothing runs in the background: HiOS would freeze it (ADR 0013), and Loopd still closes as before, so payment SMS keep arriving live (ADR 0007).
- **What: only emails that arrive after the mailbox is connected.** Older emails are never fetched, so a payment already caught by SMS or pasted does not come again.
- **Read-only.** Loopd opens the mailbox with `EXAMINE` and fetches with `BODY.PEEK`, so it never marks an email read, moves it, deletes it or sends anything.
- **Only bank alerts.** Loopd asks Gmail to search for mail from the banks' alert addresses, and fetches only those. Other mail is never downloaded. The folder is Gmail's All Mail, so a bank email that a Gmail filter skipped from the inbox is still found.
- Each email goes through `parseEmail` and the Review Inbox as in parts 3 and 4: a card to confirm, never saved silently, kept once with its SMS twin, and never announced as a payment notification.

### The internet permission

- **Only the personal build asks for `INTERNET`.** The store build stays offline, with no IMAP code (ADR 0017).
- The IMAP client is Kotlin in the personal flavour's own source set, with its library as a `personalImplementation` dependency. Dart still has no networking package (`docs/architecture.md`, rule 7).
- It connects only to `imap.gmail.com` on port 993, over TLS with the normal certificate checks. Cleartext traffic is off. No other host, no server of Loopd's own, no analytics, and no AI service.
- `tool/check_apk_permissions.sh` changes with the build: the personal release APK may ask for `INTERNET`, and the store release APK still may not.

### The app password

- Kept encrypted on the phone with a Keystore-protected key (ADR 0009), never in the database text, a log, a backup or the export. After a restore or a new phone, each mailbox asks for its app password again.
- Never shown after it is saved. **Disconnect** forgets it at once; the owner can also remove the app password in their Google Account, which stops Loopd too.

### What Loopd remembers per mailbox

The address, the encrypted app password, All Mail's `UIDVALIDITY`, the last UID read, when it was last checked and the last error. On connect, the next UID becomes the starting point, so only later emails are read. If `UIDVALIDITY` changes, the starting point is reset to the newest UID and nothing older is read. Every email also has the parser's identity hash, so it is never kept twice.

## Alternatives considered

- **Google sign-in with OAuth.** No password to paste, but reading Gmail is a restricted scope. Without Google's paid security review the app stays in testing mode, and its sign-in expires every 7 days.
- **Keep reading Gmail's notifications (ADR 0018).** Not reliable on HiOS (see Context).
- **Fetch in the background (WorkManager or an alarm).** HiOS freezes Loopd; an alarm clock every 30 minutes was already rejected in ADR 0018 for its icon.
- **Fetch the last 7 days on connect.** The owner chose new emails only: older payments may already be cards from SMS or paste, and duplicates would confuse.
- **A cloud server or Gmail's API with push.** Puts a key to the mailbox on a server; rejected in revision 3.4.

## Consequences

- The notification reader, its setup sheet (E1 to E5), the Bank emails switch and the spike listener are removed (`chore/remove-mail-notifications`). Schema 21's `email` source, `ingestEmails`, the alert email on accounts and cards, and the email parsing stay.
- New screens (round 30): the Bank emails row on More, the mailboxes sheet, connecting a mailbox with an app password, and its errors.
- Phase 6 needs network handling for the first time: a timeout, no internet, a wrong or removed app password, and Gmail refusing app passwords for the account. A failed check never blocks Loopd; it shows on the mailbox and is tried again next time.
- The proposal's guardrail changes: the personal build may connect to the owner's own Gmail, read-only, for bank alert emails only (revision 3.5, `CLAUDE.md`).
- Only Gmail for now, because the owner's alert addresses are Gmail. Outlook and others need OAuth, which is not planned.

## Risks

- Google may stop app passwords for IMAP. Then bank emails stop, and paste or share (part 4) is the fallback. The choice returns to the owner.
- A bank may change the address it sends alerts from. Its emails are then not searched for until the list is updated.
- An email arrives only when Loopd is opened, as before; payments of ₹500 and more still get a live card from their SMS.

## Not Yet Verified

- Everything above on the owner's phone: connecting, the fetch time on mobile data, a check while HiOS freezes Loopd mid-fetch, and SMS still arriving live afterwards.
- Gmail's wording of each error (wrong password, app passwords not allowed).
- iOS: not built. The store build and iOS have no internet.
