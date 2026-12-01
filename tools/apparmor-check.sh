#!/bin/bash
# The AppArmor profiles of Osprey's root helpers (config/includes.chroot/etc/apparmor.d) ship in complain mode:
# they log what they would block and block nothing, until every feature has been tried on a booted Osprey.
# How to get them to enforce mode: docs/security.md › AppArmor profiles for Osprey's root helpers.
#
#   bash tools/apparmor-check.sh parse            every profile parses: apparmor_parser if installed, else
#                                                 Debian's apparmor package unpacked into a temp dir (nothing installed)
# On a booted Osprey (a VM), as root:
#   tools/apparmor-check.sh log                   what the profiles would have blocked since boot, counted
#   tools/apparmor-check.sh enforce|complain [DIR]
#                                                 switch Osprey's profiles in DIR (default /etc/apparmor.d, then
#                                                 reloaded). In the repo: enforce config/includes.chroot/etc/apparmor.d
set -euo pipefail
SRC=$(cd "$(dirname "$0")/.." && pwd)
PROFILES="usr.lib.osprey.settings-root usr.lib.osprey.osprey-get-root usr.lib.osprey.snapshots usr.lib.osprey.backup-root
usr.lib.osprey.disks-root osprey-helper-tools"

parse() {
	local dir=$SRC/config/includes.chroot/etc/apparmor.d parser=apparmor_parser base=/etc/apparmor.d f fail=0 opts=()
	if ! command -v apparmor_parser >/dev/null || [ ! -d /etc/apparmor.d/abstractions ]; then
		tmp=$(mktemp -d)
		trap 'rm -rf "$tmp"' EXIT
		(cd "$tmp" && apt-get download -q apparmor >/dev/null 2>&1) || { echo "apt-get download apparmor failed" >&2; exit 1; }
		dpkg-deb -x "$tmp"/apparmor_*.deb "$tmp/root"
		parser=$tmp/root/usr/sbin/apparmor_parser base=$tmp/root/etc/apparmor.d
		opts=(--config-file /dev/null -M "$tmp/root/usr/share/apparmor-features/features")
	fi
	for f in $PROFILES; do
		if "$parser" "${opts[@]}" -Q -K -q -b "$base" -I "$dir" "$dir/$f"; then echo "ok    $f"; else echo "FAIL  $f"; fail=1; fi
	done
	return $fail
}

log() { # the kernel log, or auditd's when it runs (the Secure edition): it takes AppArmor's messages then
	{ journalctl -k -b -o cat 2>/dev/null || true; cat /var/log/audit/audit.log 2>/dev/null || true; } |
		grep -E 'apparmor="ALLOWED".*profile="osprey-' |
		sed -E 's/.*apparmor="ALLOWED" //; s/ (pid|fsuid|ouid)=[0-9]+//g' | sort | uniq -c | sort -rn
}

mode() { # enforce|complain DIR
	local dir=${2:-/etc/apparmor.d} f
	for f in $PROFILES; do
		sed -i 's/ flags=(complain)//' "$dir/$f"
		if [ "$1" = complain ]; then sed -i -E 's/^( *profile [^ {]+( \/[^ {]+)?) \{/\1 flags=(complain) {/' "$dir/$f"; fi
		if [ "$dir" = /etc/apparmor.d ]; then apparmor_parser -r "$dir/$f"; fi
	done
	echo "$1: $(echo $PROFILES)"
}

case "${1:-}" in
parse) parse ;;
log) log ;;
enforce|complain) mode "$1" "${2:-}" ;;
*) sed -n '2,12s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
