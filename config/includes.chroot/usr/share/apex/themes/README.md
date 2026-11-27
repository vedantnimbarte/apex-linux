# Apex themes

A theme is a folder with a `theme.json` and, optionally, a `wallpapers/` folder of `.jpg`, `.png` or `.webp` pictures.
Bundled themes live here; ones you install go to `~/.local/share/apex/themes/<id>/`.

```sh
apex-theme list                 # installed themes (* = current)
apex-theme set nord             # or "auto": Apex Light by day, Apex Dark from 7 PM
apex-theme install https://github.com/you/apex-theme-dracula
apex-theme remove dracula
apex-theme wallpaper next       # the theme's next wallpaper (also ⌃⌥⌘Space)
```

Switch in System Settings › Appearance, Spotlight ("theme", or ⌃⇧⌘Space), or by voice ("switch to the Nord theme").

## theme.json

```json
{
  "name": "Dracula",
  "dark": true,
  "colors": {
    "background": "#282a36", "surface": "#343746", "foreground": "#f8f8f2", "muted": "#6272a4",
    "accent": "#bd93f9", "red": "#ff5555", "green": "#50fa7b", "yellow": "#f1fa8c",
    "orange": "#ffb86c", "blue": "#8be9fd", "magenta": "#ff79c6", "cyan": "#8be9fd"
  },
  "terminal": ["#21222c", "#ff5555", "#50fa7b", "#f1fa8c", "#bd93f9", "#ff79c6", "#8be9fd", "#f8f8f2",
               "#6272a4", "#ff6e6e", "#69ff94", "#ffffa5", "#d6acff", "#ff92df", "#a4ffff", "#ffffff"],
  "style": {
    "radius": 8, "gapsIn": 5, "gapsOut": 10, "border": 2, "glass": true, "shadow": true,
    "font": "Inter", "monoFont": "JetBrains Mono", "icons": "Papirus-Dark"
  }
}
```

- **colors** (required, all twelve, `#rrggbb`): `background` is windows and the terminal, `surface` is panels,
  sidebars and the menu bar, `muted` is secondary text and comments.
- **terminal** (optional): the 16 ANSI colours. Without it they come from `colors`.
- **style** (optional; Apex's defaults shown in apex-dark):
  - `radius` (0–32): corner rounding for windows and the shell. 0 gives square corners everywhere.
  - `gapsIn`/`gapsOut`: space between tiled windows and the screen edge. `border`: window border width.
  - `glass`: translucent, blurred panels (`false` = solid). `shadow`: window shadows.
  - `activeBorder`/`inactiveBorder`: `#rrggbb` or `#rrggbbaa`. They default to the accent colour and to `muted`.
  - `font`, `monoFont`, `icons`: names of installed fonts and an installed icon theme.
  - `gtk`: `"colors"` (default) recolours GTK apps. `"adwaita"` keeps the stock Adwaita look.
- **wallpapers** (optional): a list of pictures. Without it, every picture in `wallpapers/` is used, in name order.
  The first one becomes the desktop picture when you switch to the theme, unless you chose your own picture.
  ⌃⌥⌘Space, Spotlight's "Next Wallpaper", "next wallpaper" by voice, or Settings › Appearance ›
  Change automatically move through them. Bundled photos and their licences: `CREDITS.md`.

## What a theme changes

The shell (menu bar, Dock, Spotlight, Control Center, notifications) and Apex's own apps change live.
Hyprland window borders, gaps, rounding and blur change too. So does the terminal (Ptyxis, or kitty), along with the coding
agents running in it. GTK apps change when you next open them. Neovim also follows the theme (`~/.config/apex/theme/nvim.lua`).
btop picks it up the next time it starts. So do VS Code and Zed when they are installed from the App Store.

Each app is left alone if you chose a colour scheme for it yourself: a `colorscheme` in your Neovim config,
a btop theme, a VS Code colour theme, or a Zed `"theme"` setting.

Installing from a repository copies only `theme.json` and the pictures, so nothing in a theme can run code.
