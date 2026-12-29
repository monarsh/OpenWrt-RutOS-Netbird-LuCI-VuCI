#!/bin/sh
# Installs or upgrades NetBird on routers and Raspberry Pi with SSH. Run it on your computer
# (Linux, macOS or WSL). See "Deploy from your computer" in README.md.
set -u

REPO=${REPO:-https://github.com/monarsh/OpenWrt-RutOS-RPi-Netbird-LuCI-VuCI}
UPSTREAM=${UPSTREAM:-https://github.com/netbirdio/netbird/releases/download}
HERE=$(cd "$(dirname "$0")" && pwd)

usage() {
	cat <<'E'
Usage: deploy.sh [options] [user@]router[:port] ...

  -f FILE         read routers from FILE, one in each line (# starts a comment)
  -i KEY          SSH key file. Repeat -i for more keys: -i KEY1 -i KEY2
  -d DIR          folder with bundles (default: bundles/ next to this script)
  -v VERSION      download this release, for example v1.1.0
      --download  download the newest production release
      --free-space  if the space is too small, stop NetBird and delete its old
                  program before the installation (not through NetBird)
      --force     install again if the router already has this version
  -n, --dry-run   show what the script would do, and change nothing
  -h, --help      show this text

Without -v and --download, the script uses the newest matching bundle in DIR.
If DIR has no matching bundle, it downloads the newest production release.

Raspberry Pi and other Debian or Ubuntu systems: the script installs the official
NetBird package with the same NetBird version. Use a user with sudo and no
password question, for example pi@10.0.0.40.
E
}

die() { echo "deploy.sh: $*" >&2; exit 2; }

FILE='' KEYS='' DIR=$HERE/bundles VERSION='' DOWNLOAD=0 FREE=0 FORCE=0 DRY=0 TARGETS=''

add_target() {
	case $1 in
	-* | *[!A-Za-z0-9@._:%[\]-]*) die "wrong router address: $1" ;;
	esac
	TARGETS="$TARGETS $1"
}

while [ $# -gt 0 ]; do
	case $1 in
	-f | -i | -d | -v)
		[ $# -ge 2 ] || die "$1 needs a value"
		case $1 in
		-f) FILE=$2 ;;
		-i)
			[ -f "$2" ] && [ -r "$2" ] || die "cannot read the key $2"
			KEYS="$KEYS$2
"
			;;
		-d) DIR=$2 ;;
		-v) VERSION=$2 DOWNLOAD=1 ;;
		esac
		shift
		;;
	--download) DOWNLOAD=1 ;;
	--free-space) FREE=1 ;;
	--force) FORCE=1 ;;
	-n | --dry-run) DRY=1 ;;
	-h | --help) usage; exit 0 ;;
	-*) die "unknown option: $1" ;;
	*) add_target "$1" ;;
	esac
	shift
done

if [ -n "$FILE" ]; then
	[ -r "$FILE" ] || die "cannot read $FILE"
	while read -r t _ || [ -n "$t" ]; do
		t=$(printf '%s' "$t" | tr -d '\r')
		case $t in '' | '#'*) continue ;; esac
		add_target "${t%%#*}"
	done < "$FILE"
fi
[ -n "$TARGETS" ] || { usage >&2; exit 2; }
case $VERSION in *[!A-Za-z0-9.-]*) die "wrong version: $VERSION" ;; esac
command -v ssh >/dev/null || die "ssh is missing"

# A short path, because the path of an SSH control socket has a length limit.
TMP=$(mktemp -d /tmp/nbdeploy.XXXXXX) || exit 2
HOST='' PORT=''

# One SSH connection for each router, so ssh asks for a password one time only.
# OpenWrt 19.07 has only an ssh-rsa host key, and accepts an RSA login key only
# with the old ssh-rsa signature. New ssh versions disable both. ssh uses them
# only if the router supports nothing newer.
# ssh tries the keys of -i in their order, and no other keys.
remote() {
	command="$RPATH $1"
	# Other users than root need sudo. It removes SSH_CONNECTION.
	case $HOST in
	root@*) ;;
	*)
		command=$(printf '%s' "$command" | sed "s/'/'\\\\''/g")
		command="s=; if sudo -n true 2>/dev/null; then s='sudo -n env'; else s=env; fi; \$s \"SSH_CONNECTION=\$SSH_CONNECTION\" sh -c '$command'"
		;;
	esac
	set --
	while IFS= read -r key; do
		[ -z "$key" ] || set -- "$@" -i "$key"
	done <<E
$KEYS
E
	[ $# = 0 ] || set -- -o IdentitiesOnly=yes "$@"
	ssh -o ControlMaster=auto -o ControlPath="$TMP/%C" -o ControlPersist=60 \
		-o ConnectTimeout=15 -o ServerAliveInterval=10 -o ServerAliveCountMax=6 \
		-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedKeyTypes=+ssh-rsa \
		"$@" ${PORT:+-p "$PORT"} "$HOST" "$command"
}
# RutOS has the programs in /usr/local. The PATH of an SSH command has not.
RPATH='export PATH=/usr/local/usr/sbin:/usr/local/usr/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin;'

disconnect() {
	[ -z "$HOST" ] || ssh -o ControlPath="$TMP/%C" ${PORT:+-p "$PORT"} -O exit "$HOST" 2>/dev/null
}

cleanup() {
	disconnect
	rm -rf "${TMP:?}"
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

sha256() {
	if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1
}

get() { curl -fsSL --retry 3 --connect-timeout 20 -o "$2" "$1"; }

# Programs that run on the router.

# Prints "name=value" lines. RutOS first: old RutOS also says "OpenWrt 21.02".
PROBE='
v=$(cat /etc/version 2>/dev/null)
case $v in
RUT*_R_*) echo "system=rutos"; echo "firmware=$v"; space=/usr/local ;;
*)
	space=/usr
	if [ ! -e /etc/openwrt_release ] && command -v dpkg-query >/dev/null; then
		echo "system=debian"; (. /etc/os-release; echo "firmware=$PRETTY_NAME")
		echo "model=$(cat /proc/device-tree/model 2>/dev/null | tr -d "\0")"
	else
		DISTRIB_RELEASE=; [ -r /etc/openwrt_release ] && . /etc/openwrt_release
		echo "system=openwrt"; echo "firmware=$DISTRIB_RELEASE"
	fi ;;
esac
if command -v apk >/dev/null; then
	# "apk --print-arch" shows only "aarch64". This file has the full name.
	echo "manager=apk"; echo "archs=$(cat /etc/apk/arch 2>/dev/null | tr "\n" " ")"
	echo "installed=$(apk list -I netbird 2>/dev/null | sed -n "s/^netbird-\([0-9][^ ]*\) .*/\1/p")"
elif command -v opkg >/dev/null; then
	echo "manager=opkg"; echo "archs=$(opkg print-architecture | sort -n -k 3 | cut -d " " -f 2 | tr "\n" " ")"
	echo "installed=$(opkg list-installed netbird 2>/dev/null | sed -n "s/^netbird - \([^ ]*\).*/\1/p")"
elif command -v dpkg-query >/dev/null; then
	echo "manager=dpkg"; echo "archs=$(dpkg --print-architecture)"
	# Without the package, the program can come from the NetBird install script.
	v=$(dpkg-query -W -f "\${db:Status-Status} \${Version}" netbird 2>/dev/null | sed -n "s/^installed //p")
	[ -n "$v" ] || { v=$(netbird version 2>/dev/null | head -n 1); [ -z "$v" ] || echo "manual=1"; }
	echo "installed=$v"
	echo "path=$(command -v netbird)"
fi
echo "uid=$(id -u)"
echo "free=$(df -k $space | awk "END { print \$(NF - 2) }")"
echo "tmpfree=$(df -k /tmp | awk "END { print \$(NF - 2) }")"
for f in /usr/bin/netbird /usr/local/usr/bin/netbird; do
	[ -f $f ] && echo "program=$(($(wc -c < $f) / 1024))"
done
grep -qE " (ubifs|jffs2) rw" /proc/mounts && echo "compressed=1"
dev=$(uci -q get netbird.main.interface_name 2>/dev/null || echo wt0)
if [ -n "${SSH_CONNECTION:-}" ]; then
	ip route get "${SSH_CONNECTION%% *}" 2>/dev/null | grep -q " dev $dev " && echo "tunnel=1"
fi
# NetBird can be connected to the server and have no interface after an error.
netbird status 2>/dev/null | grep -q "^Management: Connected" &&
	ip addr show dev "$dev" 2>/dev/null | grep -q "inet " && echo "connected=1"
echo "end=1"
'

# Unpacks the bundle and starts the installation without a terminal, so it
# also completes if the SSH connection goes through NetBird and stops.
START='
D=/tmp/netbird-deploy
if [ -e $D/pid ] && kill -0 "$(cat $D/pid)" 2>/dev/null; then echo "another installation runs on this router"; exit 1; fi
rm -rf $D; mkdir -m 700 $D || exit 1
cat > $D/bundle.tar.gz
if command -v sha256sum >/dev/null && [ "$(sha256sum $D/bundle.tar.gz | cut -d " " -f 1)" != "$SUM" ]; then
	echo "the copy of the bundle has errors"; rm -rf $D; exit 1
fi
mkdir $D/p || exit 1
if [ "$SYSTEM" = debian ]; then
	mv $D/bundle.tar.gz $D/p/netbird.deb
else
	tar xzf $D/bundle.tar.gz -C $D/p && rm $D/bundle.tar.gz || { rm -rf $D; exit 1; }
fi
cat > $D/run <<"E"
#!/bin/sh
D=/tmp/netbird-deploy
cd $D/p
trap "" HUP PIPE
echo $$ > $D/pid
install() {
	if command -v apk >/dev/null; then
		apk add --allow-untrusted $1 ./*.apk
	else
		opkg install $OPKG $FORCE_DEPENDS ./*.ipk > $D/opkg 2>&1; r=$?
		cat $D/opkg
		return $r
	fi
}
# Some firmware (FriendlyElec) has a module in its kernel, and opkg does not know
# it. True if opkg misses only modules of this type, and their functions work.
builtin_modules() {
	[ -s $D/opkg ] || return 1
	missing=$(sed -n "/Cannot satisfy the following dep/,/opkg_install_cmd/s/^ \*[[:space:]]*\([a-z0-9][^[:space:]]*\)[[:space:]]*$/\1/p" $D/opkg)
	[ -n "$missing" ] || return 1
	for m in $missing; do
		case $m in
		kmod-ipt-nat6) ip6tables -t nat -nL >/dev/null 2>&1 || return 1 ;;
		kmod-ipt-raw6) ip6tables -t raw -nL >/dev/null 2>&1 || return 1 ;;
		*) return 1 ;;
		esac
	done
	echo "The kernel contains: $missing"
}
# The same installation without the check for these modules.
install_builtin() { builtin_modules && FORCE_DEPENDS=--force-depends && install; }
update() { if command -v apk >/dev/null; then apk update; else opkg update; fi; }
# Do not delete the old program if the package manager will refuse the new one.
try() {
	if command -v apk >/dev/null; then
		apk add --simulate --allow-untrusted $1 ./*.apk
	else
		opkg install --noaction ./*.ipk > $D/opkg 2>&1; r=$?
		cat $D/opkg
		return $r
	fi
}
if [ "$FREE" = 1 ] && ! try --no-network; then
	update
	if ! try && ! builtin_modules; then echo 1 > $D/rc.tmp; mv $D/rc.tmp $D/rc; exit 1; fi
fi
if [ "$FREE" = 1 ]; then
	/etc/init.d/netbird stop
	# The space is free only after the end of the program.
	i=0
	while pidof netbird >/dev/null && [ $i -lt 40 ]; do sleep 1; i=$((i + 1)); done
	rm -f /usr/bin/netbird /usr/local/usr/bin/netbird
	sync
fi
# The package installs and starts the service. dpkg can be busy with other updates.
debian() {
	if [ "$MANUAL" = 1 ]; then netbird service stop; netbird service uninstall; fi
	i=0
	while [ $i -lt 30 ]; do
		DEBIAN_FRONTEND=noninteractive dpkg -i netbird.deb > $D/dpkg 2>&1; r=$?
		cat $D/dpkg
		[ $r != 0 ] && grep -q "lock" $D/dpkg || return $r
		sleep 5; i=$((i + 1))
	done
	return 1
}
# An upgrade normally needs no other packages, and so no internet connection.
if [ "$SYSTEM" = debian ]; then
	debian
elif [ -n "$OLD" ]; then
	install --no-network || { update; install; } || install_builtin
else
	[ "$SYSTEM" = rutos ] || update
	install || install_builtin
fi
echo $? > $D/rc.tmp
mv $D/rc.tmp $D/rc
E
export FREE OLD OPKG SYSTEM MANUAL
# systemd stops all programs of a service, also this one if NetBird gave the SSH
# connection. A separate unit prevents this.
if [ -d /run/systemd/system ]; then
	systemd-run --quiet --setenv=SYSTEM="$SYSTEM" --setenv=MANUAL="$MANUAL" /bin/sh -c "/bin/sh $D/run > $D/log 2>&1" < /dev/null
else
	( /bin/sh $D/run > $D/log 2>&1 < /dev/null & )
fi
'

value() { sed -n "s/^$1=//p" "$TMP/probe" | head -n 1; }

# Prints the newest name of a list. The name has the NetBird version and release.
# If two are equal, it prefers the bundle for the exact OpenWrt version ($fw).
newest() {
	awk -v fw="-openwrt-$fw-" '{ n = $0; sub(/.*\//, "", n); split(n, a, "-"); split(a[2], v, ".")
		k = sprintf("%05d%05d%05d%05d%d", v[1], v[2], v[3], a[3], index(n, fw) > 0)
		if (k >= best) { best = k; name = $0 } } END { if (name) print name }'
}

# Sets the checksum list of the release.
get_list() {
	if [ -n "$VERSION" ]; then url=$REPO/releases/download/$VERSION; else url=$REPO/releases/latest/download; fi
	[ -s "$TMP/SHA256SUMS" ] || get "$url/SHA256SUMS" "$TMP/SHA256SUMS" || { WHY="cannot download the release list from GitHub"; return 1; }
}

# Sets BUNDLE to the official package with the NetBird version of the bundles.
find_deb() {
	fw='' name=''
	case $(value archs) in
	arm64) arch=arm64 ;;
	armhf) arch=armv6 ;;
	amd64) arch=amd64 ;;
	*) WHY="no NetBird package for architecture '$(value archs)'"; return 1 ;;
	esac
	[ $DOWNLOAD = 1 ] || name=$(find "$DIR" -maxdepth 1 -name 'netbird-[0-9]*.tar.gz' 2>/dev/null | newest)
	if [ -z "$name" ]; then
		get_list || return 1
		name=$(sed -n 's/^[0-9a-f]*  \(netbird-[0-9].*\.tar\.gz\)$/\1/p' "$TMP/SHA256SUMS" | newest)
	fi
	new=$(basename "$name" | cut -d - -f 2)
	[ -n "$new" ] || { WHY="cannot find the NetBird version of the release"; return 1; }
	name=netbird_${new}_linux_$arch.deb BUNDLE=$TMP/$name
	[ ! -e "$BUNDLE" ] || return 0
	echo "  Download: $name"
	WHY="cannot download $name"
	get "$UPSTREAM/v$new/netbird_${new}_checksums.txt" "$TMP/debsums" || return 1
	get "$UPSTREAM/v$new/$name" "$TMP/part" || return 1
	[ "$(sha256 "$TMP/part")" = "$(sed -n "s/  $name\$//p" "$TMP/debsums")" ] ||
		{ WHY="the checksum of $name is wrong"; return 1; }
	mv "$TMP/part" "$BUNDLE"
}

# True if version $1 is newer than $2.
newer() {
	printf '%s\n%s\n' "$1" "$2" | awk -F '[.~+-]' '{ k[NR] = sprintf("%05d%05d%05d", $1, $2, $3) } END { exit !(k[1] > k[2]) }'
}

# Sets BUNDLE for the name end $1, for example "-rutos-7.27-rutx.tar.gz".
find_bundle() {
	BUNDLE=''
	if [ $DOWNLOAD = 0 ]; then
		BUNDLE=$(find "$DIR" -maxdepth 1 -name "netbird-[0-9]*$1" 2>/dev/null | newest)
		[ -z "$BUNDLE" ] || return 0
	fi
	get_list || return 1
	# The list has "sum  name". The pattern in $1 can contain "*".
	name=$(while read -r _ n; do
		# shellcheck disable=SC2254
		case $n in netbird-[0-9]*$1) echo "$n" ;; esac
	done < "$TMP/SHA256SUMS" | newest)
	[ -n "$name" ] || { WHY="the release has no bundle for this router"; return 1; }
	if [ ! -e "$TMP/$name" ]; then
		echo "  Download: $name"
		get "$url/$name" "$TMP/part" || { WHY="cannot download $name"; return 1; }
		[ "$(sha256 "$TMP/part")" = "$(sed -n "s/  $name\$//p" "$TMP/SHA256SUMS")" ] ||
			{ WHY="the checksum of $name is wrong"; return 1; }
		mv "$TMP/part" "$TMP/$name"
	fi
	BUNDLE=$TMP/$name
}

# Sets SUFFIX, the name end of the bundle for the router.
select_suffix() {
	fw=$(value firmware) SUFFIX=''
	if [ "$(value system)" = rutos ]; then
		# RUTM_R_00.07.26.1 -> rutm, 7.26
		series=$(echo "${fw%%_*}" | tr '[:upper:]' '[:lower:]')
		ver=$(echo "$fw" | sed -n 's/^[A-Z0-9]*_R_[0-9]*\.0*\([0-9]*\.[0-9]*\).*/\1/p')
		case $ver/$series in
		7.19/rutm | 7.26/rutm | 7.27/rutm | 7.23/rutx | 7.26/rutx | 7.27/rutx)
			SUFFIX=-rutos-$ver-$series.tar.gz ;;
		esac
	else
		arch=''
		for a in $(value archs); do
			case $a in aarch64_generic | aarch64_cortex-a53 | x86_64) arch=$a ;; esac
		done
		case $fw in
		19.07.* | 21.02.* | 23.05.* | 25.12.*)
			[ -z "$arch" ] || SUFFIX="-openwrt-$(echo "$fw" | cut -d . -f 1,2).*-$arch.tar.gz" ;;
		esac
	fi
	[ -n "$SUFFIX" ] || { WHY="no bundle for firmware '$fw', architecture '$(value archs)'"; return 1; }
}

# Installs on one router. Sets WHY to the result.
deploy() {
	WHY='' HOST=$1 PORT=''
	case $HOST in
	*\]:*) PORT=${HOST##*:} HOST=${HOST%:*} ;;
	*\]) ;;
	*:*:*) ;;
	*:*) PORT=${HOST##*:} HOST=${HOST%:*} ;;
	esac
	HOST=$(echo "$HOST" | tr -d '[]')
	case $HOST in *@*) ;; *) HOST=root@$HOST ;; esac

	remote "$PROBE" < /dev/null > "$TMP/probe" || { WHY="SSH connection failed. Test: ssh -v ${PORT:+-p $PORT }$HOST"; return 1; }
	[ "$(value end)" = 1 ] || { WHY="cannot read the router data"; return 1; }
	system=$(value system) old=$(value installed)
	if [ "$(value uid)" != 0 ]; then
		WHY="log in as root"
		[ "$system" != debian ] || WHY="sudo needs a password. Use a user with sudo and no password question, or root"
		return 1
	fi
	if [ "$system" = debian ]; then
		echo "  Computer: $(value model | sed 's/..*/&, /')$(value firmware), NetBird ${old:-not installed}"
		case $(value path) in
		'' | /usr/bin/netbird | /bin/netbird) ;;
		*) WHY="NetBird is in $(value path), not from the official package. Remove it first"; return 1 ;;
		esac
		find_deb || return 1
		if newer "$old" "$new"; then
			WHY="already has $old, newer than $new"
			return 0
		fi
	else
		echo "  Router: $system $(value firmware), NetBird ${old:-not installed}"
		select_suffix && find_bundle "$SUFFIX" || return 1
		# netbird-0.86.0-1-... -> 0.86.0-1. Some systems write it as 0.86.0-r1.
		new=$(basename "$BUNDLE" | cut -d - -f 2,3)
	fi
	echo "  Bundle: $(basename "$BUNDLE")"
	if [ "$(echo "$old" | sed 's/-r/-/')" = "$new" ] && [ $FORCE = 0 ]; then
		WHY="already has $new"
		return 0
	fi

	# ubifs and jffs2 compress the program. An upgrade with opkg replaces the old
	# program, but apk keeps it until the new one is complete.
	need=48000 program=$(value program)
	program=${program:-0}
	[ "$(value compressed)" != 1 ] || need=25000 program=$((program / 2))
	[ -z "$old" ] || [ "$(value manager)" != opkg ] || need=20000
	free=$(value free) tmpfree=$(value tmpfree) remove=0
	[ "${tmpfree:-0}" -ge 36000 ] || { WHY="/tmp has only $((${tmpfree:-0} / 1000)) MB free, 36 MB necessary"; return 1; }
	if [ "${free:-0}" -lt $need ]; then
		WHY="only $((${free:-0} / 1000)) MB free, $((need / 1000)) MB necessary"
		[ "$system" != debian ] && [ -n "$old" ] && [ $((free + program)) -ge $need ] || return 1
		[ $FREE = 1 ] || { WHY="$WHY. Try --free-space"; return 1; }
		[ "$(value tunnel)" != 1 ] || { WHY="$WHY. --free-space does not work through NetBird: use the LAN address"; return 1; }
		remove=1
		echo "  Space: small. The old NetBird program is deleted first"
	fi
	[ "$(value tunnel)" != 1 ] || echo "  Note: this connection uses NetBird. It can stop for about a minute"
	if [ $DRY = 1 ]; then
		WHY="dry run: ${old:-new} -> $new"
		return 0
	fi

	opts=''
	[ $FORCE = 0 ] || opts=--force-reinstall
	echo "  Installation ..."
	WHY=$(remote "SUM=$(sha256 "$BUNDLE") FREE=$remove OLD=$old OPKG=$opts SYSTEM=$system MANUAL=$(value manual); $START" < "$BUNDLE" 2>&1) ||
		{ WHY="cannot start the installation: $(echo "$WHY" | tail -n 1)"; return 1; }

	# Read the result. The connection can stop during the upgrade.
	i=0 rc=''
	while [ -z "$rc" ] && [ $i -lt 200 ]; do
		sleep 3
		i=$((i + 1))
		rc=$(remote 'cat /tmp/netbird-deploy/rc 2>/dev/null' < /dev/null 2>/dev/null)
	done
	[ -n "$rc" ] || { WHY="no result after 10 minutes. Read /tmp/netbird-deploy/log on the router"; return 1; }
	was=$(value connected)
	remote "$PROBE" < /dev/null > "$TMP/probe"
	if [ "$rc" != 0 ] || [ "$(value installed | sed 's/-r/-/')" != "$new" ]; then
		remote 'tail -n 15 /tmp/netbird-deploy/log' < /dev/null | sed 's/^/  | /'
		WHY="installation failed. All messages: /tmp/netbird-deploy/log on the router"
		return 1
	fi
	remote 'rm -rf /tmp/netbird-deploy' < /dev/null

	i=0
	while [ "$was" = 1 ] && [ "$(value connected)" != 1 ] && [ $i -lt 20 ]; do
		sleep 4
		i=$((i + 1))
		remote "$PROBE" < /dev/null > "$TMP/probe"
	done
	if [ "$(value connected)" = 1 ]; then
		WHY="${old:-new} -> $new, connected"
	elif [ "$was" = 1 ]; then
		WHY="${old:-new} -> $new, but NetBird did not connect again"
		return 1
	else
		WHY="${old:-new} -> $new, not connected. Log in on the NetBird page of the router"
		[ "$system" != debian ] || WHY="${old:-new} -> $new, not connected. Run there: sudo netbird up"
	fi
}

failed=0
: > "$TMP/results"
for target in $TARGETS; do
	echo "$target"
	if deploy "$target"; then
		r=OK
	else
		r=FAILED
		failed=$((failed + 1))
	fi
	disconnect
	echo "  $r: $WHY"
	printf '%-7s %-28s %s\n' "$r" "$target" "$WHY" >> "$TMP/results"
done

echo
echo "Results:"
cat "$TMP/results"
[ $failed = 0 ]
