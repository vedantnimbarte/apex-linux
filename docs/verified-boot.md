# Verified boot

Optional, off by default. It closes the gap described in [security.md](security.md): with Secure Boot alone,
nothing checks the initramfs or GRUB's configuration, so someone with a few minutes alone with the computer can
change them on the unencrypted `/boot` partition, and the TPM still hands over the disk key for the PIN.

With verified boot on, Osprey starts from **one signed file** (kernel, initramfs and command line together), and the
TPM gives the disk key only to that file. A changed initramfs, kernel or command line can't get the key, even with
the right PIN.

```sh
sudo /usr/lib/osprey/settings-root verified-boot on       # then restart and confirm the key (below)
sudo /usr/lib/osprey/settings-root verified-boot status
sudo /usr/lib/osprey/settings-root verified-boot menu     # the next start only goes through GRUB (snapshots)
sudo /usr/lib/osprey/settings-root verified-boot off
```

There's no switch in System Settings yet: it hasn't been tried on real hardware (see [What's left](#whats-left)).

## How it works

| Piece | What it is |
|---|---|
| The image | `/boot/efi/EFI/Osprey/osprey.efi`, a unified kernel image built by `ukify`: systemd's EFI stub, Debian's signed kernel, Osprey's initramfs and the kernel command line (from `/etc/default/grub`, which is on the encrypted disk). Rebuilt and re-signed after every initramfs update (`/etc/initramfs/post-update.d/osprey-verified-boot`) and kernel removal (`/etc/kernel/postrm.d/zz-osprey-verified-boot`), by `/usr/lib/osprey/verified-boot` |
| Two keys | Made on the computer, kept in `/etc/osprey/verified-boot` (root only, on the encrypted disk). `mok.key` signs the image for Secure Boot; `pcr.key` signs the value PCR 11 will have when the image runs |
| Shim's trust | `mok.der` is enrolled in shim's MOK list with `mokutil`. That needs a person at the computer: at the next start a blue screen (MokManager) asks to confirm, with a one-time code |
| The boot entry | A UEFI boot entry, **Osprey (verified boot)**, first in the boot order: Osprey's shim (`\EFI\Osprey\shimx64.efi`) with the image as its argument. No GRUB in between. GRUB's own entry, **Osprey**, stays next in the boot order |
| The TPM | The PIN's key is sealed to PCR 7 (as measured on that path) **and** a signed PCR 11 policy (`systemd-cryptenroll --tpm2-pcrs=7 --tpm2-public-key=pcr.pem --tpm2-public-key-pcrs=11 --tpm2-with-pin=yes`) |
| The initramfs | `scripts/init-premount/osprey-tpm` measures `enter-initrd` into PCR 11 before it asks for the PIN, unlocks with the signature systemd's stub put in `/.extra`, and measures `leave-initrd` on its way out, so nothing later in the same start can unseal the key |

What each PCR proves at the moment the initramfs asks the TPM:

- **PCR 7** is the firmware's and shim's record of Secure Boot: its state, its keys, and which certificate
  checked each program shim started, in order. On the verified path, the first program shim checks is Osprey's
  image, with Osprey's key. Nothing else is signed with that key, and Osprey's image only runs its own kernel,
  initramfs and command line (with Secure Boot on, systemd's stub ignores a command line passed to it). Any other
  path, including GRUB, starts with a program checked by Debian's key, and PCR 7 comes out different.
- **PCR 11** is what systemd's stub measured: every part of the image, then `enter-initrd`. The TPM accepts
  any value signed with `pcr.key`, so kernel and initramfs updates don't need the PIN set again. After
  `leave-initrd` no signed value matches any more.
- **The PIN** limits who can unlock; the TPM locks after too many wrong ones.

## Why this design

Debian 13 has everything needed: `systemd-ukify` and `systemd-boot-efi` (systemd 257's `ukify` and stub),
`sbsigntool`, `mokutil`, shim 16.1 (`shim-signed`) and GRUB 2.12 (`grub-efi-amd64-signed`, which verifies what it
starts through shim and has GRUB's `tpm` module built in). The candidates:

**(a) The signed image, started from GRUB's menu.** It keeps the menu, but it doesn't work. GRUB is signed with
Debian's key and starts anything Debian signed with any initramfs. An attacker's `grub.cfg` can load Osprey's
image (`chainloader`), which makes shim record Osprey's key in PCR 7 the same way, and then boot Debian's kernel
with their own initramfs. That initramfs can then put PCR 11 where systemd's stub would have: what the stub
measures is the image's sections, and the image is on the unencrypted EFI partition. If the real start also
went GRUB → image, PCR 7 and PCR 11 would both match and the TPM would hand over the key. The VM test runs both
parts of this attack (boots 5 and 6): the replay reaches the signed PCR 11 exactly, and only PCR 7, which differs
because the real start doesn't go through GRUB, stops it. It would only hold with GRUB if GRUB refused
everything but signed images, which Debian's GRUB can't be configured to do.

**(b) Also binding PCR 8 and 9 (GRUB's own measurements).** GRUB measures every file it reads into PCR 9 and every
command into PCR 8: `grub.cfg`, `grubenv`, the theme, fonts, the kernel, the initramfs. Those change all the time
here: grub-btrfs rewrites its menu after every snapshot (before every update and hourly), and `grubenv` changes
between starts. The PIN would stop working after nearly every start. Predicting the values means simulating
GRUB's script, and `systemd-pcrlock` (systemd 257) doesn't model GRUB. Sealing again "on the next start that
works" trusts whatever ran on that start, which is the moment an attacker would choose.

**(c) systemd-boot.** Debian's signed systemd-boot is checked with Debian's key, so GRUB can imitate it as in (a).
Signed with Osprey's own key instead, it would still start type #1 entries (a signed kernel with any initramfs, and
a command line that can be edited), and it can start GRUB.

**Chosen: shim starts the signed image directly.** It's the shortest chain where "Osprey's key was checked first"
is something only Osprey's own image can cause. The cost is GRUB's menu: it's still there, but one step away (below).

## What it protects against

- **Changing the initramfs, kernel or command line** on `/boot` or the EFI partition to catch the PIN and unlock
  the disk on the same start (and, say, plant something on it). The changed files can't get the key, with or
  without the PIN.
- **Booting Debian's signed kernel from GRUB with another initramfs**, also when it replays the measurements of
  Osprey's image (tested).
- **Running the image's initramfs again later in the same start**: `leave-initrd` closes PCR 11.

## What it doesn't

- **A fake PIN prompt.** An attacker's initramfs can still show a prompt that looks like Osprey's and record what
  you type. It can't unlock the disk with the PIN, so it has to ask for the **disk password** to go on. **If Osprey
  asks for the disk password when it normally asks for the PIN, and you didn't choose GRUB, a snapshot or a
  firmware update, don't type it: turn the computer off.** With the PIN alone, they'd need the computer again,
  and to start it the real way. Showing that a start is genuine before you type (a code from the TPM, like
  `tpm2-totp`) isn't built.
- **The firmware itself**, memory attacks (DMA, cold boot), or anyone who already has root on the running system.
  Root can read the signing keys. Debian's kernels also trust MOK keys for kernel modules, so root could sign a
  module with Osprey's key and load it despite Secure Boot's lockdown; Debian's DKMS key has the same property.
- **Older images.** Every image signed here stays acceptable to the TPM. Only the newest is kept, but someone
  could keep a copy of an older one (an older kernel and initramfs, also signed by Osprey).

## Costs

- **GRUB's menu and the snapshots are one step away.** Osprey starts straight from the image, so there's no menu
  to open with Esc. To get to it: `settings-root verified-boot menu` (the next start only goes through GRUB), or
  the firmware's boot menu (F12, F9, Esc… depending on the computer) and choose **Osprey**. Starts through GRUB,
  including snapshots and older kernels, ask for the disk password: the PIN isn't offered there, since the TPM
  would refuse it.
- **One confirmation at the next start** (MokManager, with a code), and the PIN has to be set again after it,
  from a verified start (turning verified boot on turns the PIN off).
- **Space on the EFI partition**: the image is about the size of the kernel plus the initramfs, twice that while
  it's replaced. Osprey's installer makes a 512 MB partition; a small Windows one (100 MB) may be too small.
- **A few seconds per initramfs update** to build and sign the image.
- Only the newest kernel is on the verified path; older ones are in GRUB's menu.

## When something goes wrong

Every failure ends at the disk password, which always works.

| What happens | What you see | Way back |
|---|---|---|
| The key wasn't enrolled (MokManager skipped, wrong code) | Shim can't check the image ("Security Policy Violation"), shows MokManager for 10 seconds, then the firmware goes on to GRUB: disk password | `verified-boot on` again (a new code), or `off` |
| Building the image fails during an update | The image is removed, so the start goes through GRUB: disk password. `verified-boot status` shows the error | The next update, or `sudo /usr/lib/osprey/verified-boot build` |
| The image is damaged | Shim says "Verification failed: Security Violation" twice: press Enter each time (it waits for that, and without it the firmware restarts the same entry after 5 minutes). Then MokManager for 10 seconds, then GRUB: disk password | `sudo /usr/lib/osprey/verified-boot build` |
| The firmware forgets the boot entry or resets the boot order | GRUB, disk password | `verified-boot on` again |
| A new kernel doesn't start | Nothing useful on screen | Firmware boot menu › **Osprey** (GRUB) › Advanced options › the older kernel |
| Secure Boot turned off, a firmware or shim update | PCR 7 changed: disk password, and the notice to set the PIN again | Set the PIN again |
| The keys in `/etc/osprey/verified-boot` are lost | Images can't be built: GRUB, disk password | `verified-boot off`, then `on` (new keys, a new confirmation) |

`verified-boot off` removes the boot entry and the image, and turns the PIN off (set it again for the normal
start). The key stays enrolled in shim, which is harmless; `sudo mokutil --delete /etc/osprey/verified-boot/mok.der`
removes it (confirmed in MokManager again).

## Tested

`tests/verified-boot-vm.sh` (root, KVM; not in CI) installs a small Debian 13 the way Osprey's installer lays it
out (EFI partition, `/boot`, LUKS2 with Btrfs `@`; Debian's signed shim 16.1, GRUB 2.12 and 6.12 kernel; Osprey's
initramfs hooks, `settings-root` and `verified-boot`) and boots it nine times in QEMU with OVMF (Microsoft's
keys, Secure Boot on) and a software TPM, through the serial console: it types the disk password, the PIN and
MokManager's keys like a person would.

```
ok   verified boot on asks for a MOK enrollment code
ok   MokManager enrolled the key
ok   shim started the signed image
ok   the PIN is tied to verified boot
ok   signed image + PIN unlocks
ok   update-initramfs rebuilt and re-signed the image
ok   the replayed PCR 11 is systemd-measure's prediction
ok   GRUB's normal entry: no PIN asked
ok   GRUB's normal entry: the disk password works
ok   attack: PCR 11 replayed to the signed value
ok   attack: the PIN was typed
ok   attack: the TPM refused the right PIN (policy, not an error)
ok   attack after loading the signed image: PCR 11 replayed
ok   attack after loading the signed image: the TPM refused
ok   rebuilt image + PIN unlocks
ok   damaged image: started through GRUB instead
ok   damaged image: rebuilt by verified-boot build
ok   off: GRUB again, no PIN
ok   off: status
ok   off: the boot entry is gone
9 boots, 0 failed
```

The two attacks are the ones in (a) above: GRUB boots Debian's signed kernel with an initramfs that carries
the image's PCR signature and extends PCR 11 to exactly the signed value (computed from the image's sections,
and checked against `systemd-measure`), once directly and once after loading Osprey's image with `chainloader`.
The right PIN is typed both times and the TPM refuses it: `Failed to unseal secret using TPM2: Operation not
permitted`, because PCR 7 differs. `tests/tpm-unlock-swtpm.sh` (the PIN without verified boot) still passes.

Three things the VM turned up, now handled: shim ignores a boot entry's argument unless it ends in a space or
NUL (`efibootmgr -u` adds neither); `systemd-pcrextend` skips measuring unless it can see systemd-stub's EFI
variable, which isn't mounted under initramfs-tools (`SYSTEMD_FORCE_MEASURE=1`); and systemd's TPM2 plugin
didn't find the signature through `tpm2-signature=`, only in its default places (it's copied to `/run/systemd`
while unlocking, and removed after).

## What's left

- **Real hardware.** Everything above ran in a VM (OVMF). Still to try on real computers: that the firmware
  passes the boot entry's argument to shim unchanged (some add data of their own; shim drops what it recognises)
  and keeps the entry and the boot order; MokManager on real screens and keyboards; that the firmware's PCR 7
  events are as stable from start to start as OVMF's; real TPMs (only swtpm so far).
- **System Settings.** A switch next to "Unlock with a PIN", the MokManager code shown in a dialog, a "Restart
  to the boot menu" button in Snapshots (`verified-boot menu`), and the login notice for a failed image build
  (`/var/lib/osprey/verified-boot-error`).
- **Atomic updates.** Inside `osprey-atomic`'s copy of the system the image is rebuilt on the shared EFI partition
  before the switch, like `/boot`'s kernel and initramfs today. If the update then fails, the next start uses the
  new kernel with the old system, as it already would through GRUB.
- **arm64.** The same commands should work (`shimaa64.efi`, `linuxaa64.efi.stub`), untried.
- **Showing that a start is genuine** before the PIN is typed (see above).
- **Making it the default**, at least for the Secure edition, once the above is done.
