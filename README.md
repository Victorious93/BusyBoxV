<div align="center">

<img src="docs/assets/banner.png" alt="BusyBoxV — Part of the Victorious Framework fleet" width="1280" />

# BusyBoxV

**One tested, static BusyBox with the full network and pentest applet list, shared by the whole Victorious fleet.**

Works on its own; fleet integration (droidcommand-AI) is optional

<p>
  <a href="https://github.com/Victorious93/BusyBoxV/releases"><img src="https://img.shields.io/github/v/release/Victorious93/BusyBoxV?include_prereleases&style=flat-square&label=Release&labelColor=0B0F1A&color=00E5FF" alt="Latest release" /></a>
  <img src="https://img.shields.io/badge/License-GPL--2.0-FF2BD6?style=flat-square&labelColor=0B0F1A" alt="License: GPL-2.0" />
  <a href="https://github.com/Victorious93/BusyBoxV/actions/workflows/fleet-build.yml"><img src="https://img.shields.io/github/actions/workflow/status/Victorious93/BusyBoxV/fleet-build.yml?branch=master&style=flat-square&label=CI&labelColor=0B0F1A&color=00E5FF" alt="CI" /></a>
  <img src="https://img.shields.io/badge/Builds-arm64%2C%20arm%2C%20x86_64-00E5FF?style=flat-square&labelColor=0B0F1A" alt="Builds: arm64, arm, x86_64" />
  <a href="https://victorious-framework.pages.dev"><img src="https://img.shields.io/badge/Fleet-Victorious_Framework-FF2BD6?style=flat-square&labelColor=0B0F1A" alt="Victorious Framework fleet" /></a>
</p>

</div>

## What it is

BusyBoxV is Victorious's copy of [BusyBox](https://busybox.net) for the fleet. It follows upstream and adds a fleet build setup, so every fleet app can use the same static binary. Apps like [VictorDrax](https://github.com/Victorious93/victordrax) bundle the per-ABI `busybox` from the CI artifacts and check its SHA-256. No fleet app is required to use it, and BusyBoxV is never a hard dependency.

## What Victorious added

Only files in `victorious/`, `module/` and `.github/workflows/`. The rest is upstream BusyBox, unchanged.

- `victorious/fleet_defconfig`: the fleet build settings. It is upstream `make defconfig` plus static linking and the network and pentest tools: nc, telnet, telnetd, httpd, tftp, tftpd, ftpd, ftpget, ftpput, ifconfig, ip, route, arp, arping, ping, ping6, traceroute, traceroute6, wget (with HTTPS), nslookup, netstat, whois, ntpd, tcpsvd, udpsvd, dnsd and more. `tc` is off because it does not build with newer Linux headers. `rpm` and `rpm2cpio` are off because upstream `rpm.c` does not build for arm64 right now.
- `.github/workflows/fleet-build.yml`: CI that cross-builds static binaries with zig cc (musl) for **arm64-v8a, armeabi-v7a and x86_64**, runs `busybox --list` on each (ARM runs under qemu-user), checks the key applets exist, and uploads the binaries and SHA-256 checksums as artifacts.
- `module/`: an optional root module for Magisk, KernelSU and APatch (see below).

## Get it

- **Binaries:** download the `busybox-<abi>` and `busybox-sha256sums` artifacts from the latest successful run of the [fleet-build workflow](https://github.com/Victorious93/BusyBoxV/actions/workflows/fleet-build.yml), or build it yourself (below).
- **Root module:** [latest release `module-v1.39.0-v1`](https://github.com/Victorious93/BusyBoxV/releases/latest) has `busyboxv-root-module-1.39.0-v1.zip` and `SHA256SUMS`.

## Optional root module (Magisk, KernelSU, APatch)

An optional, systemless way to put BusyBoxV on a rooted phone. It is by Victorious; BusyBox itself is by the BusyBox project.

- Picks the right static busybox for your phone (arm64-v8a, armeabi-v7a or x86_64) and installs it as `/system/xbin/busybox` (or `/system/bin/busybox` if there is no xbin folder). The root manager overlays it; nothing on the real system partition changes.
- Links only the applets your phone does **not** already have, so Android's own toybox tools stay in charge. It never links `sh`, `ash`, `hush`, `su`, `init`, `linuxrc`, `login`, `reboot`, `poweroff` or `halt`.
- To install only the `busybox` binary, create the empty file `/data/adb/busyboxv/no-applets` before installing.
- Removing the module in your root manager undoes everything.
- Needs Magisk 20.4+, KernelSU or APatch.

[Certain] CI builds the zip, checks its layout and host-tests the installer script. [Certain] It has **not** been tested on a real rooted phone. Details: [module/README.md](module/README.md).

## Build it yourself

```sh
cp victorious/fleet_defconfig .config
yes "" | make oldconfig
victorious/build.sh arm64-v8a   # or armeabi-v7a, x86_64. Needs zig and the target binutils.
```

## Keeping up with upstream

```sh
git remote add upstream https://git.busybox.net/busybox
git fetch upstream && git merge upstream/master
```

The upstream BusyBox readme is kept in [`README`](README).

## License and credits

BusyBox is under the GNU GPL version 2 (see [LICENSE](LICENSE)), and BusyBoxV keeps that license. If you ship these binaries, you must also offer the matching source, which is this repo at the commit that built them. BusyBox is made by the BusyBox project and its many contributors. BusyBox names and trademarks stay with their owners. See also [VICTORIOUS.md](VICTORIOUS.md).

## Part of the Victorious fleet

Built by Victorious (Team Victorious). See the [fleet roster](https://github.com/Victorious93/victorious-fleet), live status in [fleet-manifest](https://github.com/Victorious93/fleet-manifest), and the [Victorious Framework site](https://victorious-framework.pages.dev).

## Security checks

`.github/workflows/security-scan.yml` scans for committed secrets (gitleaks, full git history) and known-vulnerable dependencies (osv-scanner, plus direct Gradle dependencies) on every pull request, on pushes to `master` and weekly. It is report-only: findings show as warnings and in the run summary, with secret values redacted, and never block a merge.
