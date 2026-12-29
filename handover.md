# Handover

## Current state

- Version: `v1.1.1` (production), requested by the owner on 2026-12-29 with the code of
  `v1.1.1-beta.5`. Check the GitHub releases page for the actual state.
- `v1.1.1` concludes `v1.1.1-beta.1` to `beta.5`. The owner did not confirm yet that the broken
  peer connections are gone.
- `v1.1.0` (production) was published on 2026-12-28 with the code of `v1.1.0-beta.2`.
- Pre-release `v1.1.0-beta.1` (NetBird 0.86.0, Teltonika RUTM and RUTX) is published since
  2026-12-28, from commit `8ba4d6e`: 18 bundles and `SHA256SUMS`.
- Pre-release `v1.1.0-beta.2` is published since 2026-12-28, from commit `85bb472`. It adds
  `deploy.sh`. The owner asked for it in `v1.1.0`.
- A draft `v1.1.0-beta.2` (commit `439e904`) is the rest of a cancelled run. The owner can
  delete it: a session has no permission to delete releases.
- `v1.0.0` was never published. `v1.1.0` includes it.
- The repository is now `monarsh/OpenWrt-RutOS-RPi-Netbird-LuCI-VuCI`. In the session
  that did this work, only the old name `monarsh/netbird-openwrt` had access.
- NetBird 0.86.0, package release 3, since 2026-12-28 (`v1.0.0` has 0.85.2, release 3).
  `luci-app-netbird` 1.0.0-1.
- 15 package sets: OpenWrt 19.07.5, 21.02.7, 23.05.6, 25.12.2, 25.12.7 for
  `aarch64_generic`, `aarch64_cortex-a53`, `x86_64`.

## Rules from the owner

1. Use semantic versioning.
2. Publish each fix or change as a pre-release with a tag (for example `v1.0.1-beta.1`).
3. Release a production version only when the owner asks for it.
4. A production version concludes its pre-releases. Write its notes in `releases.md`.
5. After each fix or change: update this file, commit, and push to `main`.
6. GitHub Actions: use a GitHub-hosted runner while the repository is public, and a
   self-hosted runner if it is private. It is public since 2026-12-24.
7. Reply to the owner in Simplified Technical English: answer first, then the
   reason, then the steps. Maximum 15 lines, 20 words in a sentence.

## How to publish

A Claude session cannot create tags or releases directly, but it can push to `main` and start
the workflow (since 2026-12-28).

1. Add a section `## Changes in <version>` to this file. For a production version,
   add `## <version>` to `releases.md`.
2. Push to `main`.
3. Start the workflow: Actions > Release > Run workflow, and enter the version.
   An optional commit ID builds an older commit. A session sends this request, with the
   header `Content-Type: application/json`:
   `POST /repos/monarsh/netbird-openwrt/actions/workflows/release.yml/dispatches`
   and the body `{"ref":"main","inputs":{"version":"<version>"}}`.
4. Do not start it for a production version before the owner asks for it.

The workflow builds all sets, creates the tag and publishes the release.

## Files

- `.github/workflows/release.yml`: build and release on GitHub-hosted runners.
- `net/netbird/`: package, init script, patch, `netbird-run` and
  `netbird-wan.hotplug` (both also in the RutOS packages), `netbird-firewall.hotplug` (fw3 only).
- `luci-app-netbird/`: LuCI page and its backend `/usr/libexec/netbird-luci`.
- `deploy.sh`: installs the bundles on routers, and the official NetBird package on Raspberry Pi,
  from the computer of the owner (SSH).
- `build.sh`: downloads the official SDKs and builds the packages.
- `rutos/`: packages for Teltonika RUTM and RUTX. `rutos/build.sh 7.27/rutm|7.27/rutx|7.26/rutm|7.26/rutx|7.23/rutx|7.19/rutm`
  builds one bundle without the Teltonika SDK.
  - `patches/`: only for RutOS. `netbird/`: init script, `netbird-connect`, `netbird-status`.
  - `vuci-app-netbird-api/`: Lua API. `vuci-app-netbird-ui/`: Vue page. `scripts/`: install scripts.

## Changes in v1.1.1-beta.5

1. Fix: `deploy.sh` now upgrades routers with FriendlyElec firmware 19.07.5. Before, `opkg` stopped
   with `Cannot satisfy the following dependencies for netbird: kmod-ipt-nat6`, and the old NetBird
   continued to run. If `opkg` misses only `kmod-ipt-nat6` or `kmod-ipt-raw6`, and `ip6tables` can
   use the table, the script installs with `--force-depends`. Other missing packages still stop it.
2. Fix: `--free-space` now does a trial run also with `opkg` before it deletes the old NetBird.

The error was reproduced on 19.07.5 (x86_64), with the module removed from the `opkg` list. Tested
in virtual machines with 19.07, 21.02, 23.05, 25.12, RUTM 7.26 and RUTX 7.26. The packages have the
same source as in `v1.1.1-beta.1`. The owner used `beta.4` on two Raspberry Pi 5: both connected.

## Changes in v1.1.1-beta.4

1. New: `deploy.sh` supports Raspberry Pi OS, Debian and Ubuntu (`pi@address`, `sudo` without a
   password question). It installs the official `.deb` with the NetBird version of the bundles.
   It replaces a NetBird of the NetBird install script (only in `/usr/bin`), and never a newer version.
   With systemd, the installation runs in its own unit, so it completes if NetBird stops.
2. Fix: with `--free-space` on OpenWrt 25.12, the script first does a trial run of `apk`. Before, it
   deleted the old NetBird also if `apk` then refused the new package.
3. The repository has a new name: `OpenWrt-RutOS-RPi-Netbird-LuCI-VuCI`.

Tested in virtual machines: Debian 12 (arm64) through the NetBird tunnel and with `dpkg` busy,
Debian 13 (amd64), all four OpenWrt series, RUTM and RUTX 7.26. The 32-bit ARM program starts, but
a 32-bit system was not tested. Not tested on a real Raspberry Pi. The packages of the routers
have the same source as in `v1.1.1-beta.1`.

## Changes in v1.1.1-beta.3

1. New: package sets for OpenWrt 25.12.2 (21 bundles in total, 15 OpenWrt and 6 RutOS).
2. Fix: `deploy.sh` now finds the bundle for ARM routers with OpenWrt 25.12. Before, it failed with
   `no bundle for firmware '25.12.2', architecture 'aarch64'`. `apk --print-arch` shows only
   `aarch64`; the full name is in `/etc/apk/arch`.
3. New: `deploy.sh` accepts more than one key: `-i KEY1 -i KEY2`.
4. `deploy.sh` prefers the bundle for the exact OpenWrt version of the router.

Tested in virtual machines: OpenWrt 25.12.2 on ARM (armsr/armv8) and x86_64, upgrade from
`v1.1.0`, connection, ping. The packages have the same source as in `v1.1.1-beta.1`.

## Changes in v1.1.1-beta.2

1. Fix: `deploy.sh -i` with an RSA key now works on OpenWrt 19.07. Before, the login failed with
   `Permission denied (publickey)`, because new ssh versions disable the old RSA signature.
2. With `-i`, `deploy.sh` uses only this key and not the other keys of the SSH agent.

The packages are the same as in `v1.1.1-beta.1`. The message `Connection closed by ... port 5000`
of the owner was a wrong port: a web server uses it. SSH uses another port there.

## Changes in v1.1.1-beta.1

The owner reported on 2026-12-28: on OpenWrt, the connection to peers sometimes breaks until
a disconnect and connect. Two causes were reproduced in virtual machines and fixed:

1. Fix: with mwan3, NetBird stayed on a dead WAN if the link of this WAN was still up. Traffic
   stopped for 20 to 47 seconds, and after that it worked only through a relay. Now the
   connections of the dead WAN are deleted, and NetBird uses the other WAN directly. This also
   resets the other connections of the dead WAN. It is also in the RutOS packages.
2. Fix: on OpenWrt 19.07 and 21.02, a firewall restart removed the NetBird rules. Now NetBird
   restarts after it. The traffic comes back in about 15 seconds.

The package release is 3. It is not known which cause the owner had.

## Changes in v1.1.0-beta.2

1. New: `deploy.sh` installs or upgrades NetBird on one or many routers with SSH. It selects
   the bundle for the firmware and architecture of each router. It is also a release file.
2. Fix: the upgrade steps for a small OpenWrt 25.12 router wait for the end of NetBird. Before,
   the space was not free in time, and the upgrade could fail without a NetBird program.

3. Fix: if something killed NetBird during a start or stop, its iptables rules stayed and
   NetBird could not start again before a reboot (`Chain already exists`). The new
   `netbird-run` removes only the old NetBird rules before each start.

NetBird is still 0.86.0. The package release is 2.

## Changes in v1.1.0-beta.1

1. New: packages for the Teltonika RUTM (RutOS 7.27, 7.26 and 7.19) and RUTX (RutOS 7.27, 7.26 and 7.23)
   series, with a page in Services > VPN > NetBird.
2. The release workflow builds the RutOS bundles and accepts an optional commit ID.
3. NetBird 0.86.0 in all 18 bundles (12 OpenWrt, 6 RutOS). Before, it was 0.85.2.
   NetBird now writes its routing table name to `/etc/iproute2/rt_tables.d/netbird.conf`.
4. Fix: the version of the RutOS web page packages follows the NetBird version (1.0.86.0).
   Before, RutOS 7.26 and 7.27 refused an upgrade, because the page had the same version.
5. Fix: `procd` gives NetBird 30 seconds to stop (OpenWrt and RutOS). Before, it killed
   NetBird after 5 seconds. On a slow CPU, firewall rules could stay after a stop.

Limits:

- Tested in virtual machines with the RutOS files (RUTM 7.19, 7.26.1, 7.27.1 and 7.27.2, RUTX 7.23.7, 7.26.1 and 7.27.2), not on real routers.
- The packages have no Teltonika signature. Install them with SSH.
- A RutOS firmware upgrade removes the packages. Install them again after it.
- On OpenWrt 25.12, an upgrade needs space for the old and the new NetBird (about 45 MB
  more). If the space is too small, stop NetBird and delete `/usr/bin/netbird` first.

## Changes in v1.0.0-beta.1

These changes are in `v1.0.0`.

1. First packages and LuCI page.
2. Fix: `context deadline exceeded` on routers with mwan3. The default NetBird mark
   `0x1bd00` with the mwan3 mask `0x3f00` is `0x3d00`, a mwan3 blackhole rule.
   The init script sets `NB_FWMARK_BASE=0x1000000`.
3. Fix: `Extension MASQUERADE revision 0 not supported` on 25.12 with mwan3.
   mwan3 installs `iptables-nft`, and NetBird then selects iptables. The patch
   `100-prefer-nftables.patch` adds `NB_PREFER_NFTABLES`. The init script sets it
   on systems with fw4.

## RutOS facts

- All RUTM models use one firmware: MT7621, `mipsle` softfloat, kernel 6.12.
- All RUTX models use one firmware: IPQ40xx, ARMv7 with NEON, kernel 6.6.
- Both have fw3, iptables-legacy, mwan3 and the same web interface files.
- RUTM 7.19 is different from 7.27: OpenWrt package format, architecture `mipsel_24kc`,
  kernel 6.6 without IPv6 NAT, no event `firewall.restart`. `netbird-connect` disables IPv6
  if IPv6 NAT is missing. `rutos/7.19/` adds a hotplug script that sends the event.
  Teltonika changed the format in 7.26. Versions 7.20 to 7.25 are not checked, except RUTX 7.23.7.
- RUTX 7.23.7 has the OpenWrt package format (architecture `arm_cortex-a7_neon-vfpv4`,
  kernel 6.6.126) but has IPv6 NAT and the event `firewall.restart`. It needs no extra files.
- RutOS 7.26.1 has the format, the kernel and the modules of 7.27, so the 7.26 and 7.27
  bundles have the same packages. Only `default_postrm` is missing before 7.27, so the
  package scripts call the default functions only if they exist.
- RUT2M (RUT200, RUT241, RUT260) cannot hold NetBird. RutOS 7.20 leaves 4.2 MB of the
  16 MB flash free. The NetBird binary needs 9.4 MB with the strongest xz compression.
  The kernel has no USB storage driver. These routers have 128 MB of memory.
- Only `/etc` and `/usr/local` are writable. `opkg` installs in `/usr/local`.
- The kernel has no `xt_addrtype` and no nftables NAT. `200-no-addrtype.patch` adds
  `NB_NO_ADDRTYPE`. With it, the rule for redirected traffic matches the NetBird
  address of the router only, not its other local addresses.
- NetBird gives the full status to root only. The web server is not root, so
  `netbird-status` writes `/var/run/netbird/status.json` when the page asks.
  The web server can write only to `/var/run/netbird/req`.
- `/etc/init.d/netbird stop` removes the procd triggers. Use `restart` to stop a
  disabled service, or the page cannot start it again.
- `fw3 restart` removes the NetBird rules. RutOS then sends the event
  `firewall.restart`, and the init script restarts NetBird.
- The files of Teltonika have a restrictive licence. Do not put them in this repository.

## Test results

- RutOS 7.27.1 files in a MIPS virtual machine (256 MB, OpenWrt kernel 6.12 without the
  modules that RutOS lacks), with a local NetBird server and one Linux peer:
  - Pass: install, reinstall, uninstall, start at boot, page, wrong input, enable, disable,
    browser login address, setup key, logout, traffic in both directions, firewall restart.
  - NetBird uses about 54 MB of memory.
  - The same tests pass on RUTX: RutOS 7.27.2 files in an ARMv7 virtual machine (256 MB,
    OpenWrt kernel 6.6). NetBird uses about 48 MB of memory there. The browser login
    address and the reinstallation were tested on RUTM 7.27 only.
  - The same tests pass on RUTM 7.19 (OpenWrt kernel 6.6): about 52 MB of memory.
  - They also pass on RUTX 7.23.7 and 7.26.1 (about 49 MB of memory), and on RUTM 7.26.1 and
    7.27.2 (about 52 MB). The first boot of these virtual machines takes 2 to 3 minutes.
  - Use `ping -I wt0` in these virtual machines. A plain ping also reaches the test peer
    without NetBird, through the QEMU network. RUTX 7.23.7 and 7.26.1 (boot, firewall restart) and
    RUTM 7.19, 7.26.1 and 7.27.2 (boot, firewall restart) pass with this check.
  - `netbird-run`: NetBird was killed at 8 moments of a start or stop on all four OpenWrt
    releases and all six RutOS versions. It connected again each time. Other rules for `wt0` stay.
  - NetBird traffic comes back 12 to 34 seconds after a firewall restart.
  - NetBird iptables tests pass. Three IPv6 tests cannot run: they need `veth`.
  - Not tested: real routers, a mobile connection, mwan3 with more than one WAN, exit node,
    routes to the LAN, installation from the web page.

- x86_64 virtual machines, all four OpenWrt releases: install and LuCI buttons pass.
  With 0.86.0: upgrade from 0.85.2, login with a setup key, and traffic in both directions
  to a peer (`ping -I wt0`, 8 MB download) pass on all four.
- RutOS with 0.86.0: upgrade from 0.85.2, traffic (`ping -I wt0`, 8 MB download), firewall
  restart and uninstall pass on RUTM 7.19, 7.26.1, 7.27.2 and RUTX 7.23.7, 7.26.1, 7.27.2.
- 0.86.0 has the same firewall code as 0.85.2 (`client/firewall` has no difference), so
  the firewall tests were not repeated.
- Do not build two sets of one OpenWrt release at the same time in one `WORK` folder. The
  SDKs share `src/`, and one build can delete the `.hash` file of the other.
- NetBird privileged firewall tests pass on all four. Not run: performance tests,
  and tests that need network namespaces or `veth`, which these kernels lack.
- 25.12 with mwan3 dependencies: the MASQUERADE error occurs without the patch
  setting and does not occur with it.
- ARM packages: the binaries start in an emulator. No test on ARM kernels here.

- NanoPi R2S, FriendlyElec firmware 19.07.5 (kernel 5.10.2, `aarch64_cortex-a53`): release 3
  installs and the service runs. `opkg` reports `kmod-ipt-nat6` as missing, but the kernel
  has IPv6 NAT. Keep this dependency: on official OpenWrt, NetBird needs the module if
  the network has IPv6 addresses. Login and traffic on this router are not confirmed.

## Open items

- The owner must confirm fix 3 on the NanoPi R5S-LTS. Fix 2 works there: login passes.
- One RUTX 7.23.7 test showed Enable = off after the page API reported success. Eleven
  repeats and a new full test passed. The cause is not known.
- The owner must test `v1.1.0-beta.1` on a real RUTM and a real RUTX.
- The owner must test `v1.1.1` on the OpenWrt routers with the broken connections.
- Exit node with mwan3 is not tested. mwan3 can change the mark, which can cause
  a routing loop.
- Official OpenWrt has no R2S image for 19.07, and R5S and CLT-R30B1 images only
  in 25.12. Other firmware must supply matching `kmod-wireguard` and `kmod-tun`.

## Facts for deploy.sh

- RutOS 7.19 and 7.23 say "OpenWrt 21.02" in `/etc/openwrt_release`. `/etc/version` has the
  RutOS version, so the script reads that file first.
- An upgrade with `opkg` replaces the program in place: 17 MB free is sufficient (measured).
  `apk` keeps the old program until the new one is complete, so it needs the full size.
- The installation runs on the router without a terminal, because an upgrade through NetBird
  stops the SSH connection. The script reads the result from `/tmp/netbird-deploy`.
- Tested: all four OpenWrt releases (upgrade, upgrade through NetBird, first installation,
  small space, damaged bundle, wrong firmware, no connection, GitHub download), and an
  upgrade on RUTM 7.19, 7.26.1, 7.27.2 and RUTX 7.23.7, 7.26.1, 7.27.2, all in virtual machines.

## Facts about broken connections

- mwan3 stores its WAN in the mark of each connection. WireGuard sends a packet each 25
  seconds, so its connection never expires and stays on the old WAN.
- mwan3 of 19.07 sends the hotplug event `ifdown` for a dead WAN, newer versions send
  `disconnected`. `/proc/net/nf_conntrack` accepts an address and deletes its connections
  (OpenWrt kernel patch). It is not known if the kernel of Teltonika has this patch.
- `fw3 restart` removes all rules of other programs, `fw3 reload` keeps them. NetBird has a
  monitor for nftables (fw4), but not for iptables.
- These cases recover without a fix: a lost default route, and `ifdown`/`ifup` of the WAN.
- If the problem occurs again, ask for the output of `netbird status -d`, `ip rule`,
  `mwan3 status` and `/var/log/netbird/client.log` before the owner reconnects.

## Notes for the build

- The SDKs contain links to tools of the build server. `build.sh` replaces them.
- `rpcd` leaks its pipes to programs that it starts. The LuCI backend must start
  its worker with `start-stop-daemon -b`, or LuCI requests time out.
- `build.sh` downloads the NetBird source itself. The address that the SDK makes gave
  error 403 in a clean build. One set of each OpenWrt release now builds from empty folders.
- NetBird firewall tests need the build tag `privileged`.
