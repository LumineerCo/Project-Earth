#!/usr/bin/env bash
# Export the signed, non-debuggable APK in an isolated editor profile.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-godot}"
sdk="$(realpath "${ANDROID_HOME:?Set ANDROID_HOME}")"
jdk="$(realpath "${JAVA_HOME:?Set JAVA_HOME}")"
bt="$sdk/build-tools/36.0.0"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.2.stable"
output="$(realpath -m "${1:?Supply the full output APK path}")"
test ! -e "$output" || { echo "Choose an unused output path"; exit 1; }
mkdir -p "$(dirname "$output")"
for file in "$bt/apksigner" "$bt/aapt2" "$bt/zipalign" "$sdk/platform-tools/adb" "$jdk/bin/keytool"; do test -x "$file"; done
test -s "$templates/android_release.apk"
umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export XDG_CONFIG_HOME="$work/config"
mkdir -p "$XDG_CONFIG_HOME/godot"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.7.tres" <<CONFIG
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$sdk"
export/android/java_sdk_path = "$jdk"
CONFIG
"$engine" --headless --export-release Android "$work/game.apk" >"$work/export.log" 2>&1 || { tail -60 "$work/export.log"; exit 1; }
if grep -E 'SCRIPT ERROR:|ERROR:' "$work/export.log"; then exit 1; fi
# A distinct local key can be supplied for a separate managed distribution.
# Public QA builds get an ephemeral signer, never a checked-in private key.
if [[ -z "${PE_KEYSTORE:-}" ]]; then
    export PE_KEY_PASSWORD="$(openssl rand -hex 24)"
    PE_KEYSTORE="$work/alpha.p12"
    "$jdk/bin/keytool" -genkeypair -storetype PKCS12 -keystore "$PE_KEYSTORE" \
      -storepass:env PE_KEY_PASSWORD -keypass:env PE_KEY_PASSWORD -alias earth \
      -dname "CN=Project Earth Noida Alpha 0.4.1,O=LumineerCo,C=IN" \
      -validity 3650 -keyalg RSA -keysize 3072 -noprompt
fi
python3 tools/finalize_android.py "$work/game.apk" "$work/signed.apk" \
  --template "$templates/android_release.apk" --build-tools "$bt" --keystore "$PE_KEYSTORE"
"$bt/apksigner" verify --print-certs "$work/signed.apk" | grep 'certificate SHA-256'
cp "$work/signed.apk" "$output"
sha256sum "$output"
