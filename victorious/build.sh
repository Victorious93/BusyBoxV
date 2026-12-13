#!/usr/bin/env bash
# Victorious fleet build: static BusyBox for one Android ABI, using zig as the C compiler (musl, bundled).
# Usage: victorious/build.sh <arm64-v8a|armeabi-v7a|x86_64>   (needs: zig, make, bzip2, and GNU binutils for the target)
set -euo pipefail
abi="${1:?usage: build.sh <arm64-v8a|armeabi-v7a|x86_64>}"
ZIG="${ZIG:-zig}"
case "$abi" in
  arm64-v8a)   target="aarch64-linux-musl";       prefix="aarch64-linux-gnu-" ;;
  armeabi-v7a) target="arm-linux-musleabi";       prefix="arm-linux-gnueabihf-"; extra="-mcpu=generic+v7a" ;;
  x86_64)      target="x86_64-linux-musl";        prefix="x86_64-linux-gnu-" ;;
  *) echo "unknown abi: $abi" >&2; exit 2 ;;
esac
extra="${extra:-}"
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/out/$abi"
wrap="$root/out/wrap-$abi"
rm -rf "$out" "$wrap"; mkdir -p "$out" "$wrap"
# The compiler wrapper: zig cc with the right musl target.
cat > "$wrap/${prefix}gcc" <<EOF
#!/bin/sh
exec $ZIG cc -target $target $extra "\$@"
EOF
chmod +x "$wrap/${prefix}gcc"
export PATH="$wrap:$PATH"
cd "$root"
make distclean >/dev/null 2>&1 || true
cp victorious/fleet_defconfig "$out/.config"
make O="$out" CROSS_COMPILE="$prefix" oldconfig </dev/null >/dev/null 2>&1 || (yes "" | make O="$out" CROSS_COMPILE="$prefix" oldconfig >/dev/null)
grep -q '^CONFIG_STATIC=y' "$out/.config"
make O="$out" CROSS_COMPILE="$prefix" CONFIG_EXTRA_CFLAGS="-Os" -j"$(nproc)"
"${prefix}strip" -o "$out/busybox-stripped" "$out/busybox"
echo "built: $out/busybox-stripped"
