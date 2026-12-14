# BusyBoxV root module (Magisk, KernelSU, APatch)

An optional, systemless way to put the Victorious BusyBoxV build on a rooted phone.
By Victorious. BusyBox itself is by the BusyBox project (GPLv2).

## What it does

- Picks the right static busybox for your phone (arm64-v8a, armeabi-v7a or x86_64).
- Installs it as `/system/xbin/busybox` (or `/system/bin/busybox` when the phone has no xbin folder).
  Nothing on the real system partition changes; the root manager overlays it at boot.
- Links only the applets your phone does **not** already have, so it never hides
  Android's own toybox tools. It never links `sh`, `ash`, `hush`, `su`, `init`, `linuxrc`,
  `login`, `reboot`, `poweroff` or `halt`.
- Writes a short install log to `/data/adb/busyboxv/install.log` and the linked list to
  `/data/adb/busyboxv/linked-applets.txt`.

To install only the `busybox` binary with no applet links, create the empty file
`/data/adb/busyboxv/no-applets` before installing.

Removing the module in your root manager undoes everything.

## Root managers

- **Magisk 20.4+**: install the zip from the Modules tab.
- **KernelSU**: install from the Module tab. KernelSU runs `customize.sh` itself and ignores `META-INF`.
- **APatch**: install from the APModule tab. APatch also sets `KSU=true`, so the script checks for APatch first.

## Fleet apps

No fleet app needs this module. Apps like VictorDrax keep bundling and checking their own
busybox. This module is only for people who want busybox on their phone's PATH.

## Build and test

CI (`.github/workflows/fleet-build.yml`, job `root-module`) builds the zip from the
per-ABI build artifacts and uploads it as the `busyboxv-root-module` artifact. Nothing is
published as a release.

```sh
module/build.sh <artifacts-dir> out/        # artifacts-dir has busybox-<abi>/busybox
module/verify-zip.sh out/busyboxv-root-module-*.zip
module/tests/run-tests.sh out/busyboxv-root-module-*.zip   # x86_64 Linux host only
```

## License

GPL version 2. The zip carries `LICENSE` and `SOURCE.txt`, which names the exact BusyBoxV
commit that matches the binaries.
