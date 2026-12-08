# 0018 Bank emails from mail notifications

Status: Superseded by ADR 0019 (8 Dec 2026). The spike was tested on the owner's phone on 8 Dec 2026, and the owner chose "cards when Loopd opens" the same day. Built as Phase 6, part 2 (#94), it was not reliable in the owner's phone tests, because Gmail often showed no notification (ADR 0019), so it was removed.

## Context

Banks are stopping SMS for small payments but still send an email for each one (proposal revision 3.4, Phase 6). Loopd has no internet permission, so it cannot read a mailbox. It can read the notification a mail app shows, through Android's notification access (`NotificationListenerService`). The proposal made Phase 6 depend on a spike in Loopd Spikes on the owner's phone.

## The spike (8 Dec 2026)

Built in profile builds of the personal flavour only (`android/app/src/personalProfile/.../spikes/`): `MailNoticeSpikeService` (the reader), `MailNoticeText` (plain checks, with JVM tests) and buttons 19 to 23 in Loopd Spikes. It ignores every app that is not a mail app, keeps no email text in its log, and shows a payment-like text only on screen, with every digit hidden.

The test emails were YES Bank credit card alerts that the owner forwarded to one of their own Gmail accounts, and one alert sent straight by YES Bank (its sender showed as "YES BANK Alerts").

| Pass mark | Result |
| --- | --- |
| (a) Received while Loopd is in the background, swiped away, locked or frozen | **Failed on HiOS.** Received at once only while Loopd was on screen. About 5 s after Loopd leaves the screen, HiOS's `Usf_Hiber` freezes it, and the notifications are held. They arrived all together when Loopd was opened: 29 s, 189 s and 197 s late. HiOS still froze Loopd with battery Unrestricted and with Loopd locked in Recent apps, as ADR 0008 had already found for alarms |
| (b) The amount and the account ending are in the text | **Passed** for YES Bank, forwarded and sent by the bank. Gmail's expanded text (`EXTRA_BIG_TEXT`) holds the whole email body, 760 to 890 characters: the amount, the card ending, the shop, and the date and time |
| (c) The address the email went to can be read | **Passed.** Gmail puts the receiving account's address in `EXTRA_SUB_TEXT`. The bank's own address also appears in the body, so only the sub-text is used |
| (d) Two emails at once are each read | **Passed.** Fifteen arrived together and each was read once. Gmail also posts a group summary that repeats the same text; it must be skipped |
| (e) Notifications still in the tray are read when Loopd opens | **Passed.** No notification was missed: the held ones were delivered when Loopd opened, and the tray check found nothing extra |
| After a phone restart | **Passed.** The reader connected by itself, without opening Loopd |
| After an app update | **Failed once, then worked.** After the first `adb install -r`, Android started the reader, its process died within 2 s, and Android kept postponing the restart. Opening Loopd, `requestRebind` and turning access off and on did not bring it back; a phone restart did. After a later update, the reader connected again by itself within a minute |
| Reconnecting when Loopd opens | **Passed.** With the reader disconnected, an email arrived. When Loopd Spikes opened, `requestRebind` connected the reader within 10 s, and it found that email in the tray. After a restart the reader also once dropped by itself 6 s after connecting, for no reason the log shows; reconnecting on open covers that too |
| While inside the mail app | Not tested |

Also found:

- Gmail showed no notification for the first test email until the owner set Notifications to All for that account.
- After the phone restarts, HiOS stops passing Loopd's own log lines to `logcat`. Reading the Loopd Spikes screen with `uiautomator dump` worked instead.

## Decision

The owner chose **cards when Loopd opens** (8 Dec 2026):

- A bank email becomes a Review Inbox card when Loopd is opened, read from the mail notifications still in the tray. There is no live Loopd notification for an email.
- A payment of ₹500 or more still gets a live notification from its SMS (ADR 0007). Its email is matched to the same card.
- Rejected: an alarm clock every 30 minutes to wake Loopd. It works on HiOS (ADR 0008), but a ⏰ icon would stay in the status bar all the time. Also rejected: asking for battery Unrestricted, because it does not stop the freeze.

## Consequences for the build

- The reader moves from the spike lab into the personal flavour; the store build never has it (ADR 0017).
- **It must not keep Loopd running.** While a reader is connected, Android keeps Loopd's process alive, so HiOS finds Loopd frozen rather than closed. A frozen Loopd never receives an SMS (ADR 0007), and idle exit (ADR 0013) relies on Loopd being closed. So the reader disconnects itself (`requestUnbind`) when Loopd leaves the screen, and when Android connects it with no Loopd screen open (after a restart, for example). It connects again (`requestRebind`) when Loopd opens. An email whose Gmail notification is cleared before Loopd opens is then not caught; paste or share is the fallback. `requestRebind` worked in the spike (see the table); it is checked again in the build, with live SMS.
- Each time Loopd opens, it checks that the reader is connected, calls `requestRebind` if it is not, and reads the mail notifications in the tray that it has not seen. If the reader stays disconnected, Loopd says so and tells the owner how to fix it (turn notification access off and on, or restart the phone). This fix is **Not Yet Verified**: the spike could not bring a stuck reader back.
- Only notifications from a mail app, sent to a saved alert email (from the sub-text) and that read as a payment are passed to the parser. Everything else is dropped at once and never stored or logged. Group summaries are skipped.
- An email is seen once: by its notification key and by the parser's identity hash, as for SMS.
- The setup step tells the owner to set Gmail notifications to All for each account that receives bank alerts.

## Not Yet Verified

- Live SMS while the reader is in the app: the build must show that a payment SMS still arrives at once (ADR 0007). The spike lab was turned off after the test for this reason.

- The email formats of the owner's other banks (only YES Bank was seen).
- The reader disconnecting itself with `requestUnbind`: in the test it had already dropped on its own, so the button found nothing to disconnect.
- Whether a held email is still delivered if the owner clears the Gmail notification before opening Loopd.
- What happens while the owner is inside Gmail when an email arrives.
- Whether the held emails survive if Android ends Loopd's process while it is frozen. If they do not, only the tray is left, and paste or share is the fallback.
- Other phone brands, and iOS (not possible there: no app may read another app's notifications).
