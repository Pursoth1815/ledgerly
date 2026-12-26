# 0021 Repeating payments are tasks with an amount

Status: Accepted (Phase 12, part 1, 26 Dec 2026). The screens are group 25 on the canvas (rounds 52 to 54).

## Context

The owner wants to see what is coming and what is still to pay: rent, a prepaid recharge every 84 days, electricity every 2 months, a yearly premium, a SIP. Each payment made is an ordinary expense, which only the ledger engine may write (ADR 0006), and it must never count twice. Tasks already have a due date, repeats, reminders, a Completed list and a card on Today.

## Decision

- **A payment is a task with an amount** (`tasks.amount_paise`, database version 31), in the same table, engine and screens. A task without one works as before.
- **It is never money.** Only the expense counts. `core/planner` writes no money: it asks `LedgerEngine` whether an expense is still there.
- **The link is written first.** Paid gives the payment the id its expense will be saved with (`linkExpense`), then opens the expense form with that id. The payment closes when an expense with that id exists, so a stop in between loses nothing. Only one Paid form is open at a time (`PaidExpenses.isPaying`), so a double tap, or the reminder's Paid over an open form, cannot save the same payment twice. Closing the form without saving leaves the payment open.
- **`PaidExpenses` keeps the two the same.** It watches the ledger: the expense saved closes the payment, the expense deleted or undone, from anywhere, opens it, and the expense brought back closes it again.
- **More repeats:** yearly, every so many days, and every so many months, beside daily, weekly and monthly. Every so many days counts from the due date, or from the day it was paid or done if that is later. The others stay on their date, and the 29th to 31st come back after a shorter month.
- **One time at a time.** Paid and Skip move a payment to the next date only, even if that has passed, so a second missed month still shows. A ticked task still jumps past today.
- **A closed time is a copy,** as for tasks: `repeat_of` points back at the payment. One closed without an expense was skipped.
- **The category last paid with** is kept on the payment, for its icon and to fill in the next form. Neither it nor the expense id is a foreign key: a category may be removed, and the id is written before the expense is.

## Alternatives considered

- **A table and engine of its own for payments.** It would repeat the due dates, repeats, reminders and lists, and Today would need to join two sources.
- **Saving the expense from Paid directly, with Undo.** Fewer taps, but the amount, the account and the category often need a look, and nothing is saved without the owner's confirmation.
- **Closing the payment when the form returns.** A stop between the two saves would leave a paid payment open, and deleting the expense later would leave it closed.

## Consequences

- The matching of detected payments (the next pull request) can close a payment by the same link.
- Deleting an old expense opens its old time again, on its own, with no repeat.
- Backups include payments, as they are in the same database.
- Not Yet Verified: everything on the owner's phone, and iOS.
