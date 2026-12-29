#!/usr/bin/env bash
# Loopd's own signing key (ADR 0017). It stays on the owner's Mac, outside git.
#
#   tool/signing.sh setup            makes the key, once. The owner runs this.
#   tool/signing.sh sign IN OUT      signs a built APK for the phone.
#
# The phone's first builds were signed with the Mac's debug key. Android takes
# the new key as an update only with the lineage, a proof signed by the old
# key, so every signing needs both keys and the lineage.
set -euo pipefail

dir="${LOOPD_SIGNING_DIR:-$HOME/.loopd-signing}"
item="${LOOPD_SIGNING_ITEM:-loopd-signing}"
sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
apksigner="$(ls -d "$sdk"/build-tools/*/apksigner | sort -V | tail -1)"
old=(--ks "$dir/old-debug.keystore" --ks-pass pass:android)
new=(--ks "$dir/loopd.p12" --ks-pass env:LOOPD_KEY_PASSWORD)

# The password lives in the Mac's Keychain and is never printed.
read_password() {
  LOOPD_KEY_PASSWORD="$(security find-generic-password -a loopd -s "$item" -w)" || {
    echo "No signing password in the Keychain. Run: tool/signing.sh setup" >&2
    exit 1
  }
  export LOOPD_KEY_PASSWORD
}

case "${1:-}" in
  setup)
    if [[ -e "$dir/loopd.p12" ]]; then
      echo "The key is already there: $dir. Nothing was changed."
      exit 0
    fi
    if ! security find-generic-password -a loopd -s "$item" > /dev/null 2>&1; then
      echo "Choose a password for the signing key, at least 6 characters. You type it twice."
      security add-generic-password -a loopd -s "$item" -w
    fi
    read_password
    umask 077
    # Made in a new folder and moved in one step, so a failure leaves no half key.
    work="$(mktemp -d "$HOME/.loopd-signing-new.XXXXXX")"
    trap 'rm -rf "$work"' EXIT
    cp "$HOME/.android/debug.keystore" "$work/old-debug.keystore"
    keytool -genkeypair -keystore "$work/loopd.p12" -storetype PKCS12 -alias loopd \
      -keyalg RSA -keysize 4096 -validity 18250 -dname "CN=Loopd" \
      -storepass:env LOOPD_KEY_PASSWORD
    "$apksigner" rotate --out "$work/lineage" \
      --old-signer --ks "$work/old-debug.keystore" --ks-pass pass:android \
      --new-signer --ks "$work/loopd.p12" --ks-pass env:LOOPD_KEY_PASSWORD
    [[ ! -e "$dir" ]] || { echo "$dir exists without a key. Look inside it first." >&2; exit 1; }
    mv "$work" "$dir"
    echo
    echo "Done. The key is in $dir (three files)."
    echo "Now keep a safe copy of that folder and the password somewhere other than this Mac."
    ;;
  sign)
    [[ $# -eq 3 ]] || { echo "Usage: tool/signing.sh sign IN.apk OUT.apk" >&2; exit 1; }
    read_password
    "$apksigner" sign "${old[@]}" --next-signer "${new[@]}" --lineage "$dir/lineage" --out "$3" "$2"
    rm -f "$3.idsig"
    "$apksigner" verify --print-certs "$3" | grep -q "^Signer #1 certificate DN: CN=Loopd$" || {
      echo "Not signed with Loopd's key: $3" >&2
      exit 1
    }
    echo "Signed with Loopd's key: $3"
    ;;
  *)
    echo "Usage: tool/signing.sh setup | sign IN.apk OUT.apk" >&2
    exit 1
    ;;
esac
