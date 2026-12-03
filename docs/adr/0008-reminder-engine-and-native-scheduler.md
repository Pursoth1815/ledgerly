# 0008 Reminder engine and native scheduler

Status: Accepted (16 Nov 2026)

## Context

Trip stages, task reminders, the daily task summary, expiry and backup nudges must survive restarts and fire when the app is closed. The final ticket notification stays until Done.

## Decision

- The Dart reminder engine works out the desired schedule from records and compares it with what is scheduled.
- Kotlin owns alarms and notifications:
  - it stores the schedule it was given, each item with its notification content
  - it sets alarm-clock alarms (`setAlarmClock`), which need the exact-alarm permission, falling back to 10 minutes earlier if they are refused (owner's choice, 17 Nov 2026, from the Phase 0B results below)
  - it re-registers alarms and re-posts the ticket notification after a restart, a time change or an app update, without needing Dart
  - it draws and updates notifications
- Quiet hours apply to task reminders only. Fake-clock tests cover stage timing.

## Phase 0B results (17 Nov 2026, Tecno Pova Curve 5G, HiOS 16.3)

Read from the phone's system log over USB.

- **HiOS freezes the app.** About 5–12 s after Loopd leaves the screen, HiOS's `Usf_Hiber` freezes it and holds back its alarms ("proxy alarm"). This happened even with battery Unrestricted, App Launch allowed, and a running foreground service.
- **Alarms while frozen:**
  - A normal alarm (`setAndAllowWhileIdle`) was held about 7 minutes, until the owner opened the app.
  - An exact alarm (`setExactAndAllowWhileIdle`) was held until something else woke the app (60 s late in the test).
  - An alarm clock (`setAlarmClock`) unfroze the app (`reason=alarmClock`) and fired on time.
- **Notification actions:** HiOS unfreezes Loopd for a notification action, so Done works while it is frozen. The swipe's delete intent is not delivered to a frozen app, which is why re-posting after a swipe was dropped.
- **When Loopd is not running at all** (swiped out of recent apps), alarms start it normally. A normal alarm fired 90 s late while the phone slept.
- **Lock screen:** the ticket showed on the lock screen in the first test. In a later test its sound played but it was not shown there. The phone's "show only new notifications on the lock screen" setting is on (`lock_screen_show_only_unseen_notifications=1`). Phase 5 checks how this treats the final-stage update.
- **After a restart:** the ticket did not come back, either on the lock screen or after unlocking (owner's observation; the cause was not investigated, at the owner's request). The spike's receiver listens for `LOCKED_BOOT_COMPLETED` and `BOOT_COMPLETED`. HiOS may hold back start-up broadcasts the way it holds back alarms. **Not working yet: revisit when the real ticket is built in Phase 5.**
- Notification testing stopped here, at the owner's request (17 Nov 2026).

## Alternatives considered

- A scheduling package plus Kotlin: two schedulers and two restart paths.

## Consequences

- One owner for scheduling. Proven on the phone in Phase 0B; built in Phase 5.
- Pending: whether the personal build uses the install-time exact-alarm permission (`USE_EXACT_ALARM`). The spike lab uses it.
- The ⏰ icon shows while a Loopd reminder is pending, and Android lists it as the next alarm.

## Payment notifications (30 Nov 2026)

The first real notifications. They use no schedule: the SMS scan job shows them, and Dart decides what they say (ADR 0007).

- **Drawing:** `notices/PaymentNotices.kt`, in Android's own style, through the Pigeon `NoticeApi`. The big circle is Android's large icon, drawn in code. There are two channels, "Payments to confirm" (high importance) and "Not spending" (default), and one group with a summary.
- **Buttons:** `NoticeActionReceiver` (not exported) queues the expedited job `notice.act`, then takes the notification away. Taps on one payment run one after the other, so none is lost. WorkManager keeps the payload unencrypted, so it holds only the action, the random item id and the version hash. Every button needs the phone to be unlocked (`setAuthenticationRequired`).
- **Yes, self transfer** (owner, 3 Dec 2026): Dart offers it on an "Is this you?" notice (`PaymentNotice.answer`), and Kotlin shows it before Review. The job checks that the notice still offers it, then dismisses the pair as the app's Yes does. No bank is picked, because the app never saves that pick.
- **Lock screen:** the notification is private. Its public version, shown when the phone hides sensitive content, has only the title and a smaller circle. When the phone shows all content, Android uses the normal notification.
- **Opening Loopd:** Review and a tap open `MainActivity` with CLEAR_TOP and SINGLE_TOP, so there is never a second app engine, which would be a second writer (ADR 0013). The target is an extra, not a data URI, because Flutter reads a URI as a route. Dart takes it once Loopd is unlocked (`PaymentNoticeHost`).
- **Permission:** `POST_NOTIFICATIONS` is in the personal build only. It is asked once on each phone, when SMS detection is on and Loopd is unlocked. The answer is kept in the phone's own preferences and not in the database, because a backup can move the database to another phone.
- **Phone test (owner, 30 Nov 2026):** with notifications allowed, HiOS still kept them off the lock screen until the owner turned that on in the phone's settings; then they showed. Android has no permission for this. An app can't set it, and Android's own channel value may not match HiOS's setting, so Loopd does not guess. With HiOS's setting on, both channels report no choice (`-1000`), the same as a new channel, so it can't show that the setting is on; the off state has not been compared. `NoticeSetup.lockScreen` explains it once on each phone, only after Allow was tapped on Loopd's own question, never for someone who had already allowed them (N6) and opens Loopd's notification settings, with both channels already created.
- **App lock:** `OutsideActivity` covers only the time Android's permission question is up. Wrapping every return would make App lock miss the owner leaving again within half a second.
- **Seeing them:** the spike lab's button 18 shows made-up samples (personal profile build only).
- **Not Yet Verified:** the lock screen when the phone hides sensitive content, HiOS's settings page opened from N6, and every button with real bank SMS. iOS has none (Coming Soon).

## The group's summary while one is left (2 Dec 2026)

- **What was wrong:** with two payment notifications, Looks Good on one also took the other away. Loopd removed the group's summary as soon as fewer than two were left, and Android removes every notification in a group when the app removes the group's summary. The owner saw it on the phone.
- **Now** the summary is shown for two or more, left alone while one is left, and removed only when none are left (`NoticeContent.summaryChange`, tested on the JVM). Android shows a group with one notification as that notification on its own.
- **Not Yet Verified:** how HiOS shows a summary with one notification left. Loopd Spikes' made-up notifications can't show this, because tapping one makes Loopd remove them all.
