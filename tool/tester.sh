#!/usr/bin/env bash
# Builds Loopd Tester and packs it inside the personal build (ADR 0017).
#
#   tool/tester.sh
#
# Run it before `flutter build apk --flavor personal --release` for the
# owner's phone. More > Share Loopd Tester then shares this APK. The file is
# in .gitignore. A personal build made without it says it has none.
set -euo pipefail
cd "$(dirname "$0")/.."

built=build/app/outputs/flutter-apk/app-loopdtester-release.apk
packed=android/app/src/personal/assets/loopd-tester.apk

# Only the processor type of current phones, to keep it small. The build
# number grows with each commit, so a friend's log says which one they have.
flutter build apk --release --flavor loopdtester --target-platform android-arm64 \
  --build-number "$(git rev-list --count HEAD)"
tool/check_apk_permissions.sh "$built" android.permission.INTERNET
mkdir -p "$(dirname "$packed")"
tool/signing.sh sign "$built" "$packed"
