# Apex

**A polished, mouse-first desktop on Debian 13**: menu bar, Dock, Search, Overview and one-click themes,
built on Hyprland and fast on modest hardware.

![Apex switching between the Apex Dark, Tokyo Night, Gruvbox, Nord, Rosé Pine and Apex Light themes](docs/screenshots/themes.gif)

**[Download and install](#install)** · [Features](#features) · [Build it yourself](#build-it-yourself) · [Everything in detail](#everything-in-detail)

Apex is in the spirit of Omarchy, but mouse-first and lean. Hyprland 0.55 (Lua config) draws the windows.
A Quickshell (QML) shell provides the menu bar, Dock, Search, Overview, Quick Settings,
notifications and the login screen, and two apps: System Settings and the App Store.

## Features

### A calm, familiar desktop

![The Apex desktop: Files, Text Editor and the Terminal with Neovim, the menu bar and the Dock](docs/screenshots/desktop.png)

Soft glass panels with a hairline of light, app icons on Apex tiles, and window buttons that stay neutral grey until you point at them. Files is Apex's own file manager, with a
floating glass sidebar, a Columns view with previews, Preview on Space and copy progress in the window, in every theme. Windows float where you put them, or press ⌃⌘T to tile a desktop. The menu bar has File, Edit, View, Window and Help
for every app, and Qt apps show their own menus there. Cmd shortcuts (⌘C, ⌘V, ⌘Q…) work everywhere, and
⌘Tab switches apps.

### Search

![Search looking for "te": apps, system actions and settings](docs/screenshots/spotlight.png)

Press ⌘Space to find apps, files in your home folder, settings and actions. It also does maths, installs apps
from the catalog, searches the web, or asks AI (Claude with your key, or a local model through Ollama).

### Overview

![Overview: every window side by side, with the desktops strip at the top](docs/screenshots/mission-control.png)

Press ⌃↑ or F3, or swipe up with three fingers, to see every window. Drag a window onto another desktop, add
a desktop with +, or remove one with the × on its corner (its windows move to the desktop before it). Swipe left
or right with three fingers to change desktops. An app in full screen (the green button, ⌃⌘F, or a
video or game going full screen) gets a desktop of its own next to yours, and the menu bar shows which desktop
you're on: click it for a list of desktops.

### Quick Settings

![Quick Settings: Do Not Disturb, Night Light, tiling, screen recording, sound and energy mode](docs/screenshots/control-center.png)

Wi-Fi, Bluetooth, Do Not Disturb, Night Light, tiling, screen recording, sound, display brightness, energy mode
and what's playing, all one click from the menu bar.

### Themes

The animation at the top shows six of them. Eight themes are built in: Apex Dark, Apex Light, Tokyo Night,
Catppuccin, Gruvbox, Nord, Rosé Pine and Everforest, plus Auto (light by day, dark at night). A theme sets the
colours, corners, gaps and blur of the whole desktop, colours the terminal, GTK apps, Neovim, btop, VS Code and
Zed, and brings three wallpapers. Pick one in System Settings › Appearance, or with ⌃⇧⌘Space.

*Screenshots are from a QEMU virtual machine (software rendering) at 1920×1080.*

## Install

You need a 64-bit PC with UEFI (Secure Boot can stay on), a USB stick of 4 GB or more, and at least 20 GB of
free disk space, 4 GB of RAM, and a GPU with a kernel (DRM/KMS) driver, since the desktop is Wayland (Hyprland).
Apex can replace the whole disk, or install into free space next to Windows.

1. **Download the ISO** from the Releases page. <!-- TODO: link the release once the ISO is published -->
   The first release isn't published yet; until then, [build the ISO yourself](#build-it-yourself).
2. **Write it to a USB stick.** This erases the stick.
   - Windows: [Rufus](https://rufus.ie) (choose "DD image mode" when asked) or [balenaEtcher](https://etcher.balena.io).
   - macOS or Linux: balenaEtcher, or `sudo dd if=apex.iso of=/dev/sdX bs=4M status=progress oflag=sync`
     (replace `apex.iso` with the downloaded file and `/dev/sdX` with the stick, not your disk).
3. **Boot from the stick.** Restart and open your PC's boot menu (often F12, F11, F10 or Esc while the logo
   shows), pick the USB stick, then **Start Apex**. The installer opens full-screen; choose **Try Apex** to look
   around first.
4. **Install.** Pick your language, keyboard, Wi-Fi and disk, then review and install. You can encrypt the disk.
5. **First start.** The Setup Assistant creates your account and asks for your time zone, theme and windows
   (floating or tiling). It can also install apps and developer tools in the background.

## Everything in detail

| Area | Apex |
|---|---|
| Base | Debian 13 "trixie" + trixie-backports (Linux 7.x, Mesa 26, Hyprland 0.55, Quickshell 0.3, PipeWire 1.6) |
| Windows | Float by default; **Tile This Desktop** (Ctrl+Cmd+T) switches a desktop to tiling. **Layouts**: drag to an edge for a half (near a corner for a quarter), or ⌥⌘U/I/J/K quarters, ⌥⌘D/F/G thirds, ⌥⌘E/T two thirds, ⌥⌘Return fill (also in the Window menu) |
| Menu bar | Apex menu, app name, File/Edit/View/Window/Help that work in every app — or the app's **own menus** for Qt/KDE apps (D-Bus menus), tray, Wi-Fi, battery, Do Not Disturb, recording, Quick Settings, clock |
| Dock | Pinned + running apps, magnification, minimized windows, right-click menu, Trash |
| Apps | F4, the Dock or Search: every app on one frosted screen; type to filter. Out of the box: Firefox, Files, Terminal, Text Editor, Calendar, Contacts, Mail (Thunderbird), Music (Amberol), Camera, Image Viewer, Video Player, Document Viewer, LibreOffice Writer, Calc and Impress, Passwords (Seahorse), Logs, Fonts, plus Apex's own apps. Apex shows what an app is rather than its project's name, and keeps doing so as apps update |
| Desktop widgets | Clock, calendar and weather (wttr.in, opt-in) on the desktop under your windows; System Settings > Desktop & Dock |
| Search | Cmd+Space: apps, calculator, files in ~, system actions, **Install …** (any catalog item), web search, **Ask AI**. **Clipboard history** ⌥⌘V (text you copied, never password-manager copies; `apex-clip`), **Emoji & Symbols** ⌃⌘Space (typed into the app), **colour picker** ⌃⌘C (copies #rrggbb) |
| Overview | Ctrl+Up / F3 / 3-finger swipe up: live window previews, desktops strip, drag windows between desktops, + adds a desktop, × removes one (its windows move to the one before) |
| Desktops | Ctrl+Left/Right or a 3-finger swipe, Ctrl+1…9 (by position). Full-screen apps (green button, ⌃⌘F, videos, games) get a desktop of their own after the current one and go back when they leave full screen. The menu bar shows the desktop number (the app's icon on its own desktop); click for every desktop, New Desktop, Remove This Desktop |
| Keys | Super = Cmd. Cmd+C/V/Z/S/W/Q/T... translated per app (Ctrl+Shift in terminals). **Cmd+Tab app switcher** (hold Cmd; Q quits, H hides). Every shortcut can be changed or turned off in System Settings > Keyboard (defaults: `shortcuts.txt`) |
| Themes | Apex Dark/Light (or Auto by time of day), Tokyo Night, Catppuccin, Gruvbox, Nord, Rosé Pine, Everforest; each sets colours, corners, gaps, blur and 3 wallpapers (public-domain photos, credits in `themes/CREDITS.md`; ⌃⌥⌘Space, Search or "next wallpaper" cycles them, or auto-rotate in Settings) for the shell and windows, and colours the terminal (Ptyxis, kitty), GTK, Neovim, btop, VS Code and Zed. Switch in Settings > Appearance, Search (⌃⇧⌘Space) or by voice; `apex-theme install <git URL>` adds more (format: `/usr/share/apex/themes/README.md`) |
| System Settings | Wi-Fi, Bluetooth, Network (VPN: WireGuard and OpenVPN import, proxy), Phone, Appearance (themes, wallpaper), Accessibility (zoom, screen reader, larger text, increase contrast, reduce motion, pointer size), Desktop & Dock (hot corners, widgets), Displays (arrange, resolution, refresh, scale, rotation, mirroring; reverts in 15 s unless kept; Night Light), Battery (health, energy mode, 80% charge limit), Sound, Notifications (per app: allow, banners, sound), Focus (Do Not Disturb + schedule), Keyboard, Trackpad & Mouse, Printers & Scanners, Users (add, admin, delete, automatic login), Fingerprint & Password, Firewall (ufw), Date & Time, Language & Region, Default Apps, Login Items, AI, Backups, Snapshots, Software Update, About. `apex-settings get/set` does the same from a terminal |
| App Store | The Apex catalog (apps, developer tools, AI, GPU), Flathub search/install (per user, no password), and **Updates**: Apex, the system and Flathub apps in one list, with Update All |
| Activity Monitor | Processes by CPU, memory, energy, disk and network; quit or force quit; live graphs (`apex-monitor`) |
| Files | Apex's own file manager: icons, list (sort by name, date, size, kind) or columns with a preview of the selected file; path bar and free space at the bottom (and, in a Git repository, its branch and how many files changed); Go to Folder ⇧⌘G; **tabs** (⌘T, ⌘W, ⌃Tab; Open in New Tab); **Connect to Server** ⌘K (smb, sftp, ftp, WebDAV; asks for a password or an unknown host key, then shows the server under Locations); search in the folder and below it; sidebar with your folders, disks (mount, eject) and the Trash (Put Back, Empty). Drag to move or copy, ⌘C/⌘X/⌘V (shared with other apps), inline rename (F2), Compress/Extract, Open With, Get Info, Preview (Space), Open in Terminal, Set as Desktop Picture. "Show in Folder" in Firefox and other apps opens Files with the file selected. Never overwrites: a taken name gets " 2" (`apex-files`) |
| Welcome | A short tour at the first login: Search, Overview, windows, the menu bar, themes, Files and the App Store, each with its keys and a Try It button; reopen it from Apps (`apex-welcome`) |
| Sound Recorder | Records the microphone to ~/Recordings as Opus (about 0.5 MB a minute) with a live level meter; play, show in Files, move to the Trash; Space starts and stops (`apex-recorder`) |
| Notes | Plain Markdown files in ~/Notes (first line is the title), saved as you type, search through every note, ⌘N new, Delete moves to the Trash (`apex-notes`, `apex-notes --new`) |
| Clock | World clock (add any city), alarms (days of the week, label; systemd user timers, so they ring with the Clock closed, with Stop and Snooze), stopwatch with laps, timers; ⌘1–4 switch tabs (`apex-clock`, `apex-clock open timers`) |
| Calculator | Basic and scientific keypads (degrees or radians, sin…atan, ln, log, √, !, π, e), type or click, live result, ⌘C copies it (`apex-calculator`; same maths as Search) |
| Disk Utility | Disks and volumes with usage; mount, eject, rename, check, S.M.A.R.T. health, erase external disks (never the system disk) (`apex-disks`) |
| Extras | ⌘⇧5 screenshot & **screen recording** toolbar (wf-recorder; ● in the menu bar to stop), **Preview** (Space in Files), **Backups** (hourly btrbk backups of system + home to an external disk; restore files, folders or the whole home folder), **Night Light** (hyprsunset), **hot corners**, **Focus** schedule, **fingerprint** unlock (lock screen, sudo, polkit), **printing** (CUPS, AirPrint/IPP Everywhere, scanners), **Phone Link** (KDE Connect) and **LocalSend** from the App Store, **Report a Problem** (Help menu or Search: writes a system report with your user and computer name left out, and opens a new GitHub issue to attach it to; `apex-report`) |
| Login / lock | greetd + Quickshell greeter, hyprlock lock screen, in-shell polkit password dialog |
| Install | Own installer: boots full-screen (or "Try Apex"), language → keyboard → Wi-Fi → disk → review. Erase a disk, install into free space next to Windows, or assign partitions; optional LUKS2 encryption. Btrfs (@, @home, @snapshots, @log, @cache), zstd, signed shim + GRUB (Secure Boot). UEFI only |
| First start | Setup Assistant: time zone, Wi-Fi, account, theme, floating/tiling, ⌘ on Super or Alt, natural scrolling, optional apps (Steam, Chromium, VS Code, Zed, Spotify), **Set Up for Development** (tools, coding agents, local AI, dictation, API keys), all installed in the background |
| AI | **Models** in Settings › AI: download, use or remove Ollama models, each marked by whether it fits your graphics card; **Ask** in Search (Claude with your API key, or Ollama on this computer); Cmd+Shift+Space asks about the selected text (Explain, Rewrite, Fix grammar, Summarize, Translate → Copy or Replace); Cmd+Shift+6 asks about a screenshot; **dictation** Cmd+Ctrl+D (Whisper, local); **voice commands** Cmd+Ctrl+V ("open Firefox", "dark mode", "volume 30", or any question); **search by meaning** in Search (local embeddings, `apex-index`); AI menu in the menu bar (GPU/VRAM, loaded models, running agents with memory use and Stop, sessions with Undo) |
| Coding agents | Claude Code, Codex, Gemini CLI, OpenCode: `a` (default agent) / `c` / `cx` / `gem` / `oc` in a terminal, or Cmd+Ctrl+A in the focused terminal's folder; installed on first use; keys from the keyring; **every session snapshotted** (Btrfs) so `apex-agent undo` restores the project; `--sandbox` (bubblewrap: only the project is visible; network full, allowlist-only via a filtering proxy, or none), `--yolo`; each session runs in a systemd scope with memory/CPU limits; agents get **`apex-mcp`** (MCP tools for windows, settings, notifications, screenshots, clipboard, installs, snapshots) and read an Apex guide (`/usr/share/apex/agents/AGENTS.md`) |
| Dev tools | **Profiles**: `apex-get profile web` (build tools, Node, Docker, PostgreSQL, Redis, lazydocker), `python`, `ai`, `data` in one go; `apex-get install docker / mise / node / uv / lazydocker / db-postgres / db-mysql / db-redis / db-mongodb / ollama / lmstudio / cuda / nvidia-container / rocm …` (one password prompt, user tools in ~/.local); git, gh, lazygit, neovim, ripgrep, fzf, jq preinstalled; terminal and editor colours follow the theme; `apex-doctor` checks GPU, drivers, Docker GPU access, Ollama, agents and keys |
| Snapshots | snapper (snapshot before every apt run) + grub-btrfs (boot old snapshots from GRUB: press Esc). A booted snapshot runs on a RAM overlay (fully usable, changes discarded) and System Settings > Snapshots restores it in one click (the old system is kept) |
| Updates | Daily check, count in the Apex menu. Apex itself is the `apex-desktop` package: every change merged to `main` reaches installed systems through Software Update (apt repository in the [`apt` release](https://github.com/vedantnimbarte/apex-linux/releases/tag/apt); config files you changed are kept), and new default apps arrive with it. **Atomic updates** (optional): prepared in a copy of the system, switched in at the next restart, previous system kept; settings changed meanwhile are carried over. **Read-only system** option on top (installs then also take effect after a restart) |
| Editions | `build.sh --atomic`: atomic updates and a read-only system from the first boot. `build.sh --arch arm64`: arm64 ISO for generic UEFI machines. **Game Mode**: Steam Big Picture in gamescope, chosen at the login screen or from the Apex menu ("Switch to Desktop" in Steam returns) |
| GPUs | AMD/Intel via Mesa; laptops with two GPUs get **Open on Dedicated GPU** in the Dock's right-click menu (`apex-gpu run CMD`); NVIDIA: driver (picked by `nvidia-detect`) + `nvidia-persistenced` installed on first boot; CUDA toolkit, GPU-in-Docker and ROCm tools via `apex-get`. Laptops switch to the Performance profile while plugged in (`touch /etc/apex/no-performance-on-ac` to opt out) |
| Speed | zram (zstd), no swap partition, tuned sysctl (swappiness, BBR, max_map_count), I/O schedulers, `preempt=full`, dbus-broker, trimmed services, gamemode, VRR + direct scanout for games |
| Responsiveness | Hyprland runs real-time (SCHED_RR); the shell runs at nice −5; MGLRU thrashing protection (`min_ttl_ms=1000`); earlyoom ends the biggest offender (browsers/Electron/compilers first, never the desktop) before the system freezes; 2-pass blur; no Btrfs quotas (snapper cleanup by count, no qgroup stalls) |

## Layout

```
build.sh                  build the ISO (run as root in Debian/WSL2)
package.sh                build apex-desktop_VERSION_all.deb (Apex's files; in the ISO and the apt release)
packaging/postinst        what the package does on install and update (os-release, diversions, services)
VERSION                   Apex's version (the package adds the commit time)
test-vm.ps1               boot it in QEMU on Windows
assets/                   SVG sources + render.sh (logo, wallpaper, avatar, grub/ boot menu theme),
                          grade-wallpaper.py (tints a photo into a theme wallpaper)
docs/screenshots/         README images (taken in the VM: test-vm.ps1 -Boot -Headless -Size 1920x1080)
tests/logic.test.js       node tests for the shell's search/calculator/layout logic
tests/test_install_engine.py  python tests for the installer's disk logic (gaps, layouts, fstab, plan checks)
tests/test_voice.py       python tests for voice-command parsing (apex-voice)
tests/test_*.py           more python tests: theme, backup restore, clipboard, Activity Monitor, Disk Utility, Files
tests/smoke-vm.sh         boots an ISO headless in QEMU and checks the screen isn't blank (CI)
.github/workflows/        tests on every push; ISO builds, smoke test and releases on v* tags
config/                   live-build tree
  auto/config             lb config options
  package-lists/          packages in the image (*.chroot) and in the ISO pool (*.binary)
  hooks/normal/           chroot hook: services, branding, plymouth, grub-btrfs, dconf
  includes.chroot/        files copied into the image
    usr/share/apex/hypr/      Hyprland Lua config (apex.lua), hyprlock, hypridle
    usr/share/apex/shell/     Quickshell desktop shell
    usr/share/apex/settings/  System Settings app (Quickshell, app id apex-settings)
    usr/share/apex/store/     App Store app (Quickshell, app id apex-store)
    usr/share/apex/monitor/   Activity Monitor (app id apex-monitor)
    usr/share/apex/disks/     Disk Utility (app id apex-disks)
    usr/share/apex/files/     Files (app id apex-files; its helper is usr/bin/apex-files serve)
    usr/share/apex/welcome/   Welcome tour (app id apex-welcome)
    usr/share/apex/ui/        controls shared by the apps (linked into each by the chroot hook)
    usr/share/apex/greeter/   login screen
    usr/share/apex/installer/ installer (shell.qml) and first-boot Setup Assistant (setup.qml)
    usr/lib/apex/install-engine   root side of the installer: probe disks, install from a JSON plan
    usr/lib/apex/setup-helper     root side of Setup Assistant (only while setup is pending)
    usr/bin/apex-*            firstboot, session, settings, store, screenshot/record, update/atomic, backup,
                              agent/mcp/index/voice/appmenu, app installs
    usr/lib/apex/             root helpers (pkexec): apex-get-root, backup-root, snapshots; agent-proxy
    etc/initramfs-tools/      overlay for booting read-only snapshots
    etc/skel/                 per-user defaults (hyprland.lua, dock, GTK, kitty)
    usr/bin/apex-terminal     opens the terminal (Ptyxis; `apex-settings set terminal kitty` for kitty)
```

## Build it yourself

Needs Debian 13 (a WSL2 "Debian" distro works) and ~15 GB free.

```bash
sudo ./build.sh                       # -> /var/tmp/apex-build/live-image-amd64.hybrid.iso
sudo ./build.sh --dev ~/.ssh/id.pub   # test build: SSH into the live session on port 22
sudo ./build.sh --atomic              # Atomic edition (atomic updates + read-only system)
sudo ./build.sh --arch arm64          # arm64 ISO -> /var/tmp/apex-build-arm64 (cross-builds via qemu-user-static: slow)
```

Rebuild the artwork after editing the SVGs: `bash assets/render.sh` (needs `librsvg2-bin python3-pil
grub-common fonts-inter`). It also renders the boot menu theme (`assets/grub/theme.txt`) into
`/boot/grub/themes/apex` for installed systems and `config/bootloaders/grub-pc/live-theme` for the ISO.
Run the tests: `node tests/logic.test.js` and `for t in tests/test_*.py; do python3 "$t"; done`. GitHub Actions
runs them on every push (`.github/workflows/tests.yml`); every push to `main` publishes `apex-desktop` to the
`apt` release (`.github/workflows/apt.yml`); pushing a `v*` tag builds the amd64 and arm64 ISOs,
boots the amd64 one in QEMU as a smoke test (`tests/smoke-vm.sh`) and publishes a release with SHA256SUMS
(`.github/workflows/iso.yml`).

## Translating Apex

Every text in the shell and Apex's apps goes through `I18n.tr("…")` (`usr/share/apex/ui/I18n.qml`), which reads
`/usr/share/apex/i18n/<lang>.json` for the user's language (`pt_BR.json`, then `pt.json`) and falls back to
English. To add a language, copy `config/includes.chroot/usr/share/apex/i18n/template.json` to `LANG.json` and
fill in the values (an empty one stays English). After changing texts, run `python3 tools/i18n.py template`
(CI checks it's current); `python3 tools/i18n.py check LANG` lists what a translation is missing. The
installer switches language as soon as you pick one.

## Test in a VM (Windows)

```powershell
.\test-vm.ps1                        # live session
.\test-vm.ps1 -Disk apex.qcow2       # with a 40 GB disk to try the installer
.\test-vm.ps1 -Boot -Disk apex.qcow2 # boot the installed system
.\test-vm.ps1 -Boot -Disk apex.qcow2 -Usb usb.qcow2  # + a USB disk (backups)
.\test-vm.ps1 -Boot -Disk apex.qcow2 -Headless -Size 1920x1080  # fixed 1080p screen (screenshots; grim over ssh)
ssh -p 2222 -i <key> apex@localhost  # dev builds
```

The VM uses a relative mouse (click to capture, Ctrl+Alt+G to release); `-Tablet` gives an absolute
pointer like Hyper-V's, which Apex's Hyprland patch makes work (see below). The live password is `live`.

"Restart" at the end of an install pauses the VM: QEMU's WHPX accelerator can't reset the guest
(`failed to get xsave state`). Close QEMU and start `.\test-vm.ps1 -Boot -Disk …` instead; real
hardware reboots normally.

## Customising

- `~/.config/hypr/hyprland.lua` loads Apex's defaults, then your overrides (monitors, keys, rules).
- `~/.config/apex/dock.json` pinned Dock apps (or right-click > Keep in Dock).
- System Settings, or `apex-settings set KEY VALUE` / `apex-settings get`: everything lives in
  `~/.config/apex/settings.json` (the shell updates live). `settings.lua` is generated from it for Hyprland.
  The keys are listed in `/usr/share/apex/agents/AGENTS.md`.
- `~/.config/apex/wallpaper.jpg` replaces the theme's wallpaper (or pick any picture in Settings > Appearance;
  your own picture stays when you change theme).
- Themes don't recolour Qt apps other than Apex's own, and GTK apps pick up a new theme when reopened.
- `~/.config/apex/agent-allow.txt` hosts sandboxed agents may reach (network: allowlist).

## Known limits

- **Title bars**: GTK apps (Text Editor, Ptyxis…) and Apex's own apps have Apex window buttons, and are
  dragged by their title bar (dropping on a screen edge fills that half). The green button is full screen; in GTK
  and Qt apps a double-click on the title bar is too (both send the same request), while Apex's
  own apps maximize on a double-click. Apps that leave
  window frames to the compositor (kitty, some Qt and Electron apps) have no title bar, because Hyprland draws
  none without its title-bar plugin, and Debian's Hyprland 0.55 packages can't build that plugin safely yet:
  move them with Cmd+drag.
- **Patched Hyprland**: `build.sh` builds Debian's Hyprland 0.55.2 with `patches/hyprland` (title-bar
  dragging and minimize, the green button as full screen, frames after absolute pointer motion for VMs such as
  Hyper-V); the first build takes
  about 20 minutes more. Native builds only: an arm64 ISO built on an arm64 machine (as the release workflow
  does) gets the patches too, but cross-building arm64 under qemu-user (`--arch arm64` on amd64) keeps Debian's
  Hyprland, without these.

- **Global menu bar**: Qt/KDE apps show their own menus (submenus appear inline, indented). GTK 4 and
  Electron apps don't export menus on Wayland, so they get the generic File/Edit/View, which send
  standard shortcuts.
- **Game Mode** needs a GPU with Vulkan DRM support (AMD, Intel, NVIDIA); it can't run in a VM with
  software rendering, and then says so and returns to the desktop. Steam itself installs from the App Store.
- **arm64** builds target generic UEFI (ACPI) machines and VMs. Snapdragon X laptops need device-tree
  boot entries that aren't there yet; NVIDIA, Steam and gamescope are amd64-only.
- **Files** has no tabs and doesn't connect to network servers (SMB, SFTP) or phones yet: disks and USB sticks
  only. Videos and PDFs show a thumbnail once another app (Loupe, Firefox…) has made one; pictures always do.
- **Desktops** are one row shared by all screens (not a row per screen), and a desktop moves along when a
  full-screen app takes the place after yours, so ⌃3 can then mean the desktop that was 2. Desktops are numbered
  by position, never by an internal number.
- **Atomic updates** carry over files changed after the update started (`/etc`, `/var/lib`), but not deletions.
  Older systems (`@.before-rollback-*`, `@rolled-back-*`) are deleted automatically once a new system has
  started (the previous one, `@prev`, is kept), or in System Settings › Software Update › Free up space
  (`sudo apex-atomic cleanup [--keep N]`).
- **Backups** need a disk formatted for them (Btrfs; System Settings can erase one). Restore files and
  folders from any backup in System Settings › Backups › Restore… (or `apex-backup restore-files`), or your
  whole home folder (a snapshot of /home is taken first, so it can be undone; log out afterwards).
- **Accessibility**: no Sticky Keys or Slow Keys (Hyprland 0.55 has none). Larger text and increased contrast
  apply to GTK apps, not yet to the shell itself. Orca under Hyprland is untested.
