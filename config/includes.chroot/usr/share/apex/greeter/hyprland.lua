-- Compositor for the login screen (runs as _greetd under greetd).
local kb = dofile("/usr/share/apex/hypr/keyboard.lua")

hl.monitor({ output = "", mode = dofile("/usr/share/apex/hypr/display.lua").mode, position = "auto", scale = "auto" })
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("QS_ICON_THEME", "Papirus-Dark")

hl.config({
	input = { kb_layout = kb.layout, kb_variant = kb.variant, kb_options = kb.options, touchpad = { tap_to_click = true } },
	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		background_color = "rgb(000000)",
		disable_watchdog_warning = true,
	},
	animations = { enabled = true },
	ecosystem = { no_update_news = true, no_donation_nag = true },
})
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "default", style = "fade" })

-- First boot after installing: the Setup Assistant instead of the login screen.
-- Either quits after starting the user's session; Hyprland then exits so greetd can hand over.
hl.on("hyprland.start", function()
	hl.exec_cmd("if [ -e /var/lib/apex/setup-pending ]; then qs -p /usr/share/apex/installer/setup.qml; " ..
	            "else qs -p /usr/share/apex/greeter; fi; hyprctl dispatch 'hl.dsp.exit()'")
end)
