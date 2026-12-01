-- Compositor for the full-screen installer at boot (see osprey-live-session).
local kb = dofile("/usr/share/osprey/hypr/keyboard.lua")

hl.monitor(dofile("/usr/share/osprey/hypr/display.lua"))
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("QS_ICON_THEME", "Papirus-Dark")
hl.env("OSPREY_INSTALLER_SESSION", "1")

hl.config({
	input = { kb_layout = kb.layout, follow_mouse = 1, touchpad = { tap_to_click = true, natural_scroll = true } },
	misc = { force_default_wallpaper = 0, disable_hyprland_logo = true, disable_splash_rendering = true,
	         background_color = "rgb(000000)", disable_watchdog_warning = true },
	animations = { enabled = true },
	ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- The installer's "Try Osprey" exits Hyprland; osprey-live-session then starts the desktop.
hl.on("hyprland.start", function()
	hl.exec_cmd("qs -p /usr/share/osprey/installer; hyprctl dispatch 'hl.dsp.exit()'")
end)
