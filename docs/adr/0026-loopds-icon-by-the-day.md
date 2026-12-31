# 0026 Loopd's icon follows the day

Status: Accepted (31 Dec 2026). The icons are group 38 on the canvas (approved in round 92).

## Context

The owner wants Loopd's icon to change for festivals, Tamil ones first. Android has no way to draw an app's icon while it runs: an app can only switch between icons listed in its manifest.

## Decision

- **One activity alias for each icon** (`FestivalIcons`). Exactly one is on at a time, changed in one call. The screen itself is `LoopdActivity`, with no icon of its own.
- **The everyday alias keeps the name `MainActivity`.** An icon already on a home screen points to that name, so an update doesn't lose it.
- **On the day only.** The day is checked at midnight before a festival, 10 minutes after Loopd is left when a change is due, after a restart, an update of Loopd or a new time, and every two hours by a small WorkManager job as a second chance. It needs no Dart and no database.
- **A festival's midnight is an alarm clock** (1 Jan 2027). HiOS freezes Loopd and holds back WorkManager and ordinary alarms, so with the job alone the New Year icon did not come. The cost is Android's ⏰ icon the evening before a festival. Going back to the everyday icon uses an ordinary alarm, so it can wait until Loopd next wakes.
- **Never while Loopd is used, or within 10 minutes after:** Android closes an app whose icon changes. A form left open longer than that on a festival morning is lost.
- **Dates:** the fixed days come every year. Those set by the sun or the moon are typed in for each year from Tamil Nadu's holiday list, and Karthigai Deepam from the panchangam. 2027 is in; a year with no list shows only the fixed days.
- **The icon's menu** (Add expense, Copy LinkedIn, Copy GitHub) moves to the new icon with it.
- **Pictures, not vectors:** each icon is one WebP of 432 px, about 15 KB, because the drawings have glows and Tamil letters. A themed (one-colour) icon stays Loopd's logo.

## Alternatives considered

- **Working out the moon's dates.** They differ between calendars and by sighting, so a wrong day is likely. A list is right.
- **Only a festival look inside Loopd.** This is the way back if the phone's launcher handles the change badly.

## Not Yet Verified

The change itself works on the owner's phone (1 Jan 2027, 10 minutes after Loopd was left). Still to see there: the alarm at midnight, that HiOS keeps the icon's place on the home screen when it changes, how soon it shows, and the menu on a festival icon. iOS: Coming Soon.
