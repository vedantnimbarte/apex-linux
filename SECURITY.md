# Security

## Reporting a vulnerability

Please don't open a public issue. Use GitHub's **private vulnerability reporting**: the repository's Security
tab › Report a vulnerability. Include what's affected (a file under `config/includes.chroot`, the installer,
the update repository…), how to reproduce it, and the Osprey version (`cat /usr/share/osprey/version`).

You'll get a reply within 7 days. Fixes reach installed systems through Software Update as soon as they're
merged (every change on `main` is published to the apt repository); a security advisory on GitHub says what
was affected and which version fixes it.

## Supported versions

| Version | Security fixes |
|---|---|
| The latest release and `main` | Yes |
| Older releases | Update: Software Update moves every installed system to the latest Osprey |

The Debian packages underneath Osprey get their fixes from Debian's security team; Osprey installs them by
themselves every day (System Settings › Software Update).

## Scope

In scope: Osprey's own code (`config/includes.chroot`, `build.sh`, `package.sh`, the installer, the root helpers
in `/usr/lib/osprey`), its update repository and release files. Bugs in Debian packages go to Debian
(https://www.debian.org/security/), in Hyprland or Quickshell to those projects.

How Osprey is protected, what the Secure edition adds and what isn't covered: [docs/security.md](docs/security.md).
