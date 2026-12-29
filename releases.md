# Production releases

## v1.1.1

NetBird 0.86.0 (package release 3) and `luci-app-netbird` 1.0.0-1.
It concludes `v1.1.1-beta.1` to `v1.1.1-beta.5`.

**Packages**

- New: OpenWrt 25.12.2. The other OpenWrt and RutOS versions are the same as in `v1.1.0`.

**Fixes for broken peer connections**

- With two WANs (mwan3), NetBird moves to the other WAN if the internet of one WAN stops and its
  link stays up. Before, it stayed on the dead WAN. Other connections of the dead WAN also reset.
- On OpenWrt 19.07 and 21.02, a firewall restart no longer removes the NetBird rules permanently.
  NetBird restarts, and traffic returns in about 15 seconds.

**Deploy script (`deploy.sh`)**

- New: it installs and upgrades NetBird on Raspberry Pi OS, Debian and Ubuntu, for example `pi@10.0.0.40`.
- New: more than one SSH key: `-i KEY1 -i KEY2`.
- Fix: it finds the bundle for ARM routers with OpenWrt 25.12.
- Fix: it logs in to OpenWrt 19.07 with an RSA key.
- Fix: it upgrades FriendlyElec firmware 19.07.5. Before, it stopped with
  `Cannot satisfy the following dependencies for netbird: kmod-ipt-nat6`.
- Fix: `--free-space` does a trial run before it deletes the old NetBird.

**Known limits**

- The fixes passed in virtual machines. It is not confirmed that they solve all broken connections
  on real routers. It is not known if the WAN fix works with the kernel of Teltonika.
- The deploy script upgraded two Raspberry Pi 5. 32-bit Raspberry Pi systems are not tested.
- The other limits of `v1.1.0` still apply.

## v1.1.0

First published production release. NetBird 0.86.0 (package release 2) and `luci-app-netbird` 1.0.0-1.
It concludes `v1.1.0-beta.1` and `v1.1.0-beta.2`, and includes all changes of `v1.0.0`, which was not published.

**Packages**

- OpenWrt 19.07.5, 21.02.7, 23.05.6 (`.ipk`) and 25.12.7 (`.apk`), with a LuCI page: Services > NetBird.
  - `aarch64_generic`: NanoPi R2S, NanoPi R5S-LTS.
  - `aarch64_cortex-a53`: CreatLentem CLT-R30B1 (112M), NanoPi R2S with FriendlyElec firmware 19.07.5.
  - `x86_64`.
- Teltonika RutOS, with a page: Services > VPN > NetBird.
  - RUTM: RutOS 7.19, 7.26 and 7.27.
  - RUTX: RutOS 7.23, 7.26 and 7.27.

**Deploy script**

- `deploy.sh` installs or upgrades NetBird on one or many routers from your computer with SSH.
  It selects the correct bundle for each router. Try `sh deploy.sh --dry-run root@192.168.1.1`
  first. `README.md` has all steps.

**Fixes**

- NetBird reaches the server on routers with mwan3. Before, it showed `context deadline exceeded`.
- NetBird uses nftables on OpenWrt 23.05 and 25.12. Before, 25.12 with mwan3 showed
  `Extension MASQUERADE revision 0 not supported`.
- NetBird gets 30 seconds to stop. Before, firewall rules could stay after a stop on a slow router.
- NetBird starts again after a crash or a kill. Before, old firewall rules could stop it until a reboot.
- RutOS 7.26 and 7.27 accept an upgrade of the packages.

**Known limits**

- Upgrade, login and traffic passed in virtual machines. The RutOS packages are not tested on real routers.
- The nftables fix is not confirmed on ARM hardware.
- The RutOS packages have no Teltonika signature: install them with SSH. A firmware upgrade removes them.
- On OpenWrt 25.12, an upgrade needs about 45 MB more free space. See `README.md`.
- An exit node together with mwan3 is not tested.
- RUT2M routers (RUT200, RUT241, RUT260) have too little flash memory for NetBird.

## v1.0.0

Not published. `v1.1.0` includes it. NetBird 0.85.2 (package release 3) and `luci-app-netbird` 1.0.0-1.

**Packages**

- OpenWrt 19.07.5, 21.02.7, 23.05.6 (`.ipk`) and 25.12.7 (`.apk`).
- `aarch64_generic`: NanoPi R2S, NanoPi R5S-LTS.
- `aarch64_cortex-a53`: CreatLentem CLT-R30B1 (112M).
- `x86_64`.
- LuCI page: Services > NetBird.

**Fixes**

- NetBird reaches the server on routers with mwan3. Before, it showed `context deadline exceeded`.
- NetBird uses nftables on OpenWrt 23.05 and 25.12. Before, 25.12 with mwan3 showed
  `Extension MASQUERADE revision 0 not supported`.

**Known limits**

- The nftables fix passed on an x86_64 virtual machine. It is not confirmed on ARM hardware.
- A full connection to peers is not tested.
- An exit node together with mwan3 is not tested.
