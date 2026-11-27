#!/bin/bash
# Build the Apex ISO with Debian live-build.
#
#   sudo ./build.sh                 # release ISO
#   sudo ./build.sh --dev KEY.pub   # + SSH server, KEY.pub authorized for the live user (VM testing)
#
# Runs on Debian 13 (native or WSL2). Builds in $APEX_WORK (default /var/tmp/apex-build),
# a Linux filesystem: live-build breaks on NTFS/OneDrive paths. The ISO ends up in $APEX_WORK.
set -euo pipefail

[ "$(id -u)" = 0 ] || { echo "run as root (sudo)" >&2; exit 1; }
SRC=$(cd "$(dirname "$0")" && pwd)
WORK=${APEX_WORK:-/var/tmp/apex-build}
DEV_KEY=""
if [ "${1:-}" = "--dev" ]; then DEV_KEY=${2:?--dev needs a public key file}; fi

for tool in lb debootstrap xorriso mksquashfs; do
	command -v "$tool" >/dev/null || { apt-get update && apt-get install -y live-build xorriso squashfs-tools mtools dosfstools; break; }
done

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
	config/includes.chroot/usr/bin/apex-* \
	config/includes.chroot/usr/lib/apex/postinstall \
	config/includes.chroot/usr/lib/apex/install-engine \
	config/includes.chroot/usr/lib/apex/setup-helper \
	config/includes.chroot/usr/lib/live/config/*
find config -name __pycache__ -prune -exec rm -rf {} +
sed -i 's/\r$//' auto/config config/hooks/normal/* config/includes.chroot/usr/bin/apex-*
find config/includes.chroot/usr/lib/apex -type f -exec sed -i 's/\r$//' {} +

if [ -n "$DEV_KEY" ]; then
	echo "openssh-server" > config/package-lists/dev.list.chroot
	install -D -m 600 "$DEV_KEY" config/includes.chroot/etc/skel/.ssh/authorized_keys
	chmod 700 config/includes.chroot/etc/skel/.ssh
	echo "dev build: SSH enabled for the live user"
fi

lb config
lb build 2>&1 | tee build.log
iso=$(ls -t "$WORK"/*.iso | head -1)
echo
echo "ISO: $iso ($(du -h "$iso" | cut -f1))"
