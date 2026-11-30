# This computer runs Opal

Opal is a desktop on Debian 13 "trixie" (+ backports): the Hyprland 0.55 compositor with a Lua
config, a Quickshell (QML) shell, greetd login, Btrfs with snapper snapshots. Use this when the user asks
you to change how their computer looks or behaves. Prefer the user's own config files below over system
files; never edit files under /usr/share/opal (they're replaced on update).

## Where things are

| What | File | Notes |
|---|---|---|
| Theme, wallpaper, displays, input, Night Light, Focus, hot corners, AI | `~/.config/opal/settings.json` | JSON. Change it with `opal-settings set KEY VALUE` (keeps other keys, applies live, reloads Hyprland when needed). Keys below. |
| Hyprland side of the same settings | `~/.config/opal/settings.lua` | Generated from settings.json by opal-settings; don't edit. |
| Hyprland overrides (monitors, keybindings, window rules) | `~/.config/hypr/hyprland.lua` | Lua, runs after Opal's defaults (`/usr/share/opal/hypr/opal.lua`). Uses the `hl.*` API. |
| Dock apps | `~/.config/opal/dock.json` | `{"pinned": ["firefox-esr.desktop", …]}` |
| Terminal | Ptyxis (GNOME terminal); kitty if settings.json `terminal` is `kitty` | Open one with `opal-terminal [--title T] [--dir D] [--hold] -- CMD`. Colours come from the theme (Ptyxis palette `opal-<theme>`, kitty `opal-colors.conf`; don't edit those). |
| GTK look | `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/` | |
| Your apps' launchers | `~/.local/share/applications/*.desktop` | |

### settings.json keys
- `theme`: a theme id from `opal-theme list` (opal-dark, opal-light, tokyo-night, catppuccin, gruvbox, nord, rose-pine, everforest, or installed ones) | `auto` (Opal Light 07:00–19:00); setting it applies it everywhere. `wallpaper`: a picture's full path (a theme sets its own when switched; `opal-theme wallpaper next` cycles the theme's); `wallpaperRotate`: `off` | `15m` | `1h` | `1d`. Theme files: `/usr/share/opal/themes/README.md`; `opal-theme install URL` adds one
- `monitors`: `[{"output": "DP-1", "mode": "2560x1440@144", "position": "0x0", "scale": 1.25, "transform": 0}, {"output": "HDMI-A-1", "disabled": true}]` (empty: automatic)
- `naturalScroll`, `tapToClick` (bool); `pointerSpeed` (-1..1); `repeatRate` (per s), `repeatDelay` (ms); `cmdKey`: `super` | `alt`
- `nightShift`: `{"enabled": true, "mode": "schedule" | "always", "from": "21:00", "to": "07:00", "temp": 4000}`
- `focus` (Do Not Disturb): `{"dnd": true, "schedule": true, "from": "22:00", "to": "07:00", "whileRecording": true}`
- `hotCorners`: `{"tl"|"tr"|"bl"|"br": "mission" | "spotlight" | "notifications" | "store" | "lock" | "desktop"}`
- `windows`: `floating` | `tiling` (default for new desktops)
- `agent`: default coding agent for `opal-agent` / `a`: `claude` | `codex` | `gemini` | `opencode`
- `aiBackend`: `auto` | `claude` | `ollama` (Ask in Search); `aiModel` (Claude model id, default `claude-opus-5-5`); `aiLocalModel` (Ollama model, default `gemma3:4b`)
- `dictationModel` (`base`, `small`, …), `dictationLanguage` (`auto`, `en`, …)
- `mcp` (bool, default true): agents get the `opal` MCP server; `agentMemory` (`80%`, `""` = no limit), `agentCpu` (`50%` of all cores);
  `agentNetwork` for `--sandbox` sessions: `all` | `allowlist` (`~/.config/opal/agent-allow.txt`) | `none`
- Accessibility: `reduceMotion` (bool: Hyprland animations off), `zoom` (1 = off … 4: screen zoom around the pointer), `zoomKeys` (bool: zoom shortcuts on),
  `cursorSize` (24–96), `textScale` (1, 1.15, 1.3, 1.5; also GTK's text-scaling-factor), `increaseContrast` (bool; GTK HighContrast), `screenReader` (bool: Orca); Sticky Keys and Slow Keys are system-wide, not settings keys:
  `pkexec /usr/lib/opal/settings-root sticky-keys on|off`, `slow-keys 200…1000|off` (keyd, `/etc/keyd/opal-a11y.conf`)
- `clock24` (bool, default false: 24-hour menu bar clock), `menuBarDate` (bool, default true: date in the menu bar)
- `notifyApps`: `{"firefox-esr": {"name": "Firefox", "icon": "…", "allow": true, "banners": true, "sound": true}}` (apps are added as they notify)
- `terminal`: `ptyxis` | `kitty` (opal-terminal); `widgets`: desktop widgets (read by shell/Widgets.qml)
- Root side of System Settings: `pkexec /usr/lib/opal/settings-root` (charge limit, locale, users, autologin, ufw; see its header). Time zone and NTP: `timedatectl`; VPN: `nmcli`; proxy: `gsettings org.gnome.system.proxy`; default apps: `xdg-mime` / `xdg-settings`

## Your MCP tools (opal-mcp)
If the `opal` MCP server is connected, prefer its tools over editing files: `list_windows`, `focus_window`,
`move_window_to_desktop`, `switch_desktop`, `launch_app`, `get_settings` / `set_setting`, `notify`, `screenshot`,
`clipboard_get` / `clipboard_set`, `set_volume`, `system_info`, `install_software`, `snapshot_home`, `opal_command`.

## Applying changes
- Hyprland: `hyprctl reload` (or `hyprctl eval 'lua code'` for a quick test). Check a config with `Hyprland --verify-config -c FILE`.
- Shell: picks up settings.json by itself. Restart it with `pkill -x qs; nice -n -5 qs -p /usr/share/opal/shell & disown`.
- Shell actions over IPC: `qs ipc -p /usr/share/opal/shell call spotlight toggle`, `… call osd message ICON "Text" 2`.

## Opal commands
- `opal-settings [PAGE]` opens System Settings (wifi, displays, sound, keyboard, ai, backup, snapshots, update…).
- `opal-store [SEARCH]` App Store (catalog + Flathub). `opal-record start screen|area` / `stop`. `opal-voice "dark mode"`.
- `opal-backup status|now|disks` (backups), `opal-atomic status|update` (atomic updates), `opal-index search "…"` (search by meaning).

## Installing software
- `opal-get list` / `opal-get install ID` (catalog in `/usr/share/opal/catalog.json`: docker, mise, node, uv, databases, ollama, agents, cuda…). It asks for the password itself when needed.
- Language versions: `mise use -g node@22`, `mise use python@3.12` (per project). Python projects: `uv`.
- Debian packages: `sudo apt install …` (ask the user first). Flatpak apps: `flatpak install flathub ID`.
- Prefer user-level installs (mise, uv, npm via mise) over system ones.

## Safety nets
- `opal-agent` snapshots the home folder before and after each agent session; `opal-agent undo` restores the project folder. The system root has snapper snapshots too (`sudo snapper list`), bootable from the boot menu.
- `opal-doctor` checks GPU, drivers, Docker, Ollama and agents.
- API keys live in the login keyring (`secret-tool lookup service opal key ANTHROPIC_API_KEY`); never write them to files.
