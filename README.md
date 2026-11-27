# Apex

A Debian 13 based desktop distro with a macOS-style interface, in the spirit of Omarchy but
mouse-first and lean. Hyprland 0.55 (Lua config) draws the windows; a Quickshell (QML) shell
provides the menu bar, Dock, Spotlight, Mission Control, Control Center, notifications and login screen.

## What you get

| Area | Apex |
|---|---|
| Base | Debian 13 "trixie" + trixie-backports (Linux 7.x, Mesa 26, Hyprland 0.55, Quickshell 0.3, PipeWire 1.6) |
| Windows | Float by default like macOS; **Tile This Desktop** (Ctrl+Cmd+T) switches a desktop to tiling |
| Menu bar | Apex menu, app name, File/Edit/View/Window/Help that work in every app, tray, Wi-Fi, battery, Control Center, clock |
| Dock | Pinned + running apps, magnification, minimized windows, right-click menu, Trash |
| Spotlight | Cmd+Space: apps, calculator, files in ~, system actions, **Install …** (any catalog item), web search, **Ask AI** |
| Mission Control | Ctrl+Up / F3 / 3-finger swipe up: live window previews, desktops strip, drag windows between desktops |
| Keys | Super = Cmd. Cmd+C/V/Z/S/W/Q/T... translated per app (Ctrl+Shift in terminals). See `shortcuts.txt` |
| Login / lock | greetd + Quickshell greeter, hyprlock lock screen, in-shell polkit password dialog |
| Install | Own installer: boots full-screen (or "Try Apex"), language → keyboard → Wi-Fi → disk → review. Erase a disk, install into free space next to Windows, or assign partitions; optional LUKS2 encryption. Btrfs (@, @home, @snapshots, @log, @cache), zstd, signed shim + GRUB (Secure Boot). UEFI only |
| First start | Setup Assistant: time zone, Wi-Fi, account, light/dark/auto + accent + wallpaper, floating/tiling, ⌘ on Super or Alt, natural scrolling, optional apps (Steam, Chromium, LibreOffice, VS Code, Zed, Spotify), **Set Up for Development** (tools, coding agents, local AI, dictation, API keys), all installed in the background |
| AI | Spotlight **Ask** (Claude with your API key, or Ollama on this computer); Cmd+Shift+Space asks about the selected text (Explain, Rewrite, Fix grammar, Summarize, Translate → Copy or Replace); Cmd+Shift+6 asks about a screenshot; **dictation** Cmd+Ctrl+D (Whisper, local); AI menu in the menu bar (GPU/VRAM, loaded models, agent sessions with Undo) |
| Coding agents | Claude Code, Codex, Gemini CLI, OpenCode: `a` (default agent) / `c` / `cx` / `gem` / `oc` in a terminal, or Cmd+Ctrl+A in the focused terminal's folder; installed on first use; keys from the keyring; **every session snapshotted** (Btrfs) so `apex-agent undo` restores the project; `--sandbox` (bubblewrap: only the project is visible), `--yolo`; agents read an Apex guide (`/usr/share/apex/agents/AGENTS.md`) so they can change system settings |
| Dev tools | `apex-get install docker / mise / node / uv / lazydocker / db-postgres / db-mysql / db-redis / db-mongodb / ollama / lmstudio / cuda / nvidia-container / rocm …` (one password prompt, user tools in ~/.local); git, gh, lazygit, neovim, ripgrep, fzf, jq preinstalled; terminal colours follow light/dark and the accent; `apex-doctor` checks GPU, drivers, Docker GPU access, Ollama, agents and keys |
| Snapshots | snapper (snapshot before every apt run) + grub-btrfs (boot old snapshots from GRUB: press Esc) |
| GPUs | AMD/Intel via Mesa; NVIDIA: driver (picked by `nvidia-detect`) + `nvidia-persistenced` installed on first boot; CUDA toolkit, GPU-in-Docker and ROCm tools via `apex-get`. Laptops switch to the Performance profile while plugged in (`touch /etc/apex/no-performance-on-ac` to opt out) |
| Speed | zram (zstd), no swap partition, tuned sysctl (swappiness, BBR, max_map_count), I/O schedulers, `preempt=full`, dbus-broker, trimmed services, gamemode, VRR + direct scanout for games |
| Responsiveness | Hyprland runs real-time (SCHED_RR); the shell runs at nice −5; MGLRU thrashing protection (`min_ttl_ms=1000`); earlyoom ends the biggest offender (browsers/Electron/compilers first, never the desktop) before the system freezes; 2-pass blur; no Btrfs quotas (snapper cleanup by count, no qgroup stalls) |

## Layout

```
build.sh                  build the ISO (run as root in Debian/WSL2)
test-vm.ps1               boot it in QEMU on Windows
assets/                   SVG sources + render.sh (logo, wallpaper, avatar, grub/ boot menu theme)
tests/logic.test.js       node tests for the shell's search/calculator/layout logic
tests/test_install_engine.py  python tests for the installer's disk logic (gaps, layouts, fstab, plan checks)
config/                   live-build tree
  auto/config             lb config options
  package-lists/          packages in the image (*.chroot) and in the ISO pool (*.binary)
  hooks/normal/           chroot hook: services, branding, plymouth, grub-btrfs, dconf
  includes.chroot/        files copied into the image
    usr/share/apex/hypr/      Hyprland Lua config (apex.lua), hyprlock, hypridle
    usr/share/apex/shell/     Quickshell desktop shell
    usr/share/apex/greeter/   login screen
    usr/share/apex/installer/ installer (shell.qml) and first-boot Setup Assistant (setup.qml)
    usr/lib/apex/install-engine   root side of the installer: probe disks, install from a JSON plan
    usr/lib/apex/setup-helper     root side of Setup Assistant (only while setup is pending)
    usr/bin/apex-*            firstboot, live session, screenshot, update, app installs
    etc/skel/                 per-user defaults (hyprland.lua, dock, GTK, kitty)
```

## Build

Needs Debian 13 (a WSL2 "Debian" distro works) and ~15 GB free.

```bash
sudo ./build.sh                       # -> /var/tmp/apex-build/live-image-amd64.hybrid.iso
sudo ./build.sh --dev ~/.ssh/id.pub   # test build: SSH into the live session on port 22
```

Rebuild the artwork after editing the SVGs: `bash assets/render.sh` (needs `librsvg2-bin python3-pil
grub-common fonts-inter`). It also renders the boot menu theme (`assets/grub/theme.txt`) into
`/boot/grub/themes/apex` for installed systems and `config/bootloaders/grub-pc/live-theme` for the ISO.
Run the logic tests: `node tests/logic.test.js`.

## Test in a VM (Windows)

```powershell
.\test-vm.ps1                        # live session
.\test-vm.ps1 -Disk apex.qcow2       # with a 40 GB disk to try the installer
.\test-vm.ps1 -Boot -Disk apex.qcow2 # boot the installed system
ssh -p 2222 -i <key> apex@localhost  # dev builds
```

The VM uses a relative mouse (click to capture, Ctrl+Alt+G to release). With QEMU's absolute
tablet (`-Tablet`), Hyprland 0.55 omits `wl_pointer.frame` after motion, so Qt surfaces (the
Apex shell) miss hover updates. Real mice and touchpads are not affected. The live password is `live`.

"Restart" at the end of an install pauses the VM: QEMU's WHPX accelerator can't reset the guest
(`failed to get xsave state`). Close QEMU and start `.\test-vm.ps1 -Boot -Disk …` instead; real
hardware reboots normally.

## Customising

- `~/.config/hypr/hyprland.lua` loads Apex's defaults, then your overrides (monitors, keys, rules).
- `~/.config/apex/dock.json` pinned Dock apps (or right-click > Keep in Dock).
- `~/.config/apex/settings.json` appearance (`dark`/`light`/`auto`), `accent`, `wallpaper`, `windows`
  (the shell updates live); `settings.lua` holds the Hyprland side (`windows`, `cmdKey`, `naturalScroll`).
- `~/.config/apex/wallpaper.jpg` replaces the wallpaper.

## Known limits

- **Global menu bar**: File/Edit/View send standard shortcuts to the focused app, so they work
  everywhere, but they are generic. Apps' own menus are not shown: Hyprland has no
  app-menu protocol, and GTK4/Electron apps don't export menus on Wayland.
- **Cmd+Tab** jumps to the previous app; there is no app-switcher overlay yet.
- **System Settings** opens your `hyprland.lua`; there is no graphical settings app yet.
- Booting a read-only snapshot from GRUB works for recovery, but Debian's initramfs has no
  overlay hook, so some services complain until you roll back with `snapper rollback`.
- Tiling auto-applies to new windows on desktops 1–10.
