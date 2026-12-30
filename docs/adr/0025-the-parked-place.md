# 0025 The parked place is read once, on a tap

Status: Accepted (Phase 13, part 1, 30 Dec 2026). The screens are group 33 on the canvas (rounds 70 to 77).

## Context

Where did I park needs the vehicle's place. Loopd never read the location before, and a place is private: it says where the owner is.

## Decision

- **The precise location, only while Loopd is used.** The builds ask for `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`, never the background location. Android asks on the first Parked here. The rough location alone counts as a no: it is off by kilometres.
- **Read once, on the tap.** `PlaceApiImpl` uses Android's `LocationManager`, with no Play services. It listens for up to 15 seconds and stops at the first fix within 15 m. A fix older than 10 seconds, or rougher than 100 m, is never used (`BestFix`).
- **No place is a normal answer.** In a basement, without the permission or with the location off, a photo does it. The photo comes from the camera app, as in the Vault.
- **With the location off, Loopd opens the phone's Location page** and looks again by itself on coming back. Android's small "turn on location" question over the app belongs to Play services, so it is not used.
- **One spot, kept as a setting** (`parking.spot`) in the encrypted database, so there is no database update. Its photo is in the encrypted file store. Both are in the backup, and the start-up tidy keeps the photo.
- **Found it deletes both.** Undo brings them back; the photo's file goes at the next start.
- **Open in Maps hands the place to the phone's maps app** with a `geo:` link, only when it is tapped. Loopd shows no map or address: both need the internet.
- **The place is never logged,** only how finding it went.

## Alternatives considered

- **Play services' location.** Often faster, but a new library, and it does not work on every phone.
- **A table with past places.** Nobody asked for a history, and it would keep more than is needed.
- **Asking in Set up Loopd.** The owner may never park with Loopd, so it is asked when it is first needed.

## Consequences

The store and tester builds have the location permission too. Neither has the internet. On most phones Android's own location service finds the place, with whatever the phone's location settings allow.

## Not Yet Verified

How near the place is and how long it takes on the owner's phone, outside and in a basement. iOS: Coming Soon; the tile is hidden there.
