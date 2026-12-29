# NetBird for OpenWrt (LuCI) and Teltonika RutOS (VuCI)

## OpenWrt devices

| Device | Architecture |
|---|---|
| NanoPi R2S, NanoPi R5S-LTS | `aarch64_generic` |
| CreatLentem CLT-R30B1 (112M) | `aarch64_cortex-a53` |
| x86_64 | `x86_64` |

OpenWrt releases: 19.07.5, 21.02.7, 23.05.6, 25.12.2, 25.12.7.

Get the bundle for your release and architecture from the GitHub releases page.
On the router, `opkg print-architecture` or `apk --print-arch` shows the architecture.
Always use that result: FriendlyElec firmware 19.07.5 for the NanoPi R2S uses
`aarch64_cortex-a53`, not `aarch64_generic`.

## Install

Extract the bundle on the router. Then run the commands for your release.

OpenWrt 19.07, 21.02, 23.05:

    opkg update
    opkg install ./netbird_*.ipk ./luci-app-netbird_*.ipk

FriendlyElec firmware can show `Cannot satisfy the following dependencies: kmod-ipt-nat6`.
Its kernel contains this module, but `opkg` does not know it. If the next lines show
`Configuring netbird`, the installation is complete. `ip6tables -t nat -L` must show no error.
If `opkg` stops with `Cannot install package netbird`, use `deploy.sh`. It checks this function
and then installs NetBird. By hand: `opkg install --force-depends ./netbird_*.ipk`.

OpenWrt 25.12:

    apk update
    apk add --allow-untrusted ./netbird-*.apk ./luci-app-netbird-*.apk

Then open LuCI > Services > NetBird.

To upgrade, run the same install commands with the new bundle. The settings stay.

An upgrade needs free space for the old and the new NetBird. If the router shows
`No space left on device`, run these commands first. Use a LAN connection, because
this stops NetBird. Do not remove the package: that also removes the kernel modules.

    /etc/init.d/netbird stop
    while pidof netbird; do sleep 1; done
    rm /usr/bin/netbird

## Teltonika RUTM and RUTX series (RutOS)

| Series | RutOS | Bundle |
|---|---|---|
| All RUTM models | 7.27 | `netbird-*-rutos-7.27-rutm.tar.gz` |
| All RUTM models | 7.26 | `netbird-*-rutos-7.26-rutm.tar.gz` |
| All RUTM models | 7.19 | `netbird-*-rutos-7.19-rutm.tar.gz` |
| All RUTX models | 7.27 | `netbird-*-rutos-7.27-rutx.tar.gz` |
| All RUTX models | 7.26 | `netbird-*-rutos-7.26-rutx.tar.gz` |
| All RUTX models | 7.23 | `netbird-*-rutos-7.23-rutx.tar.gz` |

They are tested with the RutOS files in virtual machines (RUTM 7.19, 7.26.1, 7.27.1 and 7.27.2,
RUTX 7.23.7, 7.26.1 and 7.27.2), not on real routers. Do not use them on other series.
RutOS 7.19 has no IPv6 NAT, so NetBird uses IPv4 only there.

1. Copy the bundle to `/tmp` on the router. Connect with SSH as `root`.
2. Run these commands:

       cd /tmp && tar xzf netbird-*-rutos-*.tar.gz
       opkg install ./netbird_*.ipk ./vuci-app-netbird-api_*.ipk ./vuci-app-netbird-ui_*.ipk

3. Open the web page > Services > VPN > NetBird. Set Enable and click Save & Apply.
4. Open the login address on the page, or enter a setup key.

To upgrade, delete old bundles and `.ipk` files from `/tmp`. Then do steps 1 and 2 with the
new bundle. The settings stay.

NetBird uses about 48 MB of storage and 55 MB of memory. The packages have no
Teltonika signature. A firmware upgrade removes them: install them again after it.

## Deploy from your computer

`deploy.sh` installs or upgrades NetBird on one or many routers with SSH. It finds the
firmware and the architecture of each router and selects the correct bundle. It works for all
OpenWrt and RutOS bundles above. The settings stay. Your computer needs Linux, macOS or
Windows with WSL, and `ssh` and `curl`.

1. Get `deploy.sh` from the GitHub releases page or from this repository.
2. Look at the plan. This command changes nothing:

       sh deploy.sh --dry-run root@192.168.1.1

3. Install:

       sh deploy.sh root@192.168.1.1

For many routers, write one address in each line of a file, for example `root@10.0.0.1:2222`:

    sh deploy.sh -f routers.txt

The script uses the bundles in `bundles/` next to it. Without them, it downloads the newest
production release and checks the checksum. `-v v1.1.0-beta.2` selects a release.
`-i KEY` selects an SSH key. For more keys, repeat it: `-i KEY1 -i KEY2`. Without a key, `ssh` asks for the password of each router.

- The script does one router at a time and shows all results at the end.
- It stops for a router with no matching bundle or too little space, and continues with the next.
- If the space is too small for an upgrade, `--free-space` deletes the old NetBird first.
  Use the LAN address of the router for this.
- A first installation on OpenWrt needs an internet connection on the router.

### Raspberry Pi

The script also installs or upgrades NetBird on Raspberry Pi OS, Debian and Ubuntu (64-bit ARM,
32-bit ARM and x86_64). Add the computer to the list, for example `pi@10.0.0.40`.

- The user must have `sudo` with no password question.
- The script downloads the official NetBird package with the version of the bundles, and
  checks its checksum. The computer itself needs no internet connection for this.
- It never replaces a newer NetBird version.
- There is no web page. After a first installation, run `sudo netbird up` on the computer.

## Build

`./build.sh` builds all sets. `./build.sh 25.12.7/x86_64` builds one set.
The script puts packages in `dist/` and archives in `bundles/`.
It needs Go 1.26 or later on the build host.

`rutos/build.sh 7.27/rutm`, `7.27/rutx`, `7.26/rutm`, `7.26/rutx`, `7.23/rutx` or
`7.19/rutm` builds one RutOS bundle. It also needs Node.js 20 or later.

## Versions

This project uses semantic versioning. See `releases.md` for production releases
and `handover.md` for the current state.
