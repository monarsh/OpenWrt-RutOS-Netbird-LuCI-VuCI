# Production releases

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
