#!/bin/sh
# Check the layout of a built BusyBoxV module zip.
# Usage: module/verify-zip.sh <zip>
set -eu
ZIP="$1"
LIST="$(mktemp)"
trap 'rm -f "$LIST"' EXIT
unzip -Z1 "$ZIP" | sort > "$LIST"
for path in \
  META-INF/com/google/android/update-binary \
  META-INF/com/google/android/updater-script \
  module.prop customize.sh uninstall.sh LICENSE SOURCE.txt README.md \
  bin/arm64-v8a/busybox bin/armeabi-v7a/busybox bin/x86_64/busybox; do
  grep -Fxq "$path" "$LIST" || { echo "missing from zip: $path" >&2; exit 1; }
done
if grep -Ei '\.(jks|keystore|p12|pem|env)$|(^|/)\.git' "$LIST"; then
  echo "zip contains key material or VCS files" >&2
  exit 1
fi
unzip -p "$ZIP" META-INF/com/google/android/updater-script | grep -Fxq '#MAGISK'
unzip -p "$ZIP" module.prop | grep -Fxq 'id=busyboxv'
unzip -p "$ZIP" module.prop | grep -Fxq 'author=Victorious'
unzip -p "$ZIP" module.prop | grep -Eq '^versionCode=[0-9]+$'
echo "zip layout OK: $ZIP"
