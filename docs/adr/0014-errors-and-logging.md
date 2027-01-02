# 0014 Errors and logging with redaction

Status: Accepted (16 Nov 2026); the log on the phone added 30 Dec 2026 (Phase 14, part 4)

## Context

Logs must help find problems without ever holding money, account digits, names or message text.

## Decision

- A sealed `AppException` family in `lib/core/errors/`. Phase 0A has `KeyAccessException` and `DatabaseOpenException`; others are added when needed.
- Raw exceptions are converted at the data and platform edges, and screens map exceptions to words in one place.
- A result type is used only for expected outcomes, such as parser results and form validation.
- `package:logging` with events that carry safe fields only. Errors are logged as their type. Every line passes `redactSensitive` (amounts, runs of four or more digits, UPI ids). Lines go to the debug console in debug builds, and to the log on the phone in every build.
- **The log on the phone** is plain text files in Loopd's private folder (`logs/`), outside the database, so a database that can't open is still logged. There is one file a day for Dart and one for Kotlin, because each side writes alone. Files are kept for 30 days, stop growing at 512 KB, and are never in a backup.
- Only Loopd's own loggers are stored, not a package's. An error or crash nothing caught is stored as its type and its place in Loopd's code.
- **Caught errors are logged at a few central places** (owner, 30 Dec 2026), not at each of the hundred or so screens that catch one: every database transaction (`AppDatabase.transaction`), every provider (`LogObserver`), and `logEvent` in Kotlin for files, backups and keys. A catch that hides an unexpected failure logs it itself.
- **Errors stand apart** (owner, 2 Jan 2027): an event that failed, an uncaught error, a crash or a freeze is `ERROR`, whichever part it was in. It is known by the event's name when the log is read, so name such an event `…_failed`. They have their own row in Export logs and come first in the file, which says "ERRORS: none" when there are none.
- **Every start keeps a crash's cause:** `LoopdApp` opens the log with the process, also one started only for an alarm or a button.
- **What Android knows:** each start adds how Loopd ended before (froze, crashed in native code, closed by the phone), from `ApplicationExitInfo`.
- **Which phone:** the "opened" line has Loopd's version, Android's version, and the phone's make and model. "allowed" says which of the Set up Loopd items are on.
- **How long opening takes:** `today_ready ms=`, once for each start, from the process starting to Today showing its data (30 Dec 2026, Phase 14, part 5).
- **Export logs** (mockup 10h) joins both sides, passes each line through `redactSensitive` again, and hands a text file to the app the owner picks in Android's share sheet (owner, 30 Dec 2026). Loopd sends it nowhere itself.

## Alternatives considered

- Result types everywhere: boilerplate across every call.
- Free-text logging: leaks data.
- A table in the database: lost exactly when the database can't open, and kept in backups.

## Consequences

- Redaction is a safety net, not permission to log data.
