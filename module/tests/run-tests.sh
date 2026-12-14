#!/bin/sh
# shellcheck disable=SC2034,SC2329
# Host test for module/customize.sh. Runs the installer script with stand-ins
# for the Magisk/KernelSU/APatch helpers, against a fake system tree.
# Usage: module/tests/run-tests.sh <built-zip>
# Needs an x86_64 Linux host, because it runs the x86_64 busybox from the zip.
set -eu
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

# $1 case name, $2 manager (magisk|ksu|apatch|none), $3 ARCH, $4 phone has xbin (yes|no)
run_case() {
  c="$WORK/$1"
  mkdir -p "$c/mod" "$c/root/system/bin" "$c/root/vendor/bin" "$c/state"
  if [ "$4" = yes ]; then mkdir -p "$c/root/system/xbin"; fi
  # The fake phone already has ls (toybox) and a vendor ip.
  : > "$c/root/system/bin/ls"
  : > "$c/root/vendor/bin/ip"
  (cd "$c/mod" && unzip -q "$ZIP")
  (
    MODPATH="$c/mod"
    ARCH="$3"
    BUSYBOXV_ROOT="$c/root"
    BUSYBOXV_STATE_DIR="$c/state"
    MAGISK_VER_CODE=""
    KSU=""
    APATCH=""
    case "$2" in
      magisk) MAGISK_VER_CODE=27000 ;;
      ksu) KSU=true ;;
      apatch) APATCH=true; KSU=true ;;
    esac
    ui_print() { echo "$1"; }
    abort() { echo "$1"; exit 1; }
    set_perm() { :; }
    set_perm_recursive() { :; }
    # shellcheck disable=SC1091
    . "$c/mod/customize.sh"
  ) > "$c/out.txt" 2>&1
}

run_case magisk magisk x64 yes
c="$WORK/magisk"
[ -x "$c/mod/system/xbin/busybox" ] || fail "busybox not in system/xbin"
[ ! -e "$c/mod/bin" ] || fail "per-ABI bin folder left behind"
[ ! -e "$c/mod/system/xbin/ls" ] || fail "linked ls, which the phone already has"
[ ! -e "$c/mod/system/xbin/ip" ] || fail "linked ip, which /vendor/bin already has"
[ ! -e "$c/mod/system/xbin/sh" ] || fail "linked sh, which is never linked"
[ ! -e "$c/mod/system/xbin/reboot" ] || fail "linked reboot, which is never linked"
[ -L "$c/mod/system/xbin/nc" ] || fail "nc not linked"
[ "$(readlink "$c/mod/system/xbin/nc")" = busybox ] || fail "nc link target wrong"
"$c/mod/system/xbin/nc" --help 2>&1 | grep -qi busybox || fail "nc link does not run busybox"
grep -q '^abi=x86_64$' "$c/state/install.log" || fail "install.log abi"
grep -q 'Root manager: Magisk' "$c/out.txt" || fail "Magisk not reported"
echo "ok  magisk, x64, phone has xbin ($(wc -l < "$c/state/linked-applets.txt") applets linked)"

run_case ksu ksu x64 no
[ -x "$WORK/ksu/mod/system/bin/busybox" ] || fail "busybox not in system/bin"
grep -q 'Root manager: KernelSU' "$WORK/ksu/out.txt" || fail "KernelSU not detected"
echo "ok  kernelsu, phone without xbin uses system/bin"

run_case apatch apatch x64 yes
grep -q 'Root manager: APatch' "$WORK/apatch/out.txt" || fail "APatch not detected"
echo "ok  apatch is detected before kernelsu"

mkdir -p "$WORK/noapp/state"
: > "$WORK/noapp/state/no-applets"
run_case noapp magisk x64 yes
[ -x "$WORK/noapp/mod/system/xbin/busybox" ] || fail "busybox missing with no-applets"
[ "$(find "$WORK/noapp/mod/system/xbin" -type l | wc -l)" -eq 0 ] || fail "links made despite no-applets"
echo "ok  no-applets opt-out links nothing"

if run_case badarch magisk mips yes; then fail "mips did not abort"; fi
grep -q 'No BusyBoxV build' "$WORK/badarch/out.txt" || fail "wrong abort text for mips"
echo "ok  unsupported CPU aborts"

if run_case noroot none x64 yes; then fail "no root manager did not abort"; fi
grep -q 'Unsupported installer' "$WORK/noroot/out.txt" || fail "wrong abort text without a root manager"
echo "ok  no root manager aborts"

echo "all module host tests passed"
