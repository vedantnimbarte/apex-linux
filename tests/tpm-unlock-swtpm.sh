#!/bin/bash
# TPM2 + PIN disk unlock (etc/initramfs-tools/scripts/init-premount/osprey-tpm) against a software TPM (swtpm)
# and a LUKS2 image on a loop device: right PIN, wrong PINs, empty PIN, and a changed boot (PCR 7).
# Needs root, dm_crypt, cryptsetup, swtpm, systemd-cryptenroll and systemd-cryptsetup with its TPM2 plugin.
# Not in CI (no TPM, loop or dm there). Run:  sudo bash tests/tpm-unlock-swtpm.sh
# Without installing them: unpack the .debs (swtpm swtpm-libs libtpms0 systemd-cryptsetup tpm2-tools and the
# libtss2-* libraries) into a folder and pass it as TPMTEST_ROOT=/that/folder.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
SRC=$(cd "$(dirname "$0")/.." && pwd)
SCRIPT=$SRC/config/includes.chroot/etc/initramfs-tools/scripts/init-premount/osprey-tpm
R=${TPMTEST_ROOT:-}
L=$(ls -d "$R"/usr/lib/*-linux-gnu 2>/dev/null | head -1)

# systemd-cryptsetup loads the TPM2 plugin from the system's cryptsetup folder only: show it an unpacked one
# in a private mount namespace, so nothing on this system changes.
if [ -n "$R" ] && [ -z "${TPMTEST_NS:-}" ]; then
	exec env TPMTEST_NS=1 unshare -m "$0" "$@"
fi
if [ -n "$R" ]; then
	sys=$(ls -d /usr/lib/*-linux-gnu | head -1)
	mkdir -p "$sys/cryptsetup"
	mount --bind "$L/cryptsetup" "$sys/cryptsetup"
	export LD_LIBRARY_PATH=$L:$L/swtpm:$sys/systemd
	export PATH=$R/usr/bin:$PATH
fi

T=$(mktemp -d)
loop=""
cleanup() {
	[ -e /dev/mapper/ospreytest ] && systemd-cryptsetup detach ospreytest >/dev/null 2>&1
	[ -n "$loop" ] && losetup -d "$loop"
	[ -n "${swtpm_pid:-}" ] && kill "$swtpm_pid" 2>/dev/null
	rm -rf "$T"
}
trap cleanup EXIT

port=$((20000 + RANDOM % 20000))
mkdir "$T/state"
swtpm socket --tpm2 --tpmstate dir="$T/state" --server type=tcp,port=$port --ctrl type=tcp,port=$((port + 1)) \
	--flags not-need-init,startup-clear --pid file="$T/swtpm.pid" --daemon
swtpm_pid=$(cat "$T/swtpm.pid")
export TPM2TOOLS_TCTI="swtpm:port=$port"
# A wrong PIN counts against the TPM's dictionary-attack lockout: four, here (real TPMs allow more).
tpm2_dictionarylockout --setup-parameters --max-tries=4 --recovery-time=600 --lockout-recovery-time=600
reset_lockout() { tpm2_dictionarylockout --clear-lockout; }
# A firmware measures PCR 7 at boot; swtpm starts at zero, so measure "Secure Boot on" by hand.
tpm2_pcrextend "7:sha256=$(printf 'SecureBoot=1' | sha256sum | cut -d' ' -f1)"

truncate -s 40M "$T/disk.img"
printf 'recovery-pass' | cryptsetup luksFormat --type luks2 --pbkdf pbkdf2 --pbkdf-force-iterations 1000 --batch-mode "$T/disk.img" -
# Enrol as the installer does (install-engine's enroll_tpm; settings-root tpm on runs the same command).
python3 - "$SRC/config/includes.chroot/usr/lib/osprey/install-engine" "$T/disk.img" "swtpm:port=$port" <<'EOF'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("engine", sys.argv[1])
E = importlib.util.module_from_spec(importlib.util.spec_from_loader("engine", loader))
loader.exec_module(E)
problem = E.enroll_tpm(sys.argv[2], "recovery-pass", "482916", tpm=sys.argv[3])
sys.exit(f"FAIL install-engine enroll_tpm: {problem}" if problem else 0)
EOF
echo "ok   the installer's enrolment (install-engine enroll_tpm)"
modprobe dm_crypt
loop=$(losetup -f --show "$T/disk.img")
printf 'NAME=ospreytest\nUUID=%s\n' "$(cryptsetup luksUUID "$T/disk.img")" > "$T/conf"

# The PINs "typed" at each prompt, one per line.
cat > "$T/askpass" <<'EOF'
#!/bin/sh
f=$PINS; line=$(head -1 "$f"); tail -n +2 "$f" > "$f.next"; mv "$f.next" "$f"; printf '%s' "$line"
EOF
chmod +x "$T/askpass"

fails=0
case_() { # name, expected status prefix, expect unlocked (yes/no), PINs…
	local name=$1 want=$2 open=$3 got
	shift 3
	printf '%s\n' "$@" > "$T/pins"
	rm -rf "$T/run"
	PINS=$T/pins OSPREY_TPM_CONF=$T/conf OSPREY_TPM_DEVICE="swtpm:port=$port" OSPREY_TPM_ASKPASS=$T/askpass \
		OSPREY_TPM_CRYPTSETUP=$(command -v systemd-cryptsetup) OSPREY_TPM_RUN=$T/run OSPREY_TPM_DISK=$loop sh "$SCRIPT"
	got=$(cat "$T/run/osprey/tpm-unlock" 2>/dev/null || echo "(nothing)")
	local is=no
	[ -b /dev/mapper/ospreytest ] && { is=yes; systemd-cryptsetup detach ospreytest >/dev/null 2>&1; }
	if [[ $got == "$want"* ]] && [ "$is" = "$open" ]; then echo "ok   $name: $got"
	else echo "FAIL $name: status '$got' (wanted '$want…'), unlocked $is (wanted $open)"; fails=$((fails + 1)); fi
}

case_ "right PIN" unlocked yes 482916
reset_lockout
case_ "wrong, then right" unlocked yes 111111 482916
reset_lockout
case_ "wrong three times" "failed: wrong PIN" no 111111 222222 333333
case_ "a fourth wrong PIN locks the TPM, even the right one" "failed: too many wrong PINs" no 444444 482916
reset_lockout
case_ "empty PIN: the disk password" "skipped: no PIN" no ""
tpm2_pcrextend "7:sha256=$(printf 'SecureBoot=0' | sha256sum | cut -d' ' -f1)"
case_ "Secure Boot changed" "changed:" no 482916
# What settings-root tpm on/off run: a new PIN replaces the old one; off removes it; a wrong disk password
# changes nothing.
reset_lockout
tpm2_pcrreset 7 2>/dev/null || true
tpm2_pcrextend "7:sha256=$(printf 'SecureBoot=1' | sha256sum | cut -d' ' -f1)" >/dev/null 2>&1 || true
if PASSWORD=wrong NEWPIN=000000 systemd-cryptenroll --tpm2-device="swtpm:port=$port" --tpm2-pcrs=7 --tpm2-with-pin=yes 	--wipe-slot=tpm2 "$T/disk.img" 2>"$T/err"; then echo "FAIL a wrong disk password was accepted"; fails=$((fails + 1))
elif grep -q 'did not work' "$T/err"; then echo "ok   wrong disk password refused: $(tail -1 "$T/err")"
else echo "FAIL wrong disk password: $(tail -1 "$T/err")"; fails=$((fails + 1)); fi
PASSWORD=recovery-pass NEWPIN=777777 systemd-cryptenroll --tpm2-device="swtpm:port=$port" --tpm2-pcrs=7 --tpm2-with-pin=yes 	--wipe-slot=tpm2 "$T/disk.img" >/dev/null 2>&1
n=$(cryptsetup luksDump "$T/disk.img" | grep -c 'systemd-tpm2' || true)
[ "$n" = 1 ] && echo "ok   a new PIN replaces the old one (1 TPM2 token)" || { echo "FAIL new PIN: $n TPM2 tokens"; fails=$((fails + 1)); }
systemd-cryptenroll --wipe-slot=tpm2 "$T/disk.img" >/dev/null 2>&1
n=$(cryptsetup luksDump "$T/disk.img" | grep -c 'systemd-tpm2' || true)
[ "$n" = 0 ] && echo "ok   turning it off removes the TPM2 key" || { echo "FAIL off: $n TPM2 tokens left"; fails=$((fails + 1)); }
printf 'recovery-pass' | cryptsetup open --test-passphrase "$T/disk.img" --key-file=- &&
	echo "ok   the disk password still opens it" || { echo "FAIL disk password"; fails=$((fails + 1)); }

[ "$fails" = 0 ] && echo "tpm-unlock: all checks passed" || { echo "tpm-unlock: $fails failed"; exit 1; }
