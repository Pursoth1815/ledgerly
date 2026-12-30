# 0024 Set up Loopd asks for unrestricted battery use

Status: Accepted (Phase 14, part 3, 30 Dec 2026). The screens are group 31 on the canvas (round 67).

## Context

HiOS freezes Loopd about 10 s after it leaves the screen (ADR 0007). Until now Loopd never asked for its battery use to be Unrestricted; the owner had to find it in the phone's settings. Set up Loopd puts everything the phone must allow in one list, and this belongs there.

## Decision

- **Loopd asks with Android's own question,** "Let app always run in background?", which needs the normal permission `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` in both builds. It is asked only from Set up Loopd, never by itself.
- **Nothing depends on it.** Reminders still use alarm clocks (ADR 0008) and SMS are still read when Loopd wakes (ADR 0007). It only helps.
- **"Set up Loopd is still to be shown" is a setting in the database,** written with the first name and into every restored copy, and removed when the sheet closes. A phone that was already set up never has it.

## Alternatives considered

- **Open Loopd's page in the phone's settings.** No permission, but the owner has to find Battery there.
- **Leave it out.** Alerts on HiOS come late more often.

## Consequences

Google Play limits this question to a few kinds of apps. Loopd is not on Play; if that changes, the store build has to open the settings page instead.

## Not Yet Verified

Whether HiOS keeps Loopd awake longer once it is allowed. iOS has no such setting.
