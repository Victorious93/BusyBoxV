#!/system/bin/sh
# shellcheck shell=sh
# Run by Magisk, KernelSU or APatch when the BusyBoxV module is removed.
# The busybox binary and applet links live inside the module folder and go
# away with it. Only the notes written by customize.sh are left to clean up.

rm -rf /data/adb/busyboxv
