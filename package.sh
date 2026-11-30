#!/bin/bash
# Build opal-desktop_VERSION_all.deb: Opal's own files from config/includes.chroot, so installed systems get
# Opal updates through apt (the "apt" release on GitHub, see .github/workflows/apt.yml). build.sh puts the
# same package in the ISO.
#
#   ./package.sh OUTDIR        # -> OUTDIR/opal-desktop_<version>_all.deb (needs dpkg-deb)
#
# Version: VERSION + the commit's UTC time, so every commit on main is newer than the one before.
set -euo pipefail
SRC=$(cd "$(dirname "$0")" && pwd)
OUT=$(mkdir -p "${1:?usage: package.sh OUTDIR}" && cd "$1" && pwd)
TREE=$SRC/config/includes.chroot

stamp=$(TZ=UTC git -c safe.directory='*' -C "$SRC" log -1 --format=%cd --date=format-local:%Y%m%d%H%M%S 2>/dev/null ||
	date -u +%Y%m%d%H%M%S)
base=$(tr -d '[:space:]' < "$SRC/VERSION")
version=$base+$stamp

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
pkg=$stage/pkg
mkdir -p "$pkg/DEBIAN"

# Everything except files other Debian packages own (they stay in the image only, via includes.chroot)
# and the live session's own bits (postinstall removes them from installed systems).
tar -C "$TREE" -c \
	--exclude=__pycache__ \
	--exclude=./etc/greetd/config.toml \
	--exclude=./etc/default/earlyoom \
	--exclude=./etc/dconf/profile/user \
	--exclude=./etc/skel/.face \
	--exclude=./usr/lib/live \
	--exclude=./usr/bin/opal-install \
	--exclude=./usr/bin/opal-live-session \
	--exclude=./usr/share/applications/opal-install.desktop \
	. | tar -C "$pkg" -x

# Same modes and line endings as build.sh gives the image (a Windows checkout has 0777 and maybe CRLF).
find "$pkg" -type d -exec chmod 755 {} +
find "$pkg" -type f -exec chmod 644 {} +
chmod 755 "$pkg"/usr/bin/* "$pkg"/usr/lib/opal/* "$pkg"/etc/initramfs-tools/hooks/* "$pkg"/etc/initramfs-tools/scripts/*/*
sed -i 's/\r$//' "$pkg"/usr/bin/* "$pkg"/usr/lib/opal/* "$pkg"/etc/initramfs-tools/hooks/* "$pkg"/etc/initramfs-tools/scripts/*/*

# The apps share their controls: /usr/share/opal/ui, linked into the folder of every app that imports "ui".
for app in $(grep -l '^import "ui"$' "$pkg"/usr/share/opal/*/shell.qml); do ln -sfn ../ui "$(dirname "$app")/ui"; done
# The shell, installer and greeter are Quickshell configs of their own: they get the translations as a link.
for dir in shell installer greeter; do ln -sfn ../ui/I18n.qml "$pkg/usr/share/opal/$dir/I18n.qml"; done
# Quickshell only loads files inside an app's folder: the Calculator gets the shell's maths as a link.
ln -sfn ../shell/logic.js "$pkg/usr/share/opal/calculator/logic.js"
echo "$base" > "$pkg/usr/share/opal/version"

# Where updates come from. Signed once the archive key is in the tree (tools/apt-key.sh makes it; the apt
# workflow then refuses to publish unsigned). Until then: HTTPS from GitHub only.
mkdir -p "$pkg/etc/apt/sources.list.d" "$pkg/etc/apt/apt.conf.d"
if [ -f "$pkg/usr/share/keyrings/opal-archive-keyring.asc" ]; then
	trust="Signed-By: /usr/share/keyrings/opal-archive-keyring.asc"
else
	trust="Trusted: yes"
fi
cat > "$pkg/etc/apt/sources.list.d/opal.sources" <<-EOF
	Types: deb
	URIs: https://github.com/vedantnimbarte/opal-linux/releases/download/apt/
	Suites: ./
	$trust
EOF
# Updates run unattended (Software Update, atomic updates): keep a config file the user changed rather than ask.
cat > "$pkg/etc/apt/apt.conf.d/50opal-conffiles" <<-'EOF'
	Dpkg::Options { "--force-confdef"; "--force-confold"; };
EOF

(cd "$pkg" && find etc -type f | sed 's#^#/#' | sort) > "$pkg/DEBIAN/conffiles"

# Recommends, not Depends: removing an app (say Firefox) mustn't remove Opal, and apt installs a
# Recommends that a newer opal-desktop adds, so new default apps reach installed systems.
# The live system, firmware and per-architecture lines (#if blocks) stay image-only.
recommends=$(awk '
	/^#if/ { skip = 1; next } /^#endif/ { skip = 0; next } /^#/ || !NF { next }
	!skip && $1 !~ /^(live-|firmware-|user-setup$)/ { print $1 }' "$SRC/config/package-lists/opal.list.chroot" |
	paste -sd, | sed 's/,/, /g')

size=$(du -sk --exclude=DEBIAN "$pkg" | cut -f1)
cat > "$pkg/DEBIAN/control" <<EOF
Package: opal-desktop
Version: $version
Architecture: all
Maintainer: Opal <opal@localhost>
Installed-Size: $size
Recommends: $recommends
Section: x11
Priority: optional
Homepage: https://github.com/vedantnimbarte/opal-linux
Description: Opal desktop: shell, apps, settings and system configuration
 Menu bar, Dock, Search, Overview, System Settings, App Store, Files and the rest of Opal.
EOF

install -m 755 "$SRC/packaging/postinst" "$pkg/DEBIAN/postinst"
sed -i 's/\r$//' "$pkg/DEBIAN/postinst"
# Opal's live-snapshot overlay is in the initramfs: rebuild it when the package changes.
# …and give apps Opal's names again whenever a package changes a launcher (postinst); /usr/share/opal too,
# where the renamed apps' own launchers go (dpkg sees their removal there).
printf '%s\n' "activate-noawait update-initramfs" "interest-noawait /usr/share/applications" \
	"interest-noawait /usr/share/opal" > "$pkg/DEBIAN/triggers"

deb=$OUT/opal-desktop_${version}_all.deb
dpkg-deb --root-owner-group -Zxz --build "$pkg" "$deb" >/dev/null
echo "$deb"
