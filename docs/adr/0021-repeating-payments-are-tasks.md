# 0021 Repeating payments are tasks with an amount

Status: Accepted (Phase 12, part 1, 26 Dec 2026). The screens are group 25 on the canvas (rounds 52 to 54).

## Context

The owner wants to see what is coming and what is still to pay: rent, a prepaid recharge every 84 days, a premium every 3 months, a subscription, a SIP. Each payment made is an ordinary expense, which only the ledger engine may write (ADR 0006), and it must never count twice. Tasks already have a due date, repeats, reminders, a Completed list and a card on Today.

## Decision

- **A payment is a task with an amount** (`tasks.amount_paise`, database version 31), in the same table, engine and screens. A task without one works as before.
- **It is never money.** Only the expense counts. `core/planner` writes no money: it asks `LedgerEngine` whether an expense is still there.
- **The link is written first.** Paid gives the payment the id its expense will be saved with (`linkExpense`), then opens the expense form with that id. The payment closes when an expense with that id exists, so a stop in between loses nothing. Only one Paid form is open at a time (`PaidExpenses.isPaying`), so a double tap, or the reminder's Paid over an open form, cannot save the same payment twice. Closing the form without saving leaves the payment open.
- **`PaidExpenses` keeps the two the same.** It watches the ledger: the expense saved closes the payment, the expense deleted or undone, from anywhere, opens it, and the expense brought back closes it again.
- **More repeats:** yearly, every so many days, and every so many months, beside daily, weekly and monthly. Every so many days counts from the due date, or from the day it was paid or done if that is later. The others stay on their date, and the 29th to 31st come back after a shorter month.
- **One time at a time.** Paid and Skip move a payment to the next date only, even if that has passed, so a second missed month still shows. A ticked task still jumps past today.
- **A closed time is a copy,** as for tasks: `repeat_of` points back at the payment. One closed without an expense was skipped.
- **The category last paid with** is kept on the payment, for its icon and to fill in the next form. Neither it nor the expense id is a foreign key: a category may be removed, and the id is written before the expense is.

## Matching a saved expense (PR B, 26 Dec 2026)

- **Rules, not state.** `planMatches` works out from the open payments and the saved expenses what closes and what to ask, after every change to either. Only answers are stored: on the payment `shop_key` and `amount_varies` (from Yes), and `payment_refusals` for the expenses that are not a payment (No or Neither). Database version 32.
- **It uses the same link.** A match gives the payment that expense's id, so deleting the expense, or Undo, opens it as before. One expense closes one payment.
- **Only confirmed expenses are matched,** so nothing detected is saved by it. That covers Looks Good, the form, and an expense typed by hand.
- **Sure or asked.** The same shop and amount close it. One of the two asks; a payment whose amount changes closes at its own shop, unless the owner buys other things there. With more than one fitting payment, it asks which.
- **What was paid** is kept on the closed time (`paid_paise`) beside what was expected, so opening it again restores the expected amount.
- **One payment told twice** is ADR 0007's side: a waiting message that may be saved already is asked about (`InboxView.same`), and Yes keeps it as evidence.

## "Repeat?" and debits still to come (PR C, 26 Dec 2026)

- **Questions are worked out, not stored,** by `repeatQuestions` from two years of spending. Only answers are stored (`repeat_answers`): when "Yes" or "No" was tapped, for the three a day, and the shops never to ask about. Database version 33.
- **A changing amount** expects `usualPaise`, the middle of the last three paid. What was paid before "Yes" is kept on the payment (`earlier_paise`), as those expenses are not linked to it. Deleting an expense works it out again.
- **A debit the bank tells of is information** (`bank_debits`), never a task, an expense or an inbox item, so it can have no reminder and no Paid. `placeBankDebits` puts each one in one place: on the payment it is about, or on a row of its own. That is what keeps it from counting twice.
- **What pays a payment is worked out, not saved** (`PaidFromRules`, 2 Jan 2027): the card the bank named, or else the account of the last expense it was paid with. Only the card in the bank's message is kept (`card_code`, `card_last4`, version 41), so renaming or removing an account changes the line at once.
- **`PaidExpenses.agenda` is what screens show.** `TasksEngine.tasks` leaves out the bank's own rows, so reminders never see them.
- **The same debit told twice** is the same shop within 3 days, with the same reference, or the same amount when there is none. It is kept for 60 days after its date, so an old message read again adds nothing.

## Alternatives considered

- **Saving the bank's debit as a task.** Every list, reminder and total would need to leave it out, and the owner did not confirm it.

- **Storing each question.** It would need clearing whenever the expense, the payment or another match changed. Worked out each time, it is never out of date.

- **A table and engine of its own for payments.** It would repeat the due dates, repeats, reminders and lists, and Today would need to join two sources.
- **Saving the expense from Paid directly, with Undo.** Fewer taps, but the amount, the account and the category often need a look, and nothing is saved without the owner's confirmation.
- **Closing the payment when the form returns.** A stop between the two saves would leave a paid payment open, and deleting the expense later would leave it closed.

## Consequences

- Looks Good on a notification runs without the app: the payment closes when Loopd next opens.
- Deleting an old expense opens its old time again, on its own, with no repeat.
- Backups include payments, as they are in the same database.
- Not Yet Verified: everything on the owner's phone, and iOS.
