#!/bin/sh
# Build the BusyBoxV root module zip.
# Usage: module/build.sh <artifacts-dir> <out-dir>
#   <artifacts-dir> holds one folder per ABI with busybox (and applets.txt),
#   named like the CI artifacts: busybox-arm64-v8a/, busybox-armeabi-v7a/,
#   busybox-x86_64/ (the "busybox-" prefix is optional).
# Writes <out-dir>/busyboxv-root-module-<version>.zip. Needs python3 for zipping.
set -eu

ART="${1:?usage: module/build.sh <artifacts-dir> <out-dir>}"
OUT="${2:?usage: module/build.sh <artifacts-dir> <out-dir>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
VERSION="$(sed -n 's/^version=//p' "$HERE/module.prop")"
[ -n "$VERSION" ] || { echo "module.prop has no version" >&2; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$STAGE/META-INF/com/google/android"
cp "$HERE/META-INF/com/google/android/update-binary" "$HERE/META-INF/com/google/android/updater-script" \
  "$STAGE/META-INF/com/google/android/"
cp "$HERE/module.prop" "$HERE/customize.sh" "$HERE/uninstall.sh" "$HERE/README.md" "$STAGE/"
cp "$REPO/LICENSE" "$STAGE/LICENSE"

for abi in arm64-v8a armeabi-v7a x86_64; do
  src=""
  for cand in "$ART/busybox-$abi" "$ART/$abi"; do
    if [ -f "$cand/busybox" ]; then src="$cand"; break; fi
  done
  [ -n "$src" ] || { echo "missing busybox for $abi under $ART" >&2; exit 1; }
  mkdir -p "$STAGE/bin/$abi"
  cp "$src/busybox" "$STAGE/bin/$abi/busybox"
  if [ -f "$src/applets.txt" ]; then
    cp "$src/applets.txt" "$STAGE/bin/$abi/applets.txt"
  fi
done

COMMIT="$(git -C "$REPO" rev-parse HEAD 2>/dev/null || echo unknown)"
{
  echo "BusyBoxV root module $VERSION, by Victorious."
  echo "BusyBox is GPL version 2 (see LICENSE). The matching source is"
  echo "https://github.com/Victorious93/BusyBoxV at commit $COMMIT"
  echo
  echo "SHA-256 of the bundled binaries:"
  (cd "$STAGE" && sha256sum bin/*/busybox)
} > "$STAGE/SOURCE.txt"

mkdir -p "$OUT"
ZIP="$(cd "$OUT" && pwd)/busyboxv-root-module-$VERSION.zip"
rm -f "$ZIP"
python3 - "$STAGE" "$ZIP" <<'PY'
import os, sys, zipfile
stage, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in os.walk(stage):
        dirs.sort()
        for name in sorted(files):
            full = os.path.join(root, name)
            rel = os.path.relpath(full, stage)
            info = zipfile.ZipInfo(rel, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            executable = rel.endswith((".sh", "update-binary", "/busybox"))
            info.external_attr = (0o100000 | (0o755 if executable else 0o644)) << 16
            with open(full, "rb") as f:
                z.writestr(info, f.read())
PY
echo "$ZIP"
