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

## The two journey notifications (Travel part 3, 7 Dec 2026)

The first scheduled notifications, built to round 23 (mockups T7 and T8, proposal section 7).

- **Dart** (`core/reminders`) sends every saved ticket to Kotlin whenever the trips change, with what the notifications show. It never sends times: Kotlin works them out from the ticket's day and minute in the phone's time zone, so a new time zone needs no Dart.
- **Kotlin** (`journeys/`): `JourneyKeeper` holds the rules and has no Android calls, so it is tested on the JVM with a fake clock. It keeps the schedule in Loopd's own preferences, one alarm-clock alarm for each ticket (the next thing due), and one notification for each ticket, which the ticket replaces in place.
  - The reminder comes 2 hours before, the ticket 15 minutes before. Without exact alarms an ordinary alarm is set, and both come 10 minutes earlier.
  - One whose time has passed when the ticket is added, or when its departure time is changed, is skipped.
  - At departure an alarm draws the ticket again, quietly: "Left at 23:30" in place of the countdown. It stays until Done.
  - Done is handled by Kotlin alone (`JourneyReceiver`), so it works while HiOS has Loopd frozen.
  - **Swiped away:** Android tells Loopd through the delete intent when it can. Otherwise, the next time Kotlin looks (an alarm, or Loopd opening), a notification missing in the same boot counts as swiped and stays gone. One missing after a restart (the boot count moved on) is put back quietly.
  - **After a restart, an update, a new time or time zone, or the exact-alarm switch,** `JourneySystemReceiver` sets the alarms again and puts back what was showing. The schedule is in normal storage, so this happens once the phone is first unlocked. HiOS may hold these broadcasts back; opening Loopd does the same work.
- **The look:** a custom layout under Android's top row (`DecoratedCustomViewStyle`), closed and open. The countdown is Android's `Chronometer`, so it ticks while Loopd is frozen. Notifications can't use Loopd's own fonts, so the card uses the phone's. A lock screen that hides sensitive content shows the card without the ticket's details or buttons. Quiet redraws use a group that alerts only through a summary it never has (AndroidX's `setSilent` does the same).
- **Permissions:** `POST_NOTIFICATIONS` is now in both builds, `SCHEDULE_EXACT_ALARM` and `RECEIVE_BOOT_COMPLETED` too. Once a ticket is to come, Loopd asks Android's notification question (once on each phone, shared with the payment notifications), then shows Allow alarms (T7) once. The pending choice of `USE_EXACT_ALARM` for the personal build (proposal section 19) stays open; this uses the prompt.
- **Opening Loopd:** a tap opens the ticket's page; Show ticket opens its PDF or photo over the page, or the page when none is attached. Like the payment notifications, it is an extra, not a data URI, and Dart takes it once Loopd is unlocked (`JourneyHost`).
- **28 Dec 2026 (owner):** shows use the same keeper, 30 minutes before the start (`JourneyRecord.ticketBefore`), in one list with the trips. The bus ticket has a call button when its travel-day SMS gave a number; it opens the dialer and never calls by itself. The 2-hour reminder was removed on 12 Dec 2026.
- **Not Yet Verified:** everything on the phone: the look, the sound, the countdown while frozen, the lock screen, Done while locked, coming back after a restart on HiOS, and the 10-minutes-earlier fallback. iOS has none (Coming Soon).

## Task reminders (Phase 7, part 3, 11 Dec 2026)

Each task with a time and a reminder gets one notification, and the daily summary one more (proposal sections 8 and 9, mockup 10g). Built the way the journey notifications are.

- **Dart** (`core/reminders/task_reminders.dart`) works out the day and minute each one comes (the due time less the lead, held to 07:00 in quiet hours) and what it says, and sends them all to Kotlin whenever the tasks or Task reminders change, and each time Loopd opens. The summary is sent for today and the next 6 days, so it still comes while HiOS keeps Loopd frozen. Turning Task reminders off sends none.
- **Kotlin** (`tasks/`): `TaskKeeper` holds the rules, without Android calls, and is tested on the JVM. One alarm-clock alarm for each, an ordinary one 10 minutes earlier without exact alarms.
  - One whose time has passed when it is first sent is skipped. One missed while the phone was off still comes, late. A missed summary comes only on its own day, and goes at midnight.
  - A reminder stays until Done, Snooze or a swipe, or until the task is ticked, deleted or loses its reminder in Loopd. Swipes and restarts are handled as for tickets.
  - **Snooze** is Kotlin's alone: the reminder comes back after the snooze length, held to 07:00 in quiet hours.
  - **Done** needs the phone unlocked (it changes data). Kotlin takes the notification away and starts the `task.act` background job (ADR 0013), which ticks the task in the database only if the reminder still says what Loopd last sent, so a stale Done never ticks a changed task.
  - **A payment** (Phase 12, part 1, 26 Dec 2026, ADR 0021) has **Paid** instead of Done. It needs the phone unlocked and opens Loopd at the expense form filled in; the reminder stays until that is saved. It comes on the due day only, at 09:00 unless changed, and never for a payment already closed. Payments are left out of the daily summary.
- **Channels:** "Task reminders" (high, with sound) and "Daily task summary" (default). A lock screen that hides sensitive content shows only "Task reminder" or "Daily task summary".
- **Opening Loopd:** a tap opens the Planner on Tasks.
- **Not Yet Verified:** everything on the phone. iOS has none (Coming Soon).

## Document expiry reminders (Phase 8, part 3, 11 Dec 2026)

Each Vault document with an expiry date gets one notification at 9:00 am, a month before (owner, 2 Jan 2027; it was 14 days; mockup V10). A date in a shorter month uses its last day. Built the way the card bills' due-day notification is.

- **Dart** (`core/reminders/document_reminders.dart`) sends each document's name, expiry date and reminder day (a month before, even when that day has passed) whenever the documents change.
- **Kotlin** (`documents/`): `DocumentKeeper` holds the rules, without Android calls, and is tested on the JVM. It works out the day once, when it first sees a date: the reminder day, or the next morning when that day has passed; none for a date today or past. One alarm-clock alarm, an ordinary one 10 minutes earlier without exact alarms. A reminder missed while the phone was off still comes, until the end of the expiry date. Unlike a bill, a reminder that is over is kept until Dart leaves the document out, so the same date never brings it again, also when only the rule for the reminder day changes.
- It writes the title when it shows it ("expires in 31 days"), stays until tapped or swiped, is put back quietly after a restart, and goes when the document expires, is deleted or loses its date.
- **Channel:** "Vault documents" (high, with sound). The lock screen shows only "A document expires soon".
- **Opening Loopd:** a tap opens the document, after App lock and the Vault lock; a document deleted since opens the Vault.
- **Not Yet Verified:** everything on the phone. iOS has none (Coming Soon).

## Reminders that ring (2 Jan 2027)

Tasks with a time, Agenda payments, card bills, document expiry and the time to book a ticket ring like an alarm (owner, 2 Jan 2027; mockup group 43). Journeys, shows, payments to confirm and the daily summary do not.

- **Android rings, not Loopd.** HiOS freezes Loopd, and a service that plays a sound can be stopped. So `ring/Rings.kt` shows one more notification on its own channel, "Alarms", with the phone's alarm sound at the alarm volume, which plays on silent. `FLAG_INSISTENT` repeats it, and `setTimeoutAfter` ends it after a minute, even while Loopd is frozen.
- **One notification at a time** (owner, 2 Jan 2027). Only the alarm shows while it rings; the reminder's own notification is drawn when the minute ends and nobody stopped it. Android tells nobody that a notification timed out, and HiOS may have closed Loopd, so an alarm clock at the end of the minute draws it. What rings is kept in Loopd's preferences until then, so a restart loses nothing.
- **The screen** is that notification's full-screen intent: `RingActivity`, plain Android views, without Flutter, the database or App lock. It shows only what may be seen on a locked phone. On a phone in use Android shows only a strip, so there Loopd opens the screen itself (owner, 2 Jan 2027). That needs Android's "Display over other apps" (`SYSTEM_ALERT_WINDOW`), a row in Set up Loopd, used for nothing else. The notification is then on a second, silent channel without a strip, "Alarms, screen open". If the screen has not opened after about a second, or the permission is off, the strip comes.
- **The screen sounds while it is open** (`RingSound`, 2 Jan 2027). Android plays one notification sound at a time, so on the owner's phone a message from another app silenced the alarm. The notification sounds only until the screen opens, or with the strip, where another app's sound can still end it. During a call it only vibrates.
- **Snooze** for card bills, documents and tickets is kept in their own stores and set again after a restart; tasks use the snooze they had.
- **Do Not Disturb** still decides: Android lets alarms through unless the owner turned that off.
- **Turned down:** a foreground service with a media player (HiOS can freeze or stop it, and it needs one more permission), and the Clock app's own alarms (they can't be changed or removed by Loopd).
- **On the owner's phone (2 Jan 2027, HiOS 16.3):** a task rang over the locked screen, full screen and with its sound.
- **Not Yet Verified:** two alarms at once, and a card bill and a document on their real day. iOS: Coming Soon.
