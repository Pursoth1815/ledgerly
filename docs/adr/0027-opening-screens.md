# 0027 A festival's opening screen moves

Status: Accepted (1 Jan 2027). The 14 screens are group 41 on the canvas (approved in rounds 97 and 98).

## Context

On a festival Loopd's icon changes (ADR 0026), and the owner wants the opening screen to match, with its own moving scene. Android's own opening screen shows one icon on one colour, and its theme cannot differ from one icon to the next.

## Decision

- **Two steps.** Android's opening screen shows the icon that was tapped, so on a festival it is that festival's. Then Loopd plays the scene itself while its data opens, and fades to the app.
- **Each time Loopd is opened from its icon on that day.** The whole scene plays, about 3.5 seconds, and a tap ends it early. It doesn't play when Loopd comes back from recent apps, when a notification or a share opens it, or when the phone's animations are off. At first it played once a day, but the plain splash after that looked like a fault (owner, 1 Jan 2027).
- **Loopd starts behind the scene only when it is over,** so its heavy first frames don't make the scene stutter, and App lock doesn't ask for a fingerprint over it.
- **On other days nothing changes:** `LoopdActivity` sets a theme with Loopd's logo for the next opening. Android keeps that theme, so the first opening on a festival still starts with Loopd's logo, then plays the scene.
- **The drawing is the source.** `tool/opening_scenes.py` turns `docs/mockups/Splash.dc.html` into `assets/openings/*.json` (about 40 KB packed for all 14), and one small player, `lib/app/opening/opening_scene.dart`, draws them. What stands still is recorded once. Words are outlines, so they look the same on any phone.
- **Same in the dark and light themes.**

## Alternatives considered

- **Code for each scene:** 14 drawings written twice, and never quite the same.
- **Lottie, Rive or an SVG package, or video files:** a new dependency or several megabytes, for shapes one short file can draw.

## Not Yet Verified

Android's opening screen shows the festival icon on the owner's phone (1 Jan 2027). Still to see there: how smoothly each scene runs. iOS: Coming Soon.
