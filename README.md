# Loopd

A personal, Android-first app that turns bank and ticket SMS into cards you confirm, and keeps money, lending, travel, notes, tasks and documents in one place. It works fully offline: the app has no internet permission and no server.

## Status

Phases 0 to 5 are done. Expenses, accounts and cards, backup, app lock, SMS capture, the Review Inbox, payment notifications, lending and travel tickets with reminders are built. Next is Phase 6, bank alert emails read from the mail app's notification. Planner, Vault, Screen time and the assistant are not built yet.

| Item | Where |
| --- | --- |
| Product plan (revision 3.4) | [Personal App — Product Proposal & Phased Roadmap.md](Personal%20App%20—%20Product%20Proposal%20&%20Phased%20Roadmap.md) |
| Mockups and the design review record | [docs/mockups](docs/mockups/README.md) |
| Postponed and removed features | [TO-DO.md](TO-DO.md) |
| Decisions and open points | [proposal-status.md](proposal-status.md) |
| Rules for working on this repository | [CLAUDE.md](CLAUDE.md) |
| Architecture and decision records | [docs/architecture.md](docs/architecture.md), [docs/adr](docs/adr/README.md) |

Next step: the design of Phase 5 (Travel), and the open notification problems in [proposal-status.md](proposal-status.md). See [docs/architecture.md](docs/architecture.md) for how the code is organised.

## What it does

This is the full plan. Status, above, says what is built.

| Tab | What is in it |
| --- | --- |
| Today | Detected items waiting for confirmation, trips this week, tasks, money lent to friends, spending, screen time, backup nudge |
| Money | Expenses (UPI, Credit Card or Cash), accounts and cards, lending |
| Travel | Train and bus trips, ticket details, a countdown reminder 2 hours before departure, then the ticket on the lock screen 15 minutes before |
| Planner | Notes and tasks |
| More | Document Vault, screen time, and settings |

## Platform

- Android 15 (API 35) and later. Built and tested on Android.
- iOS keeps compiling, but nothing on it is verified, because there is no iPhone to test on.

## Tech

Flutter with Riverpod 3 and go_router; Drift on SQLCipher; Tink for keys and file encryption, with keys protected by the Android Keystore; Kotlin in the app's Android project, reached through Pigeon. Decisions are in [docs/adr](docs/adr/README.md).

## Workflow

Every change goes on its own branch. Nothing is committed or pushed until the owner has checked the changes and approved them; then it reaches `develop` through a pull request that the owner reviews and merges. `production` receives merges from `develop` at release points. See [CLAUDE.md](CLAUDE.md).
