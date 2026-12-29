---
name: handover
description: Run every Loopd check before handing work to the owner, then write the hand-over message. Use for /handover, "run the checks", "ready for review".
---

# Hand-over checks

Run from the repo root with CI's Flutter: `export PATH=~/fvm/versions/3.47.9/bin:$PATH`.
Run every step even if one fails, then report each as pass or fail with the failing lines. Never call a failure a pass.

First, always: `dart run build_runner build`, then `dart format lib`. If a `.g.dart` file changes, keep the change. GitHub's checks fail when one is out of date, even if only a comment or a line in its source changed (#149 to #151 failed this way).

Only when needed:
- The database schema changed: `dart run drift_dev make-migrations` (`docs/architecture.md`).

1. `dart format -l 120 lib test packages/command_parser packages/sms_parser`, then the same with `--set-exit-if-changed` must change 0 files (files with a `// dart format width=80` header keep their own width)
2. `flutter analyze`
3. `dart run tool/check_architecture.dart`
4. In each folder under `packages/`: `dart analyze` and `dart test`
5. `flutter test --exclude-tags golden`
6. `flutter test --tags golden`. If goldens changed, look at the new images and say what changed.
7. `flutter build apk --flavor personal --release`
8. `flutter build apk --flavor store --release`
9. `ANDROID_HOME=~/Library/Android/sdk tool/check_apk_permissions.sh build/app/outputs/flutter-apk/app-store-release.apk android.permission.INTERNET android.permission.RECEIVE_SMS android.permission.READ_SMS` must say none are requested.
10. The privacy check (`/privacy-check`).
11. If the phone is connected, install the build (`/phone`).

## Keep the docs current

- `docs/mockups/README.md`: what was built differently from the drawings, and any change the owner asked for.
- `proposal-status.md`: the part's row and its "as built" note.
- `CLAUDE-HANDOFF.md`: START HERE and Next (no private details).
- `docs/architecture.md`: when a module's job or the database version changed.

## Then write the hand-over (short, simple English)

1. A table of the checks: pass or fail.
2. **What changed and why**, in a few bullets.
3. **How to test on the phone**: numbered steps, each with what the owner should see.
4. **Not tested / Not Yet Verified**, including everything on iOS.

Do not commit, push or open a PR: wait for the owner's approval (CLAUDE.md, Git workflow).

## After the owner says "approved"

1. Run the privacy check again while the changes are still uncommitted.
2. Commit on the branch with a Conventional Commit message (`feat:`, `fix:`, `docs:` …) ending with the Co-Authored-By line the system gives.
3. `git push -u origin <branch>`
4. Give the compare link from CLAUDE.md (Git workflow, rule 8) with the branch name (`gh` is not installed). Never merge: the owner merges.
