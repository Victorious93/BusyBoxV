#!/system/bin/sh
# shellcheck shell=sh
# shellcheck disable=SC2034,SC2154
# BusyBoxV root module installer, by Victorious.
# Sourced by the Magisk, KernelSU or APatch module installer (busybox ash).
# MODPATH, ARCH, MAGISK_VER_CODE, KSU, APATCH, ui_print, abort and set_perm*
# come from the installer environment.
#
# BUSYBOXV_ROOT and BUSYBOXV_STATE_DIR are only for the host tests in
# module/tests/. On a phone they are unset, so the checks look at the real
# /system and notes go to /data/adb/busyboxv.

SYS="${BUSYBOXV_ROOT:-}"
STATE_DIR="${BUSYBOXV_STATE_DIR:-/data/adb/busyboxv}"

# Applets we never link, even when the phone lacks them, because a stray
# copy on PATH can change how the system boots, logs in or powers off.
NEVER_LINK="busybox sh ash hush su init linuxrc login reboot poweroff halt"

# APatch also exports KSU=true for compatibility, so it must be tested first.
detect_manager() {
  if [ "$APATCH" = "true" ]; then
    MANAGER="APatch ${APATCH_VER:-} (${APATCH_VER_CODE:-?})"
  elif [ "$KSU" = "true" ]; then
    MANAGER="KernelSU ${KSU_VER:-} (${KSU_VER_CODE:-?})"
  elif [ -n "$MAGISK_VER_CODE" ]; then
    MANAGER="Magisk ${MAGISK_VER:-} ($MAGISK_VER_CODE)"
  else
    MANAGER=""
  fi
}

pick_abi() {
  case "$ARCH" in
    arm64) ABI="arm64-v8a" ;;
    arm) ABI="armeabi-v7a" ;;
    x64) ABI="x86_64" ;;
    *) ABI="" ;;
  esac
}

# True when the phone already has a command with this name in a system folder.
on_phone() {
  for d in /system/bin /system/xbin /system_ext/bin /product/bin /vendor/bin /odm/bin; do
    [ -e "$SYS$d/$1" ] && return 0
  done
  return 1
}

never_link() {
  for n in $NEVER_LINK; do
    [ "$n" = "$1" ] && return 0
  done
  return 1
}

detect_manager
[ -n "$MANAGER" ] || abort "! Unsupported installer: need Magisk 20.4+, KernelSU or APatch."
ui_print "- Root manager: $MANAGER"

pick_abi
[ -n "$ABI" ] || abort "! No BusyBoxV build for CPU type '$ARCH' (arm64, arm and x64 are supported)."
ui_print "- CPU type: $ARCH ($ABI)"

SRC_DIR="$MODPATH/bin/$ABI"
[ -f "$SRC_DIR/busybox" ] || abort "! busybox for $ABI is missing from this zip. Download the module again."

# Put busybox in /system/xbin when the phone has that folder, else /system/bin.
if [ -d "$SYS/system/xbin" ]; then
  BIN_REL="system/xbin"
else
  BIN_REL="system/bin"
fi
BIN_DIR="$MODPATH/$BIN_REL"
mkdir -p "$BIN_DIR"
cp -f "$SRC_DIR/busybox" "$BIN_DIR/busybox" || abort "! Could not copy busybox."
chmod 0755 "$BIN_DIR/busybox"
ui_print "- Installed busybox to /$BIN_REL/busybox"

LINKED=0
SKIPPED=0
mkdir -p "$STATE_DIR"
: > "$STATE_DIR/linked-applets.txt"
if [ -f "$STATE_DIR/no-applets" ]; then
  ui_print "- $STATE_DIR/no-applets found: not linking any applets"
else
  if [ -f "$SRC_DIR/applets.txt" ]; then
    APPLETS="$(cat "$SRC_DIR/applets.txt")"
  else
    APPLETS="$("$BIN_DIR/busybox" --list 2>/dev/null)"
  fi
  [ -n "$APPLETS" ] || abort "! Could not read the applet list."
  for a in $APPLETS; do
    case "$a" in
      */* | .*) SKIPPED=$((SKIPPED + 1)); continue ;;
    esac
    if never_link "$a" || on_phone "$a"; then
      SKIPPED=$((SKIPPED + 1))
      continue
    fi
    if ln -sf busybox "$BIN_DIR/$a"; then
      LINKED=$((LINKED + 1))
      echo "$a" >> "$STATE_DIR/linked-applets.txt"
    fi
  done
  ui_print "- Linked $LINKED applets; skipped $SKIPPED (already on the phone, or never linked)"
fi

# The per-ABI copies are only needed during install.
rm -rf "${MODPATH:?}/bin"

{
  echo "installed_by=$MANAGER"
  echo "abi=$ABI"
  echo "path=/$BIN_REL/busybox"
  echo "linked=$LINKED"
  echo "skipped=$SKIPPED"
} > "$STATE_DIR/install.log"

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm_recursive "$BIN_DIR" 0 0 0755 0755 u:object_r:system_file:s0
set_perm "$BIN_DIR/busybox" 0 0 0755 u:object_r:system_file:s0

ui_print "- Done. Reboot to use busybox. Remove the module to undo everything."
