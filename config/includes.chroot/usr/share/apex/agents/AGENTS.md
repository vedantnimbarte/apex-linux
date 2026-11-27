# This computer runs Apex

Apex is a Mac-style desktop on Debian 13 "trixie" (+ backports): the Hyprland 0.55 compositor with a Lua
config, a Quickshell (QML) shell, greetd login, Btrfs with snapper snapshots. Use this when the user asks
you to change how their computer looks or behaves. Prefer the user's own config files below over system
files; never edit files under /usr/share/apex (they're replaced on update).

## Where things are

| What | File | Notes |
|---|---|---|
| Appearance, accent, wallpaper, window mode, AI settings | `~/.config/apex/settings.json` | JSON. The shell reloads it live. Keys below. |
| Keyboard/trackpad/Cmd key (Hyprland side) | `~/.config/apex/settings.lua` | Lua table; read at login. |
| Hyprland overrides (monitors, keybindings, window rules) | `~/.config/hypr/hyprland.lua` | Lua, runs after Apex's defaults (`/usr/share/apex/hypr/apex.lua`). Uses the `hl.*` API. |
| Dock apps | `~/.config/apex/dock.json` | `{"pinned": ["firefox-esr.desktop", …]}` |
| Terminal | `~/.config/kitty/kitty.conf` | Colours come from `apex-colors.conf` (written by Apex; don't edit it). |
| GTK look | `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/` | |
| Your apps' launchers | `~/.local/share/applications/*.desktop` | |

### settings.json keys
- `appearance`: `dark` | `light` | `auto` (dark 19:00–07:00); `accent`: `#rrggbb`; `wallpaper`: `default` | `dawn` | `graphite`
- `windows`: `floating` | `tiling` (default for new desktops)
- `agent`: default coding agent for `apex-agent` / `a`: `claude` | `codex` | `gemini` | `opencode`
- `aiBackend`: `auto` | `claude` | `ollama` (Spotlight's Ask); `aiModel` (Claude model id, default `claude-opus-5-5`); `aiLocalModel` (Ollama model, default `gemma3:4b`)
- `dictationModel` (`base`, `small`, …), `dictationLanguage` (`auto`, `en`, …)

## Applying changes
- Hyprland: `hyprctl reload` (or `hyprctl eval 'lua code'` for a quick test). Check a config with `Hyprland --verify-config -c FILE`.
- Shell: picks up settings.json by itself. Restart it with `pkill -x qs; nice -n -5 qs -p /usr/share/apex/shell & disown`.
- Shell actions over IPC: `qs ipc -p /usr/share/apex/shell call spotlight toggle`, `… call osd message ICON "Text" 2`.

## Installing software
- `apex-get list` / `apex-get install ID` (catalog in `/usr/share/apex/catalog.json`: docker, mise, node, uv, databases, ollama, agents, cuda…). It asks for the password itself when needed.
- Language versions: `mise use -g node@22`, `mise use python@3.12` (per project). Python projects: `uv`.
- Debian packages: `sudo apt install …` (ask the user first). Flatpak apps: `flatpak install flathub ID`.
- Prefer user-level installs (mise, uv, npm via mise) over system ones.

## Safety nets
- `apex-agent` snapshots the home folder before and after each agent session; `apex-agent undo` restores the project folder. The system root has snapper snapshots too (`sudo snapper list`), bootable from the boot menu.
- `apex-doctor` checks GPU, drivers, Docker, Ollama and agents.
- API keys live in the login keyring (`secret-tool lookup service apex key ANTHROPIC_API_KEY`); never write them to files.
