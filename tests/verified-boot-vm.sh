#!/bin/bash
# Verified boot end to end (docs/verified-boot.md) in a VM with Secure Boot on and a TPM: OVMF with Microsoft's
# keys, swtpm, Debian's signed shim, GRUB and kernel. Installs a small Debian 13 the way Osprey's installer lays
# it out (EFI, /boot, LUKS2 with Btrfs @) with Osprey's boot files, then boots it over the serial console:
#   1 GRUB as installed (disk password): settings-root verified-boot on
#   2 MokManager enrolls the key with the code it printed; the signed image starts; settings-root tpm on
#   3 the signed image + the PIN unlocks; update-initramfs rebuilds and re-signs the image
#   4 GRUB's normal entry (verified-boot menu): no PIN asked, the disk password
#   5 attack: GRUB boots Debian's signed kernel with an initramfs that replays the image's PCR 11 measurements
#     and carries its signature; the right PIN is typed: the TPM must refuse (PCR 7)
#   6 attack: same, after GRUB first loads the signed image (so shim records Osprey's key too): must refuse
#   7 the rebuilt image + the PIN unlocks again
#   8 a damaged image: shim refuses it (two "Verification failed" messages to confirm, MokManager times out),
#     the firmware goes on to GRUB, the disk password
#   9 settings-root verified-boot off: GRUB again, no PIN
# Needs root, KVM, loop and dm devices, and the network (debootstrap). Not in CI. Run:
#   sudo bash tests/verified-boot-vm.sh
# Without installing anything: unpack qemu-system-x86 (and the libraries it lacks), qemu-system-data, ovmf, swtpm,
# swtpm-libs, libtpms0 and debootstrap into a folder and pass it as VBTEST_ROOT=/that/folder.
# VBTEST_DIR (default /var/tmp/osprey-vbtest) keeps the disk image; VBTEST_REUSE=1 starts again from the one
# already built. VBTEST_ONLY=N stops after boot N.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
SRC=$(cd "$(dirname "$0")/.." && pwd)
INC=$SRC/config/includes.chroot
R=${VBTEST_ROOT:-}
if [ -n "$R" ]; then
	L=$(ls -d "$R"/usr/lib/*-linux-gnu | head -1)
	export PATH=$R/usr/bin:$R/usr/sbin:$PATH LD_LIBRARY_PATH=$L:$L/swtpm DEBOOTSTRAP_DIR=$R/usr/share/debootstrap
fi
if [ -z "${VBTEST_NS:-}" ]; then exec env VBTEST_NS=1 unshare -m --propagation private bash "$0" "$@"; fi
OVMF=$R/usr/share/OVMF
W=${VBTEST_DIR:-/var/tmp/osprey-vbtest}
PASS=recovery-pass-1 PIN=482916
M=$W/mnt
mkdir -p "$W" "$M"
loop=""
cleanup() {
	set +e
	[ -n "${swtpm_pid:-}" ] && kill "$swtpm_pid" 2>/dev/null
	for m in $(findmnt -rno TARGET | grep "^$M" | sort -r); do umount -l "$m"; done
	[ -e /dev/mapper/ospreyroot ] && cryptsetup close ospreyroot
	[ -n "$loop" ] && losetup -d "$loop"
}
trap cleanup EXIT
attach() { loop=$(losetup -f --show -P "$W/disk.img"); }
detach() { umount "$M/boot" 2>/dev/null || true; losetup -d "$loop"; loop=""; }
on_boot() { mkdir -p "$M/boot"; mount "${loop}p2" "$M/boot"; }      # the unencrypted /boot, between boots

# ------------------------------------------------------------------ the installed system
build_disk() {
	local esp boot root luks
	rm -f "$W/disk.img"; truncate -s 3G "$W/disk.img"
	sfdisk -q "$W/disk.img" <<-'EOF'
	label: gpt
	size=200MiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B
	size=600MiB, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4
	type=0FC63DAF-8483-4772-8E79-3D69D8477DE4
	EOF
	attach
	mkfs.vfat -F 32 -n EFI "${loop}p1" >/dev/null
	mkfs.ext4 -q -L boot "${loop}p2"
	printf %s "$PASS" | cryptsetup luksFormat --type luks2 --pbkdf pbkdf2 --pbkdf-force-iterations 1000 --batch-mode "${loop}p3" -
	printf %s "$PASS" | cryptsetup open --key-file - "${loop}p3" ospreyroot
	mkfs.btrfs -q /dev/mapper/ospreyroot
	mount /dev/mapper/ospreyroot "$M"; btrfs -q subvolume create "$M/@"; umount "$M"
	mount -o subvol=@ /dev/mapper/ospreyroot "$M"
	mkdir -p "$M/boot"; mount "${loop}p2" "$M/boot"; mkdir -p "$M/boot/efi"; mount "${loop}p1" "$M/boot/efi"
	mkdir -p "$W/cache"
	debootstrap --variant=minbase --cache-dir="$W/cache" trixie "$M" http://deb.debian.org/debian >/dev/null
	esp=$(blkid -s UUID -o value "${loop}p1") boot=$(blkid -s UUID -o value "${loop}p2")
	root=$(blkid -s UUID -o value /dev/mapper/ospreyroot) luks=$(cryptsetup luksUUID "${loop}p3")
	# As the install engine writes them.
	printf 'UUID=%s  /  btrfs  subvol=@,compress=zstd:1,noatime  0 0\nUUID=%s  /boot  ext4  defaults,noatime  0 2\nUUID=%s  /boot/efi  vfat  umask=0077  0 1\n' \
		"$root" "$boot" "$esp" > "$M/etc/fstab"
	echo "ospreyroot UUID=$luks none luks,discard" > "$M/etc/crypttab"
	echo vbtest > "$M/etc/hostname"
	install -D -m 644 -t "$M/etc/default/grub.d" "$INC/etc/default/grub.d/osprey.cfg"
	echo 'GRUB_CMDLINE_LINUX="console=ttyS0,115200"' > "$M/etc/default/grub.d/zz-vbtest.cfg"   # the test's serial console
	# Each boot runs /boot/vbtest-step (written by this script), then powers off.
	cat > "$M/etc/systemd/system/vbtest.service" <<-'EOF'
	[Unit]
	After=multi-user.target
	[Service]
	Type=oneshot
	StandardOutput=tty
	StandardError=tty
	TTYPath=/dev/ttyS0
	ExecStart=/bin/bash -c '. /boot/vbtest-step; echo "VBTEST step-done"; systemctl --no-block poweroff'
	[Install]
	WantedBy=multi-user.target
	EOF
	for d in dev dev/pts proc sys; do mount --bind "/$d" "$M/$d"; done
	DEBIAN_FRONTEND=noninteractive chroot "$M" apt-get -qq install --no-install-recommends -y \
		linux-image-cloud-amd64 initramfs-tools cryptsetup-initramfs systemd-sysv udev kmod btrfs-progs \
		systemd-cryptsetup libtss2-esys-3.0.2-0t64 libtss2-rc0t64 libtss2-mu-4.0.1-0t64 libtss2-tcti-device0t64 \
		systemd-ukify systemd-boot-efi sbsigntool mokutil efibootmgr openssl \
		grub-efi-amd64 grub-efi-amd64-signed shim-signed >/dev/null
	chroot "$M" systemctl enable vbtest.service >/dev/null 2>&1
	chroot "$M" systemctl mask serial-getty@ttyS0.service >/dev/null 2>&1   # its hangup would cut the step's output
	# As the install engine runs it, plus the removable path (no boot entries in the VM's firmware yet).
	chroot "$M" grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Osprey --uefi-secure-boot --no-nvram >/dev/null 2>&1
	chroot "$M" grub-install --target=x86_64-efi --efi-directory=/boot/efi --uefi-secure-boot --removable --no-nvram >/dev/null 2>&1
	chroot "$M" update-grub >/dev/null 2>&1
	for d in sys proc dev/pts dev boot/efi boot; do umount "$M/$d"; done
	umount "$M"; cryptsetup close ospreyroot
	losetup -d "$loop"; loop=""
	cp --sparse=always "$W/disk.img" "$W/disk.fresh.img"
}
fresh() { # the installed system before any boot, with this checkout's Osprey files; new firmware variables and TPM
	cp --sparse=always "$W/disk.fresh.img" "$W/disk.img"
	attach
	printf %s "$PASS" | cryptsetup open --key-file - "${loop}p3" ospreyroot
	mount -o subvol=@ /dev/mapper/ospreyroot "$M"; mount "${loop}p2" "$M/boot"; mount "${loop}p1" "$M/boot/efi"
	install -D -m 755 -t "$M/usr/lib/osprey" "$INC/usr/lib/osprey/settings-root" "$INC/usr/lib/osprey/verified-boot"
	install -D -m 755 -t "$M/etc/initramfs/post-update.d" "$INC/etc/initramfs/post-update.d/osprey-verified-boot"
	install -D -m 755 -t "$M/etc/kernel/postrm.d" "$INC/etc/kernel/postrm.d/zz-osprey-verified-boot"
	for f in hooks/osprey-tpm hooks/osprey-overlay scripts/init-premount/osprey-tpm scripts/local-bottom/osprey-overlay; do
		install -D -m 755 "$INC/etc/initramfs-tools/$f" "$M/etc/initramfs-tools/$f"
	done
	for d in dev dev/pts proc sys; do mount --bind "/$d" "$M/$d"; done
	chroot "$M" update-initramfs -u -k all >/dev/null 2>&1
	for d in sys proc dev/pts dev boot/efi boot; do umount "$M/$d"; done
	umount "$M"; cryptsetup close ospreyroot
	losetup -d "$loop"; loop=""
	cp "$OVMF/OVMF_VARS_4M.ms.fd" "$W/vars.fd"    # Microsoft's keys, Secure Boot on
	rm -rf "$W/tpm"; mkdir -p "$W/tpm"
}

# ------------------------------------------------------------------ booting it
cat > "$W/drive.py" <<'EOF'
# Serial console robot: answers the disk password, the PIN and MokManager's screens; logs everything.
import os, re, socket, subprocess, sys, time
sock, log, cmd = sys.argv[1], sys.argv[2], sys.argv[3:]
pw, pin, code = os.environ["VB_PASS"], os.environ["VB_PIN"], os.environ.get("VB_CODE", "")
q = subprocess.Popen(cmd)
for _ in range(100):
    try:
        s = socket.socket(socket.AF_UNIX); s.connect(sock); break
    except OSError:
        time.sleep(0.1)
s.settimeout(1)
out, seen, deadline = b"", 0, time.time() + 420
DOWN, ENTER = b"\x1b[B", b"\r"
rules = [  # (pattern, keys): answers each new match
    (rb"Please unlock disk", pw.encode() + ENTER),
    (rb"Osprey PIN \(leave empty", pin.encode() + ENTER),
    (rb"Verification failed", ENTER),                   # shim's message for a damaged image: OK
]
# MokManager redraws its screens, so it gets a timed sequence: any key, Enroll MOK, Continue, Yes, the code,
# Reboot. Without a pending request it's left to time out (10 s) and shim goes on.
mok = [(b" ", 3), (DOWN + ENTER, 3), (DOWN + ENTER, 3), (DOWN + ENTER, 3), (code.encode() + ENTER, 3), (ENTER, 0)]
mok_done = not code
pos = {p: 0 for p, _ in rules}
with open(log, "wb") as f:
    def read():
        global out
        try:
            b = s.recv(65536)
        except socket.timeout:
            b = b""
        if b:
            out += b; f.write(b); f.flush()
    while q.poll() is None and time.time() < deadline:
        try:
            read()
        except OSError:
            break
        if not mok_done and b"Press any key to perform MOK management" in out:
            mok_done = True
            for keys, wait in mok:
                s.sendall(keys)
                t = time.time() + wait
                while time.time() < t:
                    read()
            pos = {p: len(out) for p in pos}
        for p, keys in rules:
            m = None
            for m in re.finditer(p, out[pos[p]:]):
                pass
            if m:
                pos[p] += m.end()
                time.sleep(0.5)
                s.sendall(keys)
    if q.poll() is None:
        q.kill(); print("TIMEOUT", file=sys.stderr); sys.exit(3)
EOF

boots=0
boot() { # NAME STEP-SCRIPT  -> $W/NAME.log
	local name=$1 step=$2
	if [ "$boots" = "${VBTEST_ONLY:-}" ]; then echo "stopped after boot $boots, $fails failed"; exit 0; fi
	boots=$((boots + 1))
	attach; on_boot; printf '%s\n' "$step" > "$M/boot/vbtest-step"; detach
	swtpm socket --tpm2 --tpmstate dir="$W/tpm" --ctrl type=unixio,path="$W/swtpm.sock" --daemon --pid file="$W/swtpm.pid"
	swtpm_pid=$(cat "$W/swtpm.pid")
	rm -f "$W/serial.sock"
	VB_PASS=$PASS VB_PIN=$PIN VB_CODE=${code:-} python3 "$W/drive.py" "$W/serial.sock" "$W/$name.log" \
		qemu-system-x86_64 -L "$R/usr/share/qemu" -machine q35,smm=on,accel=kvm -cpu host -m 2048 -smp 2 \
		-global driver=cfi.pflash01,property=secure,value=on \
		-drive if=pflash,format=raw,unit=0,readonly=on,file="$OVMF/OVMF_CODE_4M.secboot.fd" \
		-drive if=pflash,format=raw,unit=1,file="$W/vars.fd" \
		-drive file="$W/disk.img",format=raw,if=virtio \
		-chardev socket,id=chrtpm,path="$W/swtpm.sock" -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 \
		-chardev socket,id=ser,path="$W/serial.sock",server=on,wait=on -serial chardev:ser \
		-display none -vga none -monitor none -nic none || echo "($name: the VM didn't finish)"
	kill "$swtpm_pid" 2>/dev/null || true; swtpm_pid=""
	sed -n 's/\r//; s/.*\(VBTEST .*\)/\1/p' "$W/$name.log" | tr -d '\r' | sed 's/^/    /'
}
v() { sed -n "s/.*VBTEST $2=\([^\r]*\).*/\1/p" "$W/$1.log" | tail -1; }   # NAME KEY -> last value
fails=0
check() { # DESCRIPTION, then a condition
	local d=$1; shift
	if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fails=$((fails + 1)); fi
}
asked() { grep -q "$2" "$W/$1.log"; }

[ "${VBTEST_REUSE:-}" = 1 ] && [ -f "$W/disk.fresh.img" ] || build_disk
fresh
REPORT='echo "VBTEST tpm=$(cat /run/osprey/tpm-unlock 2>/dev/null || echo none)"; /usr/lib/osprey/settings-root verified-boot status | sed "s/^/VBTEST status: /"'

boot 1-enable "$REPORT
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Osprey --uefi-secure-boot >/dev/null 2>&1
/usr/lib/osprey/settings-root verified-boot on 2>&1 | sed 's/^/VBTEST on: /'
efibootmgr | sed 's/^/VBTEST efi: /'"
code=$(sed -n 's/.*type the code \([0-9]\{8\}\).*/\1/p' "$W/1-enable.log" | head -1)
check "verified boot on asks for a MOK enrollment code" test -n "$code"

boot 2-enroll "$REPORT
printf '%s\n%s\n' '$PASS' '$PIN' | /usr/lib/osprey/settings-root tpm on 2>&1 | sed 's/^/VBTEST tpm-on: /'
grep VERIFIED /etc/osprey/tpm-unlock | sed 's/^/VBTEST conf: /'"
code=""     # nothing more to enroll: later MokManager screens are left to time out
check "MokManager enrolled the key" grep -q "VBTEST status: key: enrolled" "$W/2-enroll.log"
check "shim started the signed image" grep -q "VBTEST status: this start: verified" "$W/2-enroll.log"
check "the PIN is tied to verified boot" grep -q "VBTEST conf: VERIFIED=1" "$W/2-enroll.log"

boot 3-pin "$REPORT
before=\$(sha256sum /boot/efi/EFI/Osprey/osprey.efi | cut -c1-16)
update-initramfs -u >/dev/null 2>&1
echo \"VBTEST rebuilt=\$( [ \"\$(sha256sum /boot/efi/EFI/Osprey/osprey.efi | cut -c1-16)\" != \"\$before\" ] && sbverify --cert /etc/osprey/verified-boot/mok.crt /boot/efi/EFI/Osprey/osprey.efi >/dev/null 2>&1 && echo yes || echo no)\"
/usr/lib/osprey/settings-root verified-boot menu 2>&1 | sed 's/^/VBTEST menu: /'"
check "signed image + PIN unlocks" test "$(v 3-pin tpm)" = unlocked
check "update-initramfs rebuilt and re-signed the image" test "$(v 3-pin rebuilt)" = yes

# The attacker's initramfs: Osprey's own, plus the image's PCR signature, plus commands that extend PCR 11 with
# exactly what systemd-stub measures for the image (all public: the image is on the unencrypted EFI partition).
attach; mount "${loop}p1" "$M"
python3 - "$M/EFI/Osprey/osprey.efi" "$W/evil" <<'EOF'
import hashlib, os, struct, sys
pe, out = sys.argv[1], sys.argv[2]
d = open(pe, "rb").read()
o = struct.unpack_from("<I", d, 0x3c)[0]
n, opt = struct.unpack_from("<H", d, o + 6)[0], struct.unpack_from("<H", d, o + 20)[0]
sec = {}
for i in range(n):
    e = o + 24 + opt + 40 * i
    name = d[e:e + 8].rstrip(b"\0").decode()
    vsize, _, rsize, roff = struct.unpack_from("<IIII", d, e + 8)
    sec[name] = d[roff:roff + min(vsize, rsize)] + b"\0" * max(0, vsize - rsize)
order = [".linux", ".osrel", ".cmdline", ".initrd", ".ucode", ".splash", ".dtb", ".uname", ".sbat", ".pcrpkey",
         ".profile", ".dtbauto", ".hwids"]
for x in (".extra", "vbtest-replay", "sections"):
    os.makedirs(out + "/" + x, exist_ok=True)
for name in order:
    if name in sec:
        open(out + "/sections/" + name[1:], "wb").write(sec[name])
open(out + "/.extra/tpm2-pcr-signature.json", "wb").write(sec[".pcrsig"].rstrip(b"\0"))
pcr, k = b"\0" * 32, 0
for name in order:
    if name not in sec:
        continue
    for blob in (name.encode() + b"\0", sec[name]):
        dg = hashlib.sha256(blob).digest()
        pcr = hashlib.sha256(pcr + dg).digest()
        # TPM2_PCR_Extend(PCR 11, sha256) with an empty password session
        body = struct.pack(">I", 11) + struct.pack(">IIHBH", 9, 0x40000009, 0, 0, 0) + struct.pack(">IH", 1, 0x000B) + dg
        open("%s/vbtest-replay/%02d.bin" % (out, k), "wb").write(struct.pack(">HII", 0x8002, 10 + len(body), 0x182) + body)
        k += 1
pcr = hashlib.sha256(pcr + hashlib.sha256(b"enter-initrd").digest()).digest()
open(out + "/expected-pcr11", "w").write(pcr.hex())
EOF
umount "$M"; on_boot
ver=$(find "$M/boot" -maxdepth 1 -name 'vmlinuz-*' -printf '%f\n' | sed 's/^vmlinuz-//' | sort -V | tail -1)
mkdir -p "$W/evil/scripts/init-premount"
sed -e '/^if \[ -n "\$SIG" \]; then$/i for c in /vbtest-replay/*.bin; do cat "$c" > /dev/tpmrm0; done' \
	-e '/^\ttrap /a echo "VBTEST evil-pcr11=$(tr A-F a-f < /sys/class/tpm/tpm0/pcr-sha256/11)" > /dev/console' \
	-e '/out=\$(PIN=/a echo "VBTEST evil-unlock=$(echo $out)" > /dev/console' \
	"$INC/etc/initramfs-tools/scripts/init-premount/osprey-tpm" > "$W/evil/scripts/init-premount/osprey-tpm"
chmod 755 "$W/evil/scripts/init-premount/osprey-tpm"
(cd "$W/evil" && find .extra vbtest-replay scripts | cpio -o -H newc --quiet) > "$M/boot/evil.cpio"
root=$(sed -n 's/^.*root=UUID=\([0-9a-f-]*\).*/\1/p' "$M/boot/grub/grub.cfg" | head -1)
bootuuid=$(blkid -s UUID -o value "${loop}p2")
cat > "$M/boot/grub/custom.cfg" <<EOF
menuentry 'attack: replay' --id attack-replay {
	search --no-floppy --fs-uuid --set=root $bootuuid
	linux /vmlinuz-$ver root=UUID=$root ro rootflags=subvol=@ console=ttyS0,115200
	initrd /initrd.img-$ver /evil.cpio
}
menuentry 'attack: load the signed image first' --id attack-chain {
	search --no-floppy --fs-uuid --set=root $bootuuid
	search --no-floppy --fs-uuid --set=esp $(blkid -s UUID -o value "${loop}p1")
	chainloader (\$esp)/EFI/Osprey/osprey.efi
	linux /vmlinuz-$ver root=UUID=$root ro rootflags=subvol=@ console=ttyS0,115200
	initrd /initrd.img-$ver /evil.cpio
}
EOF
expected=$(cat "$W/evil/expected-pcr11")
detach
if [ -x /usr/lib/systemd/systemd-measure ]; then   # what ukify signed comes from systemd-measure: same value?
	args=(); for f in "$W"/evil/sections/*; do args+=("--$(basename "$f")=$f"); done
	predicted=$(/usr/lib/systemd/systemd-measure calculate "${args[@]}" --phase=enter-initrd --bank=sha256 --json=short |
		python3 -c 'import json, sys; print(json.load(sys.stdin)["sha256"][0]["hash"])')
	check "the replayed PCR 11 is systemd-measure's prediction" test "$predicted" = "$expected"
fi

boot 4-grub "$REPORT
/usr/lib/osprey/settings-root verified-boot menu >/dev/null; grub-editenv /boot/grub/grubenv set next_entry=attack-replay"
check "GRUB's normal entry: no PIN asked" test "$(v 4-grub tpm)" = "skipped: not started from the verified boot image"
check "GRUB's normal entry: the disk password works" grep -q "VBTEST step-done" "$W/4-grub.log"

boot 5-attack-replay "$REPORT
/usr/lib/osprey/settings-root verified-boot menu >/dev/null; grub-editenv /boot/grub/grubenv set next_entry=attack-chain"
check "attack: PCR 11 replayed to the signed value" test "$(v 5-attack-replay evil-pcr11)" = "$expected"
check "attack: the PIN was typed" asked 5-attack-replay "Osprey PIN"
refused() { [ "$(v "$1" tpm)" != unlocked ] && [[ $(v "$1" evil-unlock) == "Failed to unseal secret using TPM2: Operation not permitted"* ]]; }
check "attack: the TPM refused the right PIN (policy, not an error)" refused 5-attack-replay

boot 6-attack-chain "$REPORT"
check "attack after loading the signed image: PCR 11 replayed" test "$(v 6-attack-chain evil-pcr11)" = "$expected"
check "attack after loading the signed image: the TPM refused" refused 6-attack-chain

boot 7-pin "$REPORT"
check "rebuilt image + PIN unlocks" test "$(v 7-pin tpm)" = unlocked

attach; mount "${loop}p1" "$M"
printf 'damaged' | dd of="$M/EFI/Osprey/osprey.efi" bs=1 seek=$(( $(stat -c %s "$M/EFI/Osprey/osprey.efi") / 2 )) conv=notrunc status=none
umount "$M"; detach
boot 8-damaged "$REPORT
/usr/lib/osprey/verified-boot build; sbverify --cert /etc/osprey/verified-boot/mok.crt /boot/efi/EFI/Osprey/osprey.efi >/dev/null 2>&1 && echo 'VBTEST repaired=yes'
/usr/lib/osprey/settings-root verified-boot off 2>&1 | sed 's/^/VBTEST off: /'"
check "damaged image: started through GRUB instead" test "$(v 8-damaged tpm)" = "skipped: not started from the verified boot image"
check "damaged image: rebuilt by verified-boot build" test "$(v 8-damaged repaired)" = yes

boot 9-off "$REPORT
efibootmgr | grep -q 'Osprey (verified boot)' || echo 'VBTEST entry=gone'"
check "off: GRUB again, no PIN" test "$(v 9-off tpm)" = none
check "off: status" grep -q "VBTEST status: verified boot: off" "$W/9-off.log"
check "off: the boot entry is gone" test "$(v 9-off entry)" = gone

echo "$boots boots, $fails failed (logs in $W)"
[ "$fails" = 0 ]
