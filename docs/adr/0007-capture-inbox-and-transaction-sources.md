# 0007 Capture inbox and transaction sources

Status: Accepted (16 Nov 2026)

## Context

Nothing detected is saved silently. One transaction can come from several SMS (a card bill pair, an own transfer), or gain evidence from one. Confirming twice must not create two transactions.

## Decision

- The capture inbox owns drafts, the SMS identity hash (unique index), merchant memory and `transaction_sources`.
- `transaction_sources`: `draft_id` is the primary key; `role` is `primary`, `pair_debit`, `pair_credit` or `evidence`, with a CHECK on the values.
- A partial unique index allows at most one primary, one pair_debit and one pair_credit per transaction:
  ```sql
  CREATE UNIQUE INDEX transaction_sources_one_role
    ON transaction_sources (transaction_id, role)
    WHERE role IN ('primary', 'pair_debit', 'pair_credit');
  ```
- "A single primary, or a pair, not both" spans several rows, so the engine checks it and the health check confirms it.
- A draft gets its future transaction id when it is created. Confirming is one database transaction: ledger entry, source link, draft marked confirmed.
- Features register confirm handlers in `app/`, so the inbox never depends on features.

## Phase 0B results (17 Nov 2026, Tecno Pova Curve 5G, Android 16, HiOS 16.3)

From the spike lab. Only counts, sender codes and timings were reported; no message text or numbers.

- **Install:** Google Play Protect blocked installing the personal build from a file, because it requests SMS permissions. Installing over USB (`adb`) worked. How the owner installs it is an open point.
- **Restricted settings:** Android refused the SMS permission ("App was denied access to SMS") until the owner turned on Settings › Apps › Loopd › ⋮ › Allow restricted settings. That option appears only after the first refusal. Walked through on the phone.
- **Inbox read:** 4,299 messages in 456 ms. In the last 90 days, 1,162 messages, of which 596 contain money words. Bank senders reduce to their six-letter codes, as expected; phone-number senders are reported only as `phone_number`.
- **Receiver with Loopd not running:** a new SMS arrived while the phone was locked. Android started Loopd, the receiver ran at once, and the expedited job opened the database and finished in 3 s. PASS.
- **Receiver with Loopd frozen by HiOS** (left in recent apps): the SMS broadcast was never delivered, not even after Loopd was unfrozen. Other apps that were not running received it.
- **Decision that follows:** the receiver is the fast path, not the only path. Each time Loopd runs (the app opens, a job or an alarm clock fires), it reads the inbox for messages newer than the last one it processed, deduplicated by the SMS identity hash. Because of this, nothing is missed; a card may appear later than the SMS.

## Alternatives considered

- One `source_draft_id` column on transactions: cannot represent pairs.

## Consequences

- Confirming from the app and from a notification at the same moment is safe.
- Pending: the pairing window; whether the original SMS text is kept after confirming.
- To try in Phase 3 (owner agreed, 17 Nov 2026): Loopd ends its own process a short while after it leaves the screen, so HiOS finds it not running rather than frozen, and new SMS are caught at once. This is tested on the phone for its effect on opening speed before it is kept. Only an idea, not a promise.
- Built instead (owner, 3 Dec 2026): Loopd ends its process only when it was started for background work (an SMS or a notification button) and no Loopd screen was opened, about 1 s after that work ends (ADR 0013, idle exit). A Loopd the owner opened is not closed, so opening speed does not change. Tested on the owner's phone (3 Dec 2026): it closed itself 2 to 4 s after each of three SMS and a notification button, and HiOS never froze it.
- The inbox catch-up keeps data safe: a money SMS still in the inbox always reaches the Review Inbox once Loopd runs. Only the timing depends on HiOS.

## Phase 3 build (29 Nov 2026)

- **Reading:** a new SMS starts the `sms.scan` job through `SmsReceiver` (personal build only). Loopd also reads the inbox each time it starts and each time it comes back to the screen (`app/sms_auto_scan.dart`), because HiOS freezes it. The scan reads every business message after its checkpoint (time and row id), a page at a time, and saves the checkpoint after each page. Messages from phone numbers never leave Kotlin.
- **Identity:** a 64-bit FNV-1a hash of the six-letter sender code and the text with spaces tidied, never the arrival time, so a copy sent again is still the same message. A payment with the same bank reference and amount is also kept once.
- **Matching:** the account or card comes from the sender code (with aliases: RBLCRD for RBL, seen on the owner's phone on 29 Dec 2026; SBICRD for SBI, Not Yet Verified) and the last four digits. A payment already typed in by hand (same account and amount within a day) gets the message as `evidence` and no new item.
- **Matching again** (owner, 29 Nov 2026): whenever an account or card is added, changed or removed, and after each scan, `rematch()` matches every waiting item again and fills in a shop's remembered category, so a payment read before its card was saved does not stay unknown.
- **States:** ready (Looks Good saves it), needs a look (unknown method, unknown digits, or sent to a person: one orange Review), not spending (ATM, money in, card bill: Dismiss). The text is removed on confirm and on dismiss.
- Notifications and paste or share were built on 30 Nov 2026 (below).

## Pairs and ignored messages (30 Nov 2026)

- **Pairs are worked out, not stored.** `pairUp()` (`core/capture_inbox/pairing.dart`) builds them from the waiting items each time, so they follow account changes and Undo. Only "Keep separate" is stored (`split_pairs`), and which arrival a dismissed pair used (`settled_with`). A pair saves nothing, so it makes no transaction and no `pair_debit` or `pair_credit` source.
- **Rule:** the same amount, received within 3 days, out of one saved bank account and into another saved account or card. The evidence is used in order: the same bank reference (at least six digits), the bank and the card both reporting the bill, then only the amount. The first two are sure; the third asks the owner. When either message has more than one match at a level, it is not paired at that level or below.
- **Nothing that may be a transfer is a one-tap save.** A payment left unpaired but with a possible other half needs a look. `confirm` without corrections and `confirmAll` check this in the engine, not only on the screen. `confirmAll` checks everything before it saves anything.
- **Repeats:** the two halves inside one bank can share the sender, reference and amount. A repeat must now also be the same kind and, for a card bill, the same method.
- **Ignored messages:** `smsPattern()` keeps the words and lets numbers, dates and masked digits differ. UPI ids, a phone number after "to" or "from", and codes of letters and digits together count as words. Only a hash of the sender and pattern is stored (`ignored_patterns`). Messages skipped while a pattern is ignored are not read again after Undo.
- **Limit:** if the money-out message is saved before the money-in message arrives, nothing links them afterwards.
- **Dismissed arrivals** (owner's test, 30 Nov 2026): money in that was dismissed on its own can still be the other half. Without it, the money-out message became a one-tap payment once its bank was added. `settled_with` uses each arrival once, so it never matches a later payment of the same amount. Items ignored as not a payment are deleted, not dismissed, so they are never a half.
- **Watchers need SQL of their own** (30 Nov 2026 bug): Drift shares one stream between equal SQL and ignores `readsFrom`. The inbox and the ledger both watched `SELECT 1`, so whichever started second only heard the first one's changes: Today kept a dismissed card, and totals could be out of date. Each now has its own SQL, and tests check both orders.
- **The owner's name** (30 Nov 2026): some banks name who was paid and not the account, and the other bank may send nothing. `matchOwnName()` compares whole words of the owner's name with that payee. A payment out of a bank account with at least one shared word becomes a pair whose `into` is null, with the evidence `yourName`. This evidence ranks below the same reference and both sides, and above the same amount. It is never sure, even on a full match, and never a one-tap save. Card purchases are not matched, because a shop can share the name. The name is in `app_settings` (`profile.name`), inside the encrypted database and its backups, and is never logged.
- **"It's a payment"** is stored in `split_pairs` as the same id twice. That item is never matched again, by name or amount. Rows with two different ids come from the first build of round 12 and still count.
- **A bill with one message** (owner, 30 Nov 2026): a `card_payment` from a bank, with no card message to pair it with, is a pair with no arriving half (`bankSays`). Like a match by name, it is never sure. The sheet asks which saved bank or card got the money. The answer is not stored, because nothing uses it later. The sheet follows the live view, because adding an account from it can complete the pair.
- **Lent** (schema v13, owner, 30 Nov 2026): `capture_drafts.lent_at` marks a pending item the owner said they lent. `pairUp()` keeps these apart (`InboxView.lent`). They are never counted or paired, and "ignore messages like this" skips them. The engine refuses to confirm one, even with corrections. They write nothing to the ledger until they are added to Lending (below). Their text is kept while they wait, like any pending item.

## Card bills paid through an app (30 Nov 2026)

- **What was wrong:** "Your YES Bank Credit Card XXXX-4417 bill of Rs. 8450.0 has been successfully paid via Kiwi" (made-up details) was read as a card purchase. It is now a `card_payment` told from the card's side, like the card's "payment received". If the message names a bank account, it is the bank's own message instead.
- **Which card:** the app may be the sender, and its sender ID is not known. When the text names a listed bank, the draft is stored with that bank's sender code, so matching, `rematch()` and the bank groups work as usual. Otherwise it keeps the real sender. The identity hash always uses the real sender, so messages kept before are still recognised.
- **The mark** is the draft's `channel`, `bill_app`, so the schema did not change. It stays in the inbox: `InboxItem` shows it as `isFromBillApp` and gives no channel, so a bill corrected into an expense never takes it to the ledger.
- **Told twice:** `billCopies()` (`core/capture_inbox/bill_copies.dart`) joins one app message and one card message for the same card and amount, received within the pair window. Before the card is saved, the bank and all four digits must match. Two of the same sort are two bills, and if more than one could match, none are joined. The message that came first is shown. If one was already dismissed or saved, it counts as the first. Pairs are worked out after this, so the bank's debit finds one other half, not two.
- **Answered together:** joining is worked out each time, like pairs. When the first message is dismissed, deleted or saved, the copy is closed, its text is removed, and its `settled_with` is set to the first one's id. Undo brings both back. A copy that comes after the answer is closed as it is read, or at the next `rematch()`, and is never announced. A copy never counts as an arrival.
- **Limits:** items read before this fix keep their old reading. If both messages were answered separately before their card was saved, they are not joined later.

## Names, digits and APY (30 Nov 2026)

- **Who sent money in** is read by its own code (`_sender`), not with the shop patterns, which took a branch after "at", a code after "Info" and "clearing" after "to". It reads the name in HDFC's "NEFT Cr-IFSC-NAME-…", or after "from" or "by". "From" and "by" count only in the sentence that says the money came, so "not done by you" or "by calling" is never a name. Nor is an amount, a way of paying, an account, a bank, a reference, or whoever it was "received by". With no name, `payee` is null and the screens show "From Unknown" (owner). A refund still names the shop.
- **Notifications** for money in show no name, so they still say "Money received", as approved.
- **Card digits** in brackets, such as `credit card (4417)`, or after the first digits, such as `4xxx4417`, are read. A message with fewer than four digits gives none, because the missing ones are never filled in.
- **A payment company's code** of two or three letters before a star is dropped: `RSP*LAKE FOODS` is LAKE FOODS. A longer word before the star is kept as part of the name.
- **APY** (Atal Pension Yojana) is never read, including a bank debit that says it is for APY (owner: leave it out completely). The letters alone are not enough, so a shop called APY is still spending. A bank debit that doesn't mention APY can't be recognised.
- Items read before this change keep their old name and digits.

## Accounts with three digits (1 Dec 2026)

- **What was wrong:** ICICI Bank's account SMS show only three digits. The parser left them out, so `_match` picked the bank's only account without comparing them, or none when there were two. Add bank account needed four digits, so an owner who knows only three could not save the account.
- **Reading:** `ParsedSms.last4` is still four digits or null. `shortDigits` has two or three, `digits` is whichever there is, and `digitsText` is the part that shows them. Short digits must be masked and next to an account word, or a card word when it isn't a bank account's message. They are skipped after "from" or "by" in money in, and after "to" in anything else, because that is the other side's account. They are used when they come before any four. Missing digits are never filled in. This replaces "a message with fewer than four digits gives none" above.
- **Matching** compares endings, as far as the shorter one goes (`sameEnding()`), at the same bank and for the same type. It chooses only when exactly one fits. Two digits also need the bank to have just one account or card of that type. With none, the old rule stays. A pasted message still needs four.
- **The question:** `InboxItem.maybeSaved` is worked out, not stored. It is true when no account was chosen but a saved one fits, so Review asks "Which account was it?" and doesn't say it isn't saved. `watchInboxChanges()` also reads the accounts, because a new one can change the question and nothing else.
- **Stored** in the same `last4` columns, which are text with no length check, so the schema is still v13. Joining an unsaved card's bill messages still needs all four digits. A pasted Kiwi bill is still compared by the digits its text has.
- **Read again:** `rematch()` reads the digits of each waiting item again while it has its text. What was dismissed has no text, and expenses in Money are never changed.
- **An example SMS** (`account_example.dart`): for a new bank account with three digits, `SmsScanner.findExample()` looks for the newest SMS from that bank in the last 90 days whose digits fit. It only reads. It saves nothing, doesn't move the checkpoint, and doesn't look when detection is off or not allowed. `checkPastedExample()` checks a pasted one, which must name the bank. The SMS of a card, a debit card or a card bill is not used, because its digits can be a card's. It doesn't teach Loopd a format, and Add works without it.
- **Limits:** if only one of two accounts with the same last three digits is saved, an SMS that shows three can't tell them apart. ICICI's real account debit SMS has not been seen, so its format is Not Yet Verified. An unmasked short number, such as "account ending 864", is not read. Dismissed items read before this change keep their old reading.

## Who a mandate was for (1 Dec 2026)

- **What was wrong:** an auto-debit SMS that says "towards mandate for" and a name was read as spending with no name, so it could be saved with one tap as a payment to an unknown shop. The owner found it on the phone.
- **Now** the name after "towards mandate for" is read, including a UPI, autopay or e-mandate. An amount, an account or a plain word such as "your" is never a name. A mandate that is only set up, or a debit that has not happened yet, is still skipped.
- Messages that are waiting or already saved keep the name they were read with.

## Debits that have not happened yet (1 Dec 2026)

- **What was wrong:** only "will be debited" and messages about something due were skipped. An SMS that said "to be debited", with no due date, was read as spending at a shop called "be debited", and could be saved with one tap.
- **Now** a money-out message is skipped when its first money-out word is still to come ("to be", "will be" or "shall be" debited, charged, deducted and so on). It is not skipped here when it also says the money was taken ("has been debited"), or when the first word is a finished payment, because a real payment can mention a later fee. The older skip words still apply first.
- **Paid standing instructions:** ICICI's message when the money is taken says "successfully processed payment of", which was skipped. It is now spending, and the shop is the name after "to Merchant". One that failed, a refund and a request are not spending, and a payment towards a credit card is a card bill. If the bank also sends its usual "spent" SMS for the same payment, the two share no reference, so both would wait in the inbox (not known yet).
- Nothing was kept for the future debit then. Since 26 Dec 2026 (Phase 12, part 1, PR C) the one wording seen, ICICI's for a card, is noted for the Agenda as information (`parseUpcomingDebit`, ADR 0021). It is still never an inbox item, and other wordings are skipped.
- Items that are waiting or already saved don't change.

## Bank transfers that ICICI calls InfoBIL (1 Dec 2026)

- **What was wrong:** a NEFT between the owner's own banks was "Card bill?", because ICICI's debit SMS says `InfoBIL*NEFT` and every InfoBIL was read as a card bill. What a bank calls a card bill is never joined to money into a bank account, so the credit SMS showed separately as money in.
- **Now** InfoBIL followed by NEFT, IMPS, RTGS or INFT is money out of the account. Any other InfoBIL is still a card bill. Only the NEFT wording has been seen in a real SMS.
- **"Acc"** is read like "Acct", so ICICI's `Acc XX864` gives the digits. Before, the account matched only when it was the bank's only one.
- **No new pairing rule.** These two messages share no reference, so they match by the same amount, 3 days and two saved accounts, and the owner is asked: "Self transfer?" It is never sure.
- **Limit:** the debit SMS doesn't say where the money went. Until the credit SMS comes, it is an ordinary payment that can be saved with one tap. If it is saved first, the two are not joined.
- Messages that are waiting keep the kind they were read with, so they are dismissed by hand.

## Loans and repayments (Phase 4, 1 Dec 2026)

- **`confirmLoan()`** saves money out as a loan, whether or not it was marked as lent. **`confirmRepayment()`** saves money in as a repayment. Like `confirm()`, each is one transaction, uses the item's own transaction id, adds its source, and removes the text. Undo brings the item back, under Lent if it was there, but not once something was paid back.
- **Lent or expense?** Money sent to a person is asked about first, wherever its Review is tapped (Today, the inbox or a notification). Closing the question changes nothing. `toPerson` is unchanged.
- **Money back?** (`matchRepayments()`): money in whose name matches someone who owes money, using the same name rule as self transfers. A whole name is better than part of one, and a tie suggests nobody. It is only a suggestion, worked out each time, and it is not shown in its bank's section too. Halves of pairs are left out.
- A name from a message is only offered, never filled in. Its account is filled in only when it matched a saved bank account.
- **Typed in by hand first:** the SMS of a loan or repayment is attached to it as evidence, as for an expense (same account, same amount, within a day).

## Pasted and shared messages (30 Nov 2026)

- **One path:** `readPasted()` reads the text and saves nothing. `addPasted()` reads it again and keeps it in one database transaction, through the same code as an SMS (`_keep`). An expense typed in by hand gets the message as evidence. The draft's `source` is `paste`, which the schema already allowed. Text over 1,600 characters is not read. The text is kept only while the item waits.
- **The bank comes from the text:** `bankNamedIn()` accepts exactly one listed bank, by its full name or the short name in brackets. South Indian Bank and UPI ids such as `asha@sbi` don't count. The account is matched only when the message names that bank **and** has four digits, because the only bank it names may be who was paid. `rematch()` follows the same rule. Otherwise it needs a look ("Which account was it?").
- **The same message, in either order:** a pasted message's identity is its text with an empty sender, which no SMS has. A new SMS is checked against that too. A pasted one is checked against the text with every listed sender and every sender kept so far. A Kiwi bill's real sender is not kept, so it is also checked by bank, digits and amount, which is all its text has. A forwarded copy with other words is known by its reference, if it has at least six digits.
- **Its own day:** pairs compare when messages came. A pasted one counts as coming on the date it gives, or now if it gives none.
- **Ignored patterns don't apply** to a pasted message, because the owner asked for it. With no sender there is no pattern, so "ignore messages like this" is hidden for it.
- **Never announced:** `detectedAfter()` leaves pasted items out.
- **Sharing:** Android can start the app that receives a share inside the sharing app's own task. `MainActivity` there would be a second engine and a second database writer (ADR 0013). `ShareActivity` takes the share instead, shows nothing, keeps the text in memory (`SharedText`) and opens the Loopd that is already there, with the same flags as a notification. The text is never put in an intent that Loopd sends. `SharedTextHost` takes it once Loopd is unlocked and opens the sheet. If Android ends Loopd before that, the text is lost and must be shared again. It is in both builds and needs no permission.
- **Limits:** one message at a time; with two, only the first amount is read. A message that was deleted from the inbox still counts as already in Loopd.

## Payment notifications (30 Nov 2026)

- **What one says** is worked out from the inbox each time (`payment_notices.dart`), never stored. Its `version` is a hash of its words and of what its buttons would act on.
- **A button acts only on what was shown.** The tap carries the item's id and the version. In one database transaction, the engine works out the current notification, and does nothing unless the version still matches and the action fits (Looks Good and Delete for a ready payment, Dismiss for what is not spending). Otherwise the current notification is shown again, so nothing looks saved that is not. Running it twice is safe.
- **Ready (green)** needs a known category that still exists. Misc does not count.
- **Announced once:** `notices.seen_until` (app settings) holds how far payments were announced or seen. It moves only after they are shown, so a job that is cut short announces them the next time. A first import, what is found while Loopd is on the screen, and what already waited when this was added are never announced. At most the 10 newest are announced at once.
- **Kept in step:** after each scan, each action and each change to the inbox in the app, what is showing is updated silently or removed. A swiped one never comes back by itself.
- **Seen in Loopd** (owner's test, 30 Nov 2026): `markSeen()` runs when Loopd is open and unlocked, and after its own scan, before anything slower. It moves `seen_until` on and clears every payment notification. `seen_until` never moves back, because the app and a background job can both save it; only a time left by a clock that was set back is replaced. A job that finds Loopd on the screen after showing something takes it away again.
- **A message found late is announced late.** When HiOS freezes Loopd, the next background check can announce an earlier message together with a new one. The notification keeps the time the SMS arrived.
- **Money back** (owner's test, 30 Nov 2026): a YES BANK dispute credit was read as a payment, because the old transaction came first in the text. A message that says the money **has already been** credited back, refunded or reversed is now money in, whatever comes first. One that only mentions a dispute, or a refund that may come later, is still read as before. Items already waiting keep their old reading.
- **What a shop remembers** was changed (owner, 30 Nov 2026): the category is kept under the name in the SMS, even after a rename. Misc saved only because none was chosen is not remembered. Changing the category of an SMS payment later in Money updates it (`learnCategory`).

## One payment told by who was paid and by the bank (26 Dec 2026)

- **A SIP or PLI message** says "received", but it is the owner's payment, so it is read as an auto-debit spend, like the APY message (12 Dec 2026): `ParsedSms.toldByReceiver`. It names no account, so the last one that payee was saved from is used, or the only bank account; otherwise Review asks. A SIP goes to Investments and a PLI premium to Insurance.
- **Stamp duty:** a fund tells a SIP without its 0.005%, while the bank takes whole rupees. The reader puts it back when that gives a whole rupee amount.
- **The bank's own debit** can come days later, or first. A waiting message of the same amount within 7 days of a saved expense asks "Is this the same payment?" when one of the two came from who was paid, or the expense was saved with Paid in the Agenda and has no message yet. Two bank messages are never asked about: they are two payments. Yes keeps the message as `evidence`; No stores the answer as "It's a payment" does.
- **Never one tap:** such an item is not ready, so Looks Good, its notification and Looks Good all cannot save it.
- **Limit:** the bank's own wording for a SIP or PLI debit has not been seen. It is asked about by its amount, whatever it says.

## A card refund is added from the inbox (29 Dec 2026)

- **One purchase or a choice:** `refundPurchases` gives the purchases on the same card, made before the refund, within 90 days, with enough left to refund. Exactly one of the same amount is offered for a slide (`InboxView.refunds`); otherwise the owner chooses. Loopd never picks between two.
- **`confirmRefund`** saves it as a refund of that purchase, or as money off the bill when it is not in Loopd. The SMS is linked to it like any payment's.
- **The notification** has Review and Delete, never Looks Good.
- **A payment on an account used for family** is confirmed as not the owner's spending, from every place that can save it.

## A sure self transfer is not asked about (31 Dec 2026)

- **Two cases only** (owner): both banks' messages give the same reference, or the message says the money went "to" one of the owner's own saved UPI IDs. The name alone or the amount alone still asks, and so does every card bill.
- **It is closed, not saved.** Nothing goes to the ledger. The money out is dismissed with the account it went to (`own_transfer_to`, database version 38), and the other bank's message goes with it, before or after. A message that names somebody else as the sender stays: a friend can send the same amount on the same day.
- **It is not hidden:** the Review Inbox shows a line for a week, with Undo. Undo makes it a payment that waits, and it is never closed by itself again.
- **When:** after messages or emails are read, and after an account is added or changed. It is not announced.
- **The ID is read from the message's text,** because who was paid can be cut at a dot or be the name the bank shows.
