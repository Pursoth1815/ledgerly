---
name: phone
description: Build and sign the personal release APK, install it on the owner's Tecno phone over adb and open Loopd. Use for /phone, "install on my phone", "put the build on the phone".
---

# Install on the phone

1. Pack the tester app first: `PATH=~/fvm/versions/3.47.9/bin:$PATH ANDROID_HOME=~/Library/Android/sdk tool/tester.sh` (More > Share Loopd Tester shares it; ADR 0017). Then build with CI's Flutter: `~/fvm/versions/3.47.9/bin/flutter build apk --flavor personal --release --target-platform android-arm64`, then sign it with Loopd's own key: `tool/signing.sh sign build/app/outputs/flutter-apk/app-personal-release.apk build/app/outputs/flutter-apk/loopd.apk`. Never print the key's password or read `~/.loopd-signing` (ADR 0017).
2. Find the phone (`adb` is not on the PATH, so use the full path, below as `adb`): `~/Library/Android/sdk/platform-tools/adb devices -l`
   - Use **only the Tecno** (model `TECNO_LJ8k`). Its serial is in Claude's local memory; never write it in the repo.
   - **Never install on the Pixel** or any other device.
   - If the Tecno isn't listed: run `adb kill-server && adb start-server`, check again, and if it's still missing, tell the owner to plug it in and allow USB debugging.
3. Install, keeping the data: `adb -s <serial> install -r --user 0 build/app/outputs/flutter-apk/loopd.apk` (`--user 0` keeps it out of the phone's other profile)
4. Restart Loopd:
   - `adb -s <serial> shell am force-stop com.pursoth.loopd`
   - `adb -s <serial> shell monkey -p com.pursoth.loopd -c android.intent.category.LAUNCHER 1`
5. Say it went to the Tecno, and whether the build or install failed.

Never uninstall Loopd, clear its data, or read the phone's SMS. Installing never means merging: the owner still merges every PR.
