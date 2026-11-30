# Security in Opal

What protects an Opal computer, what the Secure edition adds for organisations, and what isn't covered yet.
No operating system is impossible to break into; the aim is that attacks are expensive, contained, recorded,
and checkable against a known baseline ([compliance.md](compliance.md)). Report a vulnerability:
[SECURITY.md](../SECURITY.md).

## Every Opal computer

| Protection | How |
|---|---|
| Verified boot | Secure Boot stays on: signed shim, GRUB and kernel. With Secure Boot the kernel runs in lockdown (no unsigned modules, no hibernation) |
| Disk encryption | On by default in the installer (LUKS2, argon2id), at least 8 characters. Turning it off is a choice you make |
| Firewall | ufw on from the first start: nothing comes in unless it was asked for. Phone Link and LocalSend open their ports when installed. System Settings › Firewall |
| Mandatory access control | AppArmor, with the profiles Debian ships (`apparmor-profiles-extra`) |
| Kernel and network hardening | `/etc/sysctl.d/60-opal-hardening.conf`: kernel pointers and logs hidden, ptrace limited to a process's own children, no kexec, no unprivileged BPF, redirects and source routing ignored, spoofed sources dropped. Override one in `/etc/sysctl.d/99-local.conf` |
| Updates | Debian security fixes install by themselves every day, with a snapshot first. Opal's own updates come from a signed apt repository (`tools/apt-key.sh`) |
| Recovery | Btrfs snapshots before every update, bootable from GRUB; optional atomic updates and a read-only system |
| Least privilege | Opal's root helpers (`/usr/lib/opal/*-root`, `settings-root`) run through polkit and check every argument; changes need an administrator's password |
| Sandboxed agents | `opal-agent --sandbox`: a coding agent sees only its project (bubblewrap), with its network full, allowlisted or off |
| Privacy | No telemetry. Weather is opt-in. Cloud AI is used only with your own API key |
| Verifiable releases | `SHA256SUMS` signed with Opal's key, a CycloneDX SBOM of every package in the ISO, and a byte-for-byte reproducible `opal-desktop` package |

## The Secure edition (`sudo ./build.sh --secure`)

For organisations: everything above, plus:

- **Encryption is required.** The installer won't install without it, and the install engine refuses a plan
  that skips it.
- **Read-only system with atomic updates**: apps and system files can't be changed while Opal runs, not by
  malware and not by mistake. Updates are prepared in a copy and switched in at a restart.
- **A strict policy** in `/etc/opal/policy.json` (below): no cloud AI, no coding agents, no Flathub, nothing
  installed from outside Debian, no automatic login, unknown USB devices blocked.
- **USBGuard**: only USB devices plugged in at the first start, and ones an administrator allows in System
  Settings › USB Devices, work. A notice says when one is blocked.
- **Audit log** (auditd, `/etc/audit/rules.d/50-opal.rules`): accounts, sudo and polkit, Opal's policy, USB rules,
  login settings, clock changes, kernel modules, mounts, and every use of sudo, pkexec and Opal's root helpers.
  The rules are locked until the next restart. Read them with `sudo ausearch -k KEY -i`.
- **Central logging**: set `remoteLog` in the policy and the journal goes to your collector
  (systemd-journal-upload).
- **Directory accounts**: System Settings › Users › Network Accounts joins Active Directory or FreeIPA (realmd,
  sssd); people sign in with "Other User…" on the login screen and get a home folder at their first login.
- **Compliance scan**: `sudo /usr/lib/opal/compliance-scan` checks the computer against a published baseline
  with OpenSCAP and writes an HTML report ([compliance.md](compliance.md)).

### The policy: `/etc/opal/policy.json`

Root-owned; Opal's commands check it themselves (the App Store and Settings also say what's turned off).
Anything not in the file is allowed. After changing it: `sudo opal-policy apply`.

```json
{
  "cloudAI": false,
  "agents": false,
  "flathub": false,
  "internetInstalls": false,
  "autoLogin": false,
  "usb": "block-new",
  "remoteLog": "https://logs.example.org:19532"
}
```

| Key | Off means |
|---|---|
| `cloudAI` | Search's Ask, selected-text AI and voice questions use only local models (Ollama) |
| `agents` | `opal-agent` and `opal-mcp` refuse to start; agents can't be installed from the catalog |
| `flathub` | The App Store hides Flathub; `opal-get` and its root helper refuse Flathub apps |
| `internetInstalls` | Catalog items fetched from outside Debian and Flathub are refused (mise, uv, Node, agents, Ollama, LM Studio, NVIDIA's container toolkit, Docker images) |
| `autoLogin` | Automatic login can't be turned on; `apply` turns it off |
| `usb` | `"block-new"` turns on USBGuard (see above); `"allow"` turns it off |
| `remoteLog` | A URL starts sending the journal there; `""` stops it |

**What the policy can't stop.** `agents`, `flathub` and `internetInstalls` stop Opal's own tools. A person who
can run programs can still download one into their home folder. To make that a hard boundary as well, block
the hosts at your network's proxy or firewall, or mount `/home` with `noexec`. Things that need root (system
packages, Flathub system installs, Ollama, NVIDIA's repository) are checked as root and can't be bypassed
without the administrator password.

## Not built yet

- **TPM2 unlock and a fully measured boot.** Today the disk needs a passphrase at every start, and `/boot`
  (kernel and initramfs) isn't encrypted. Secure Boot checks the kernel, but not the initramfs. The fix is a
  signed unified kernel image (kernel and initramfs in one signed file) plus a TPM2 + PIN unlock
  (`systemd-cryptenroll`). Debian's initramfs-tools can't unlock with a TPM, so this means moving to dracut or
  systemd's initrd. It needs testing on real hardware before it ships.
- **Separate administrator account by default.** The account made in Setup Assistant is an administrator.
  Organisations should create standard accounts for daily use (System Settings › Users) and keep the
  administrator for changes.
- **AppArmor profiles for Opal's own root helpers.** They validate their input, but aren't confined yet.
- **Certification.** Opal isn't certified (Common Criteria, FIPS 140-3, DISA STIG); see
  [compliance.md](compliance.md) for what that would take. An independent security audit and a penetration
  test haven't been done.
