# 0022 Two links are kept in the icon's menu, outside the encryption

Status: Accepted (Phase 12, part 2, 27 Dec 2026). The screens are group 28 on the canvas (round 57).

## Context

The owner wants to hold Loopd's icon and copy their LinkedIn or GitHub link without opening Loopd. Android draws that menu, so it must keep what an entry copies. Everything else in Loopd is encrypted (ADR 0009), and opening Loopd may ask for App lock.

## Decision

- **Only the two public links go there:** "Copy LinkedIn" and "Copy GitHub", as dynamic shortcuts. Android keeps them itself, outside Loopd's encryption, and copying there does not ask for App lock. The owner accepted both.
- **An entry copies through `CopyLinkActivity`,** which shows nothing, is not exported and does not start Flutter or open the database. Android shows its own "Copied".
- **The encrypted database is the source.** The links, the job answers and the resume's Vault id are one `app_settings` value (`profile.answers`), so a backup holds them. The menu is set again from it after every save and at every start, as a restore brings the links without the menu. An entry goes at once when its link does, and one dragged to the home screen is greyed out.
- **Job answers never go there.** They are copied from Profile only, marked sensitive, so Android hides them in its preview. A keyboard's own clipboard history is outside Loopd's control.
- **Speak and Add expense are first in the menu** (owner, 1 Jan 2027 and 30 Dec 2026), in place of widgets and the floating bubble. They hold no data. `AskActivity` opens the Loopd that is already there, App lock asks as usual, and the listening screen or the empty form opens.

## Alternatives considered

- **The entry opens Loopd, which copies.** Nothing would be kept outside the encryption, but it is slower and asks for App lock, which is what the owner wanted to avoid.
- **Fixed shortcuts in the manifest.** They can't be hidden while there is no link.

## Not Yet Verified

Tried on the owner's phone (HiOS) on 27 Dec 2026 with made-up links: the menu shows and copies without opening Loopd. An entry dragged to the home screen is not tested. Add expense (30 Dec 2026) is not tested on the phone. iOS has no such menu in Loopd: Coming Soon.
