#!/bin/bash
# Boot the live ISO headless in QEMU and check the desktop comes up: after SMOKE_WAIT seconds, take a
# screenshot (QEMU monitor screendump) every 30 s until it isn't a plain screen, or SMOKE_TIMEOUT.
#   tests/smoke-vm.sh ISO [OUT.png]      (needs qemu-system-x86 and ovmf; uses KVM when /dev/kvm is usable)
# ponytail: "not plain" means the screen shows something (the installer or desktop, not a black or
# one-colour screen), not that it's the right thing; compare with a reference image if that matters.
set -euo pipefail
ISO=${1:?usage: smoke-vm.sh ISO [OUT.png]}
OUT=${2:-smoke.png}
tmp=$(mktemp -d)
trap 'kill "${qpid:-}" 2>/dev/null || true; rm -rf "$tmp"' EXIT

if [ -w /dev/kvm ]; then accel=kvm; wait=${SMOKE_WAIT:-120}; limit=${SMOKE_TIMEOUT:-600}
else accel=tcg; wait=${SMOKE_WAIT:-600}; limit=${SMOKE_TIMEOUT:-2400}; fi
code="" vars=""
for d in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/qemu/OVMF.fd /usr/share/qemu/edk2-x86_64-code.fd; do
	[ -f "$d" ] && { code=$d; break; }
done
for d in /usr/share/OVMF/OVMF_VARS_4M.fd /usr/share/OVMF/OVMF_VARS.fd /usr/share/qemu/edk2-i386-vars.fd; do
	[ -f "$d" ] && { vars=$d; break; }
done
[ -n "$code" ] && [ -n "$vars" ] || { echo "smoke-vm: no UEFI firmware (install ovmf)" >&2; exit 1; }
cp "$vars" "$tmp/vars.fd"

# Same machine as test-vm.ps1, without a window.
qemu-system-x86_64 -accel "$accel" -machine q35 -cpu max -smp 4 -m 4096 \
	-drive "if=pflash,format=raw,readonly=on,file=$code" -drive "if=pflash,format=raw,file=$tmp/vars.fd" \
	-device virtio-vga,xres=1920,yres=1080,edid=on -device virtio-tablet-pci -device virtio-keyboard-pci \
	-netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
	-cdrom "$ISO" -display none -monitor "unix:$tmp/mon,server,nowait" &
qpid=$!
echo "smoke-vm: booting $ISO ($accel), first look after ${wait}s"
sleep "$wait"

start=$SECONDS
while :; do
	kill -0 "$qpid" 2>/dev/null || { echo "smoke-vm: QEMU exited" >&2; exit 1; }
	rm -f "$tmp/shot.ppm"
	if python3 - "$tmp/mon" "$tmp/shot.ppm" "$OUT" <<'EOF'
import re, socket, struct, sys, time, zlib
mon, ppm, out = sys.argv[1:4]
s = socket.socket(socket.AF_UNIX)
s.connect(mon)
s.sendall(f"screendump {ppm}\n".encode())
# PPM (P6): header "P6 W H 255", then RGB bytes. Wait until QEMU has written all of it.
w = h = 0
px = b""
for _ in range(100):
    time.sleep(0.2)
    try:
        data = open(ppm, "rb").read()
        m = re.match(rb"P6\s+(\d+)\s+(\d+)\s+\d+\s", data)   # exactly one whitespace byte before the pixels
        w, h, px = int(m[1]), int(m[2]), data[m.end():]
        if len(px) >= w * h * 3: break
    except (OSError, TypeError): pass
s.close()
if not w or len(px) < w * h * 3: sys.exit("smoke-vm: no screendump")
px = px[:w * h * 3]
# Write it as PNG (stdlib zlib) so it opens anywhere.
raw = b"".join(b"\0" + px[y * w * 3:(y + 1) * w * 3] for y in range(h))
chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
open(out, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                      + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))
# Plain screen: one colour covers nearly everything, or only a handful of colours.
counts = {}
for i in range(0, len(px) - 2, 3 * 97):   # sample every 97th pixel
    c = px[i:i + 3]
    counts[c] = counts.get(c, 0) + 1
top = max(counts.values()) / sum(counts.values())
print(f"smoke-vm: {w}x{h}, {len(counts)} colours sampled, most common covers {top:.0%}")
sys.exit(0 if len(counts) >= 64 and top < 0.85 else 1)
EOF
	then
		echo "smoke-vm: the screen shows something: ok ($OUT)"
		exit 0
	fi
	[ $((SECONDS - start)) -lt "$limit" ] || { echo "smoke-vm: still a plain screen after $((wait + limit))s ($OUT)" >&2; exit 1; }
	sleep 30
done
