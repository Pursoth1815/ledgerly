# 0017 Build flavours and permission checks

Status: Accepted (16 Nov 2026)

## Context

A sideloaded personal build has SMS detection; a store build must never carry SMS code or permissions. The app must have no internet permission.

## Decision

- Android product flavours `personal`, `store` and `loopdtester`, in the `distribution` dimension. Android builds always name the flavour (`flutter run --flavor personal`). A default flavour in `pubspec.yaml` is not used, because Flutter applies it to iOS too, and iOS has no flavours, so its build would fail.
- The personal build is `com.pursoth.loopd`. The store build is `com.pursoth.loopd.store`, named "Loopd Store", so both can sit on one phone (owner, 29 Dec 2026). Both had the first id until then.
- **The tester build** (`loopdtester`, `com.pursoth.loopd.tester`; owner, 30 Dec 2026) is for friends' phones: the personal build with SMS, but no Gmail and no internet permission. Android refuses a flavour name that starts with "test". On the phone it is called Loopd; only inside it says "Tester build".
  - `tool/tester.sh` builds it for current phones only (arm64), signs it with Loopd's key and puts it in the personal build's assets, outside git. **Share Loopd Tester** in More hands that file to Android's share sheet. It is never installed on the owner's phone.
  - `src/sms/` is the SMS receiver both builds share.
- minSdk 35; target and compile SDK follow Flutter's current defaults.
- Dart reads the flavour into `AppConfig`. A build with no flavour behaves like store, and an unknown flavour is an error.
- `tool/check_apk_permissions.sh` fails CI if a release APK requests the internet, or if the store APK requests SMS. The tester APK may ask for SMS, never the internet. Debug builds keep the internet permission that Flutter needs for hot reload.
- **Signing (Phase 14, part 1, 30 Dec 2026):** the build for the owner's phone is the personal release, signed by `tool/signing.sh` with Loopd's own key. Gradle still signs with debug keys, so CI can build without the key.
  - The key stays on the owner's Mac in `~/.loopd-signing`, outside git, with one safe copy elsewhere (owner, 29 Dec 2026). Its password is in the Mac's Keychain. The owner makes both.
  - The phone's earlier builds had the Mac's debug key. Android takes the new key as an update because of the lineage, a proof signed by the old key. `apksigner` needs both keys and the lineage each time, so the folder holds all three.
  - After the change, a build with only the debug key is refused. A profile build can no longer go over Loopd on the phone.
  - Tried on the phone with a throwaway key and the store build: the update kept the data folder, and the database key still opened.

## Alternatives considered

- Separate Dart entry points per flavour: duplicated start-up code.

## Consequences

- The builds share all business code.
