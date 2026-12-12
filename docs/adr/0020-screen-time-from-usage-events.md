# 0020 Screen time from Android's usage events

Status: Accepted (Phase 9, part 1, 12 Dec 2026). The way of counting was chosen from the Phase 0B test on the owner's phone (17 Nov 2026); the screens are mockup 11 and round 34 (W1 to W4).

## Context

Digital Wellbeing (proposal section 9) shows today's screen time, the hours, the last seven days, the most-used apps with their opens, and unlocks. Android gives two ways to read it with usage access:

- Daily totals (`queryAndAggregateUsageStats`, `totalTimeVisible`). In the Phase 0B test these were off by up to 2.5 times against Android's own Digital Wellbeing on the Tecno.
- The usage events (`queryEvents`): each activity resumed and paused, the screen going off, the keyguard going away. Counted from these, the top apps matched Digital Wellbeing to within a few minutes.

iOS keeps screen time inside Apple's sandbox, so it is not built there and the entries are hidden.

## Decision

- **Counted from the events,** in Kotlin (`usage/UsageTally`, `usage/UsageReader`). An app is on screen from one of its activities resuming until it pauses or stops, the screen goes off (`SCREEN_NON_INTERACTIVE`) or the phone shuts down. At the moment of reading, only the activity resumed last is still on screen, so a lost pause does not run on to now. Time is split at each hour and at midnight.
- **Which apps count:** apps in the app drawer (a launcher activity), except home screens. So the home screen, the notification shade and system dialogs are left out, and Loopd itself counts. Names and icons come from Android for those same apps, through two `<queries>` entries (launcher and home), not the broad "see all installed apps" permission.
- **An open** is a counted app coming to the front after another counted app, a home screen or a screen-off. Moving between one app's own screens, or a system dialog over it, is not an open. **Unlocks** are the keyguard going away (`KEYGUARD_HIDDEN`).
- **Read when asked:** the last 14 days, each time Screen time or More's tile needs them and when Loopd comes back to the screen (at most every 30 seconds). Nothing runs in the background, and nothing is saved yet. Reading starts three hours before the first midnight, so an app already open then counts from midnight.
- **Days with figures:** Android keeps only some days of events. The oldest event read marks the first day with figures; days before it are drawn dashed (W3). The comparison with last week needs all 14 days, and compares the last seven days with the seven before them, cut at the same time of day.
- **Usage access** is a special access, not a permission question. `PACKAGE_USAGE_STATS` is in the main manifest (both builds), and Loopd opens Android's Usage access list (W1). For an app installed from a file, Android greys the switch out until "Allow restricted settings" is tapped in its app info, as for SMS (W2).
- **Privacy:** the figures stay in memory and on screen. Kotlin logs only how many events were read and how long it took, never app names or times.

## Consequences

- Without a daily summary, history is what Android keeps. Phase 9, part 2 saves a small summary each day, so trends last longer than that.
- Not Yet Verified on the owner's phone: how many days HiOS keeps; whether opens and unlocks match Digital Wellbeing; whether Android opens Loopd's own row in the Usage access list; and the week of figures compared with Digital Wellbeing (the proposal's Phase 9 test).
