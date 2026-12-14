# BusyBoxV: the Victorious fleet BusyBox

BusyBoxV is Victorious's shared copy of BusyBox for the whole fleet. It builds one tested,
static BusyBox with the full list of network and pentest tools, so every fleet app can use the
same binary.

Credit: this is by Victorious (Don Victor, Team Victorious). BusyBox itself is made by the
BusyBox project and its many contributors, see https://busybox.net. This repo follows upstream
`git://git.busybox.net/busybox` and adds only files in `victorious/` and `.github/workflows/`.

## License

BusyBox is under the GNU GPL version 2 (see `LICENSE`). BusyBoxV keeps that license. If you ship
these binaries, you must also offer the matching source, which is this repo at the commit that built them.

## What is added

- `victorious/fleet_defconfig`: the fleet build settings. It is upstream `make defconfig` plus
  static linking and the network and pentest tools: nc, telnet, telnetd, httpd, tftp, tftpd, ftpd,
  ftpget, ftpput, ifconfig, ip, route, arp, arping, ping, ping6, traceroute, traceroute6, wget (with HTTPS),
  nslookup, netstat, whois, ntpd, tcpsvd, udpsvd, dnsd and more. `tc` is off because it does not
  build with newer Linux headers. rpm and rpm2cpio are off because upstream rpm.c does not
  build for arm64 right now (a commented-out field is still used).
- `.github/workflows/fleet-build.yml`: CI that cross-builds static binaries with zig cc (musl) for
  arm64-v8a, armeabi-v7a and x86_64, runs `busybox --list` on each (ARM runs under qemu-user),
  checks the key applets exist, then uploads the binary and SHA-256 checksums as artifacts.

## Build it yourself

```sh
cp victorious/fleet_defconfig .config
yes "" | make oldconfig
victorious/build.sh arm64-v8a   # or armeabi-v7a, x86_64. Needs zig and the target binutils.
```

## How the fleet uses it

- Apps like VictorDrax bundle the per-ABI `busybox` from the CI artifacts and check its SHA-256.
- The optional root module in `module/` (Magisk, KernelSU or APatch) ships the same binary and links the applets the phone lacks.
- Fleet apps stay standalone. BusyBoxV is an optional add-on, never a hard requirement.

## Optional root module (Magisk, KernelSU, APatch)

`module/` builds an optional flashable zip that installs this BusyBox systemlessly on a rooted
phone and links only the applets the phone does not already have (it never hides toybox tools
and never links `sh`, `su`, `init`, `login` or the power commands). CI job `root-module` in
`fleet-build.yml` builds it from the three per-ABI binaries, checks its layout, runs host tests
of the installer script, and uploads it as the `busyboxv-root-module` artifact. Nothing is
published as a release. No fleet app needs it. Details: [module/README.md](module/README.md).

## Keeping up with upstream

```sh
git remote add upstream https://git.busybox.net/busybox
git fetch upstream && git merge upstream/master
```
