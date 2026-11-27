#!/bin/bash
# Build the Apex ISO with Debian live-build.
#
#   sudo ./build.sh                     # release ISO (amd64)
#   sudo ./build.sh --dev KEY.pub       # + SSH server, KEY.pub authorized for the live user (VM testing)
#   sudo ./build.sh --atomic            # Atomic edition: atomic updates and a read-only system from the first boot
#   sudo ./build.sh --arch arm64        # arm64 ISO (generic UEFI machines; cross-builds with qemu-user-static)
#
# Options combine. Runs on Debian 13 (native or WSL2). Builds in $APEX_WORK (default
# /var/tmp/apex-build, or /var/tmp/apex-build-arm64), a Linux filesystem: live-build breaks on
# NTFS/OneDrive paths. The ISO ends up in $APEX_WORK.
set -euo pipefail

[ "$(id -u)" = 0 ] || { echo "run as root (sudo)" >&2; exit 1; }
SRC=$(cd "$(dirname "$0")" && pwd)
DEV_KEY="" ATOMIC=0 ARCH=amd64
while [ $# -gt 0 ]; do
	case "$1" in
	--dev) DEV_KEY=${2:?--dev needs a public key file}; shift ;;
	--atomic) ATOMIC=1 ;;
	--arch) ARCH=${2:?--arch needs amd64 or arm64}; shift ;;
	*) echo "unknown option: $1" >&2; exit 2 ;;
	esac
	shift
done
case "$ARCH" in amd64|arm64) ;; *) echo "--arch: amd64 or arm64" >&2; exit 2 ;; esac
WORK=${APEX_WORK:-/var/tmp/apex-build$([ "$ARCH" = amd64 ] || echo "-$ARCH")}

for tool in lb debootstrap xorriso mksquashfs; do
	command -v "$tool" >/dev/null || { apt-get update && apt-get install -y live-build xorriso squashfs-tools mtools dosfstools; break; }
done

LB_ARGS=()
if [ "$ARCH" != amd64 ]; then
	LB_ARGS+=(--architecture "$ARCH" --linux-flavours "$ARCH" --bootloaders grub-efi)
	if [ "$(dpkg --print-architecture)" != "$ARCH" ]; then
		# Foreign architecture: run the image's programs through QEMU user emulation (slow, but works).
		command -v qemu-aarch64-static >/dev/null || { apt-get update && apt-get install -y qemu-user-static binfmt-support; }
		LB_ARGS+=(--bootstrap-qemu-arch "$ARCH" --bootstrap-qemu-static /usr/bin/qemu-aarch64-static)
	fi
fi

mkdir -p "$WORK"
cd "$WORK"
lb clean >/dev/null 2>&1 || true   # rebuilds the image; cache/ (debs, bootstrap) is kept between builds

rm -rf config auto
cp -r "$SRC/config/." "$WORK/config/"
mv "$WORK/config/auto" "$WORK/auto"

# Files from a Windows checkout arrive as 0777: reset to sane modes.
find config -type d -exec chmod 755 {} +
find config -type f -exec chmod 644 {} +
chmod 755 auto/config config/hooks/normal/*.hook.chroot config/hooks/normal/*.hook.binary \
	config/includes.chroot/usr/bin/* \
	config/includes.chroot/usr/lib/apex/* \
	config/includes.chroot/usr/lib/live/config/* \
	config/includes.chroot/etc/initramfs-tools/hooks/* \
	config/includes.chroot/etc/initramfs-tools/scripts/*/*
find config -name __pycache__ -prune -exec rm -rf {} +
sed -i 's/\r$//' auto/config config/hooks/normal/* config/includes.chroot/usr/bin/* \
	config/includes.chroot/etc/initramfs-tools/hooks/* config/includes.chroot/etc/initramfs-tools/scripts/*/*
find config/includes.chroot/usr/lib/apex -type f -exec sed -i 's/\r$//' {} +

if [ -n "$DEV_KEY" ]; then
	echo "openssh-server" > config/package-lists/dev.list.chroot
	install -D -m 600 "$DEV_KEY" config/includes.chroot/etc/skel/.ssh/authorized_keys
	chmod 700 config/includes.chroot/etc/skel/.ssh
	echo "dev build: SSH enabled for the live user"
fi
if [ "$ATOMIC" = 1 ]; then
	install -D -m 644 /dev/stdin config/includes.chroot/etc/apex/edition <<<"atomic"
	echo "Atomic edition"
fi

lb config "${LB_ARGS[@]}"
lb build 2>&1 | tee build.log
iso=$(ls -t "$WORK"/*.iso | head -1)
echo
echo "ISO: $iso ($(du -h "$iso" | cut -f1))"
