-- Apex desktop defaults for Hyprland 0.55 (Lua config).
-- Loaded by ~/.config/hypr/hyprland.lua; whatever that file sets afterwards wins.
--
-- Window model: windows float like macOS. "Tile This Desktop" (Ctrl+Cmd+T, the
-- Window menu, or Control Center) switches one desktop to tiling.
-- Keys: Super acts as Cmd. Cmd+letter is sent to apps as Ctrl+letter (Ctrl+Shift
-- in terminals), so Cmd+C/V/Z/S/T/W behave as on a Mac. See shortcuts.txt.

local SHARE = "/usr/share/apex"
local IPC = "qs ipc -p " .. SHARE .. "/shell call "
local TERMINAL = "apex-terminal"     -- Ptyxis (or kitty, see apex-terminal)
local FILES = "nautilus --new-window"
local LOCK = "pidof hyprlock || hyprlock -c " .. SHARE .. "/hypr/hyprlock.conf"

-- Current theme's window style (~/.config/apex/theme.lua, written by apex-theme; Apex Dark until then).
local look = { radius = 14, gapsIn = 4, gapsOut = 8, border = 1, blur = true, shadow = true,
               activeBorder = "rgba(0a84ff80)", inactiveBorder = "rgba(ffffff12)" }
do
	local ok, t = pcall(dofile, (os.getenv("HOME") or "") .. "/.config/apex/theme.lua")
	if ok and type(t) == "table" then for k, v in pairs(t) do look[k] = v end end
end

-- Must match Theme.qml (top bar height, dock reserve) for half-screen snapping.
-- ponytail: hard-coded; read Hyprland's reserved area once the Lua API exposes it.
local BAR, DOCK, GAP = 30, 76, look.gapsOut

apex = apex or {}
apex.tiled = apex.tiled or {}

local function sel(w)
	local a = w.address or ""
	if not a:find("^0x") then a = "0x" .. a end
	return "address:" .. a
end

local function readable(path)
	local f = io.open(path)
	if f then f:close() return true end
	return false
end

-- Choices from Setup Assistant / System Settings (~/.config/apex/settings.lua): windows, cmdKey, naturalScroll…
local prefs = {}
do
	local ok, p = pcall(dofile, (os.getenv("HOME") or "") .. "/.config/apex/settings.lua")
	if ok and type(p) == "table" then prefs = p end
end
-- Default for every desktop; apex.tiled[id] (true/false) records desktops toggled with Tile This Desktop.
local tileDefault = prefs.windows == "tiling"

------------------------------------------------------------------- monitors, env
hl.monitor(dofile(SHARE .. "/hypr/display.lua"))
-- Displays arranged in System Settings (settings.json "monitors"): one rule per output.
if type(prefs.monitors) == "table" then
	for _, m in ipairs(prefs.monitors) do
		if type(m) == "table" and type(m.output) == "string" then
			if m.disabled then
				hl.monitor({ output = m.output, disabled = true })
			else
				hl.monitor({ output = m.output, mode = m.mode or "preferred", position = m.position or "auto",
				             scale = m.scale or "auto", transform = m.transform or 0, mirror = m.mirror })
			end
		end
	end
end

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", tostring(math.floor(tonumber(prefs.cursorSize) or 24)))   -- Accessibility > Pointer size
hl.env("QS_ICON_THEME", "Papirus-Dark")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
-- Flatpak apps (App Store) in launchers and the Dock.
hl.env("XDG_DATA_DIRS", (os.getenv("HOME") or "") .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share")
if readable("/proc/driver/nvidia/version") then
	hl.env("LIBVA_DRIVER_NAME", "nvidia")
	hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
	hl.env("NVD_BACKEND", "direct")
end

------------------------------------------------------------------- look and feel
local kb = dofile(SHARE .. "/hypr/keyboard.lua")
if prefs.cmdKey == "alt" then               -- ⌘ next to the space bar, like a Mac keyboard
	kb.options = (kb.options ~= "" and kb.options .. "," or "") .. "altwin:swap_alt_win"
end

hl.config({
	general = {
		gaps_in = look.gapsIn,
		gaps_out = look.gapsOut,
		border_size = look.border,
		col = { active_border = look.activeBorder, inactive_border = look.inactiveBorder },
		layout = "dwindle",
		resize_on_border = true,
		extend_border_grab_area = 12,
		hover_icon_on_border = true,
		snap = { enabled = true, window_gap = GAP, monitor_gap = GAP, respect_gaps = true },
	},
	decoration = {
		rounding = look.radius,
		rounding_power = 2.4,
		-- Plain dark shadows, a little deeper under the focused window (no coloured glow).
		shadow = { enabled = look.shadow, range = 24, render_power = 3, offset = "0 6", color = "rgba(00000066)", color_inactive = "rgba(00000040)" },
		-- 2 passes: nearly identical look to 3 at ~2/3 the GPU cost (blur is the priciest effect).
		blur = { enabled = look.blur, size = 9, passes = 2, vibrancy = 0.25, noise = 0.015, new_optimizations = true, popups = true },
	},
	animations = { enabled = prefs.reduceMotion ~= true },   -- Accessibility > Reduce motion
	input = {
		kb_layout = kb.layout,
		kb_variant = kb.variant,
		kb_options = kb.options,
		follow_mouse = 2, -- click to focus, scroll goes to the window under the pointer
		accel_profile = "adaptive",
		sensitivity = tonumber(prefs.pointerSpeed) or 0,
		repeat_delay = tonumber(prefs.repeatDelay) or 300,
		repeat_rate = tonumber(prefs.repeatRate) or 40,
		touchpad = { natural_scroll = prefs.naturalScroll ~= false, tap_to_click = prefs.tapToClick ~= false, clickfinger_behavior = true, disable_while_typing = true, scroll_factor = 0.6 },
	},
	gestures = { workspace_swipe_cancel_ratio = 0.2, workspace_swipe_min_speed_to_force = 20 },
	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		background_color = "rgb(000000)",
		vrr = 2, -- variable refresh rate for fullscreen apps and games
		focus_on_activate = true,
		middle_click_paste = false,
		mouse_move_enables_dpms = true,
		key_press_enables_dpms = true,
		animate_manual_resizes = false,
	},
	-- Accessibility > Zoom: settings.json "zoom" (1 = off) magnifies around the pointer.
	cursor = { hide_on_key_press = true, zoom_factor = math.max(1, tonumber(prefs.zoom) or 1) },
	render = { direct_scanout = 2 }, -- fullscreen games skip compositing
	xwayland = { force_zero_scaling = true },
	ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- Motion: quick ease-out curves and a firm spring, close to macOS timing.
hl.curve("apexOut", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })
hl.curve("apexIn", { type = "bezier", points = { { 0.55, 0 }, { 1, 0.45 } } })
hl.curve("apexSpring", { type = "spring", mass = 1, stiffness = 170, dampening = 24 })

hl.animation({ leaf = "global", enabled = true, speed = 4, bezier = "apexOut" })
hl.animation({ leaf = "windows", enabled = true, speed = 4, spring = "apexSpring" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "apexOut", style = "popin 92%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "apexIn", style = "popin 92%" })
hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "apexOut" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.5, bezier = "apexOut" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.2, bezier = "apexOut", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.6, bezier = "apexIn", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, bezier = "apexOut", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "apexOut", style = "slidevert" })

------------------------------------------------------------------- window rules
-- Order matters: later rules win.
hl.window_rule({ name = "apex-float", match = { class = ".*" }, float = true, center = true, enabled = not tileDefault })

-- A desktop toggled away from the default gets its own rule, made the first time it is toggled
-- (any desktop number). Rules apply in creation order, so dialogs/PiP are re-added after each one.
-- ponytail: each newly toggled desktop adds 3 rules until the next reload; fine for dozens of desktops.
local function float_overrides()
	hl.window_rule({ match = { modal = true }, float = true, center = true })
	hl.window_rule({ match = { title = "^Picture.in.[Pp]icture$" }, float = true, pin = true })
end
local wsRules = {}
local function ws_rule(id)
	wsRules[id] = wsRules[id] or hl.window_rule({ name = "apex-ws-" .. id, match = { workspace = tostring(id) }, float = not tileDefault })
	return wsRules[id]
end
for id, on in pairs(apex.tiled) do                -- survive `hyprctl reload`
	if on ~= tileDefault then ws_rule(id) end
end
float_overrides()
hl.window_rule({ name = "apex-games", match = { class = "^(steam_app_.*|gamescope)$" }, content = "game", idle_inhibit = "always" })
hl.window_rule({ name = "apex-video", match = { fullscreen = true }, idle_inhibit = "fullscreen" })
hl.window_rule({
	name = "apex-xwayland-drag",
	match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	no_focus = true,
})

-- Shell surfaces (Quickshell namespaces) get the frosted-glass blur.
hl.layer_rule({ name = "apex-glass", match = { namespace = "^apex-(bar|dock|panel|spotlight|mission|launchpad|widgets|notify|osd|polkit)$" }, blur = true, blur_popups = true, ignore_alpha = 0.05, enabled = look.blur })
hl.layer_rule({ name = "apex-wallpaper", match = { namespace = "^apex-wallpaper$" }, no_anim = true })
hl.layer_rule({ name = "apex-slurp", match = { namespace = "^selection$" }, no_anim = true })
hl.layer_rule({ name = "apex-corner", match = { namespace = "^apex-corner$" }, no_anim = true })

------------------------------------------------------------------- Apex actions
-- Callable from the shell with: hyprctl eval 'apex.snap("left")'

function apex.toggle_tiling()
	local ws = hl.get_active_workspace()
	if not ws or ws.id < 1 then return end
	local on = not apex.is_tiled()
	apex.tiled[ws.id] = on
	if wsRules[ws.id] then
		wsRules[ws.id]:set_enabled(on ~= tileDefault)
	elseif on ~= tileDefault then
		ws_rule(ws.id)
		float_overrides()
	end
	for _, w in ipairs(hl.get_workspace_windows(ws.id)) do
		if w.floating == on then
			hl.dispatch(hl.dsp.window.float({ window = sel(w), action = "toggle" }))
		end
	end
	hl.exec_cmd(IPC .. "osd tiling " .. (on and "on" or "off"))
end

function apex.is_tiled()
	local ws = hl.get_active_workspace()
	if not ws then return false end
	local t = apex.tiled[ws.id]
	if t == nil then return tileDefault end
	return t
end

-- Floating windows: left/right half, centred. Tiled desktops: move in the layout.
function apex.snap(where)
	local w = hl.get_active_window()
	if not w then return end
	if not w.floating then
		local dir = ({ left = "left", right = "right", up = "up", down = "down" })[where]
		if dir then hl.dispatch(hl.dsp.window.move({ direction = dir })) end
		return
	end
	if where == "up" then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
		return
	end
	local m = w.monitor or hl.get_active_monitor()
	local s = m.scale > 0 and m.scale or 1
	local mw, mh = m.width / s, m.height / s
	local top, h = m.y + BAR + GAP, mh - BAR - DOCK - 2 * GAP
	local left, full = m.x + GAP, mw - 2 * GAP
	local half, hh = (full - GAP) / 2, (h - GAP) / 2
	local third = (full - 2 * GAP) / 3
	local r = ({
		left = { left, top, half, h },
		right = { left + half + GAP, top, half, h },
		fill = { left, top, full, h },
		-- quarters (⌥⌘U/I/J/K) and thirds (⌥⌘D/F/G, two thirds ⌥⌘E/T), like Rectangle on a Mac
		tl = { left, top, half, hh },
		tr = { left + half + GAP, top, half, hh },
		bl = { left, top + hh + GAP, half, hh },
		br = { left + half + GAP, top + hh + GAP, half, hh },
		l3 = { left, top, third, h },
		c3 = { left + third + GAP, top, third, h },
		r3 = { left + 2 * (third + GAP), top, third, h },
		l23 = { left, top, 2 * third + GAP, h },
		r23 = { left + third + GAP, top, 2 * third + GAP, h },
	})[where] or { m.x + mw * 0.15, m.y + mh * 0.12, mw * 0.7, mh * 0.72 } -- "down": centred, comfortable size
	if w.fullscreen ~= 0 then hl.dispatch(hl.dsp.window.fullscreen({ window = sel(w), mode = "maximized", action = "unset" })) end
	hl.dispatch(hl.dsp.window.resize({ window = sel(w), x = math.floor(r[3]), y = math.floor(r[4]) }))
	hl.dispatch(hl.dsp.window.move({ window = sel(w), x = math.floor(r[1]), y = math.floor(r[2]) }))
end

-- Whatever activates a floating window (Dock, Cmd+Tab, Mission Control, a notification) also brings
-- it to the front, as on macOS. Hyprland only raises it on a click.
hl.on("window.active", function(w)
	if w and w.floating then hl.dispatch(hl.dsp.window.bring_to_top()) end
end)

-- Called by Apex's Hyprland patch when a window move ends (title-bar drag or Cmd+drag): dropped
-- with the pointer on the left/right screen edge it fills that half (near a corner: that quarter),
-- on the top edge it maximizes.
function apex.drag_end()
	local w = hl.get_active_window()
	local c = hl.get_cursor_pos()
	local m = hl.get_monitor_at_cursor()
	if not (w and w.floating and c and m) then return end
	local s = m.scale > 0 and m.scale or 1
	local x, y, mh = c.x - m.x, c.y - m.y, m.height / s
	local v = y < mh * 0.2 and "t" or y > mh * 0.8 and "b" or nil
	if x <= 2 then apex.snap(v and v .. "l" or "left")
	elseif x >= m.width / s - 3 then apex.snap(v and v .. "r" or "right")
	elseif y <= 2 then apex.snap("up")
	end
end

function apex.minimize(addr)
	local w = addr and hl.get_window(sel({ address = addr })) or hl.get_active_window()
	if w then hl.dispatch(hl.dsp.window.move({ window = sel(w), workspace = "special:minimized", follow = false })) end
end

-- Cmd+H: minimize every window of the focused app.
function apex.hide_app()
	local a = hl.get_active_window()
	if not a then return end
	for _, w in ipairs(hl.get_windows()) do
		if w.class == a.class and w.workspace and not w.workspace.special then
			hl.dispatch(hl.dsp.window.move({ window = sel(w), workspace = "special:minimized", follow = false }))
		end
	end
end

function apex.restore(addr)
	local w = hl.get_window(sel({ address = addr }))
	local ws = hl.get_active_workspace()
	if not w or not ws then return end
	hl.dispatch(hl.dsp.window.move({ window = sel(w), workspace = tostring(ws.id) }))
	hl.dispatch(hl.dsp.focus({ window = sel(w) }))
end

-- Cmd+Q: close every window of the focused app.
function apex.quit_app(class)
	if not class then
		local a = hl.get_active_window()
		if not a then return end
		class = a.class
	end
	for _, w in ipairs(hl.get_windows()) do
		if w.class == class then hl.dispatch(hl.dsp.window.close({ window = sel(w) })) end
	end
end

-- Cmd+`: next window of the same app.
function apex.cycle_app()
	local a = hl.get_active_window()
	if not a then return end
	local same = {}
	for _, w in ipairs(hl.get_windows()) do
		if w.class == a.class and w.workspace and not w.workspace.special then same[#same + 1] = w end
	end
	table.sort(same, function(x, y) return x.stable_id < y.stable_id end)
	for i, w in ipairs(same) do
		if w.address == a.address then
			local n = same[i % #same + 1]
			hl.dispatch(hl.dsp.focus({ window = sel(n) }))
			hl.dispatch(hl.dsp.window.alter_zorder({ window = sel(n), mode = "top" }))
			return
		end
	end
end

-- Hot corner "Show Desktop": move this desktop's windows aside (to special:desktop); again brings them back.
function apex.show_desktop()
	local ws = hl.get_active_workspace()
	if not ws or ws.id < 1 then return end
	apex.hidden = apex.hidden or {}
	local wins = hl.get_workspace_windows(ws.id)
	if #wins > 0 then
		apex.hidden[ws.id] = {}
		for _, w in ipairs(wins) do
			table.insert(apex.hidden[ws.id], w.address)
			hl.dispatch(hl.dsp.window.move({ window = sel(w), workspace = "special:desktop", follow = false }))
		end
	else
		for _, a in ipairs(apex.hidden[ws.id] or {}) do
			local w = hl.get_window(sel({ address = a }))
			if w then hl.dispatch(hl.dsp.window.move({ window = sel(w), workspace = tostring(ws.id), follow = false })) end
		end
		apex.hidden[ws.id] = nil
	end
end

-- Cmd+Tab app switcher (Switcher.qml). While it's open, Q/H/arrows/Esc act on it; releasing Cmd switches.
apex.switching = false
local function switcher(cmd)
	if cmd == "next" or cmd == "prev" then apex.switching = true end
	if cmd == "commit" or cmd == "cancel" then
		if not apex.switching then return end
		apex.switching = false
	end
	hl.exec_cmd(IPC .. "switcher " .. cmd)
end
apex.switcher = switcher
local function or_switcher(cmd, fn) return function() if apex.switching then switcher(cmd) else fn() end end end

-- Cmd shortcuts: send Ctrl+key to the app (Ctrl+Shift+key in terminals).
local TERMINALS = { kitty = true, foot = true, Alacritty = true, ["com.mitchellh.ghostty"] = true, ["org.gnome.Console"] = true, ["org.gnome.Ptyxis"] = true }
local TERMINAL_KEYS = { C = true, V = true, T = true, W = true, N = true, F = true }
local TABBED = { ["firefox-esr"] = true, firefox = true, chromium = true, ["google-chrome"] = true, ["org.gnome.Nautilus"] = true, ["org.gnome.TextEditor"] = true, code = true, kitty = true, ["org.gnome.Ptyxis"] = true }

function apex.cmd(key, shift)
	local w = hl.get_active_window()
	if not w then return end
	local mods = shift and "CTRL SHIFT" or "CTRL"
	if TERMINALS[w.class] and TERMINAL_KEYS[key] then mods = "CTRL SHIFT" end
	hl.dispatch(hl.dsp.send_shortcut({ window = sel(w), mods = mods, key = key }))
end

-- Send a fixed key combo to the focused app (text navigation, back/forward).
function apex.key(mods, key)
	local w = hl.get_active_window()
	if w then hl.dispatch(hl.dsp.send_shortcut({ window = sel(w), mods = mods, key = key })) end
end

-- Cmd+W: close the tab in tabbed apps, otherwise the window.
function apex.close()
	local w = hl.get_active_window()
	if not w then return end
	if TABBED[w.class] then apex.cmd("W") else hl.dispatch(hl.dsp.window.close({ window = sel(w) })) end
end

------------------------------------------------------------------- key bindings
local CMD = "SUPER"
local function bind(keys, fn, opts) hl.bind(keys, fn, opts) end

-- Cmd+letter -> app shortcut.
for _, k in ipairs({ "A", "B", "C", "D", "E", "F", "G", "I", "K", "L", "N", "O", "P", "R", "S", "T", "U", "V", "X", "Y", "Z" }) do
	bind(CMD .. " + " .. k, function() apex.cmd(k) end)
	bind(CMD .. " + SHIFT + " .. k, function() apex.cmd(k, true) end)
end
for i = 1, 9 do bind(CMD .. " + " .. i, function() apex.cmd(tostring(i)) end) end -- Cmd+1..9: tabs
bind(CMD .. " + equal", function() apex.cmd("equal") end)
bind(CMD .. " + minus", function() apex.cmd("minus") end)
bind(CMD .. " + 0", function() apex.cmd("0") end)
bind(CMD .. " + bracketleft", function() apex.key("ALT", "Left") end) -- back
bind(CMD .. " + bracketright", function() apex.key("ALT", "Right") end) -- forward

-- Mac text navigation.
bind(CMD .. " + Left", or_switcher("prev", function() apex.key("", "Home") end))
bind(CMD .. " + Right", or_switcher("next", function() apex.key("", "End") end))
bind(CMD .. " + Up", function() apex.key("CTRL", "Home") end)
bind(CMD .. " + Down", function() apex.key("CTRL", "End") end)
bind(CMD .. " + SHIFT + Left", function() apex.key("SHIFT", "Home") end)
bind(CMD .. " + SHIFT + Right", function() apex.key("SHIFT", "End") end)
bind(CMD .. " + BackSpace", function() apex.key("SHIFT", "Home") apex.key("", "BackSpace") end)
bind("ALT + Left", function() apex.key("CTRL", "Left") end, { repeating = true })
bind("ALT + Right", function() apex.key("CTRL", "Right") end, { repeating = true })
bind("ALT + SHIFT + Left", function() apex.key("CTRL SHIFT", "Left") end, { repeating = true })
bind("ALT + SHIFT + Right", function() apex.key("CTRL SHIFT", "Right") end, { repeating = true })
bind("ALT + BackSpace", function() apex.key("CTRL", "BackSpace") end, { repeating = true })

-- Apps and windows.
bind(CMD .. " + Q", or_switcher("quit", function() apex.quit_app() end))
bind(CMD .. " + W", function() apex.close() end)
bind(CMD .. " + M", function() apex.minimize() end)
bind(CMD .. " + H", or_switcher("hide", function() apex.hide_app() end))
bind(CMD .. " + Tab", function() switcher("next") end, { repeating = true })
bind(CMD .. " + SHIFT + Tab", function() switcher("prev") end, { repeating = true })
bind(CMD .. " + Escape", function() switcher("cancel") end)
-- transparent: Hyprland otherwise skips a release bind when another key (Tab) was pressed meanwhile.
bind(CMD .. " + Super_L", function() switcher("commit") end, { release = true, transparent = true })
bind(CMD .. " + Super_R", function() switcher("commit") end, { release = true, transparent = true })
bind(CMD .. " + grave", function() apex.cycle_app() end)
bind(CMD .. " + CTRL + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind(CMD .. " + CTRL + T", function() apex.toggle_tiling() end)
bind(CMD .. " + ALT + Escape", hl.dsp.window.kill())
bind(CMD .. " + Return", hl.dsp.exec_cmd(TERMINAL))
bind(CMD .. " + ALT + Space", hl.dsp.exec_cmd(FILES))

-- Window snapping (floating) / moving (tiled), and focus in tiled desktops.
bind(CMD .. " + ALT + Left", function() apex.snap("left") end)
bind(CMD .. " + ALT + Right", function() apex.snap("right") end)
bind(CMD .. " + ALT + Up", function() apex.snap("up") end)
bind(CMD .. " + ALT + Down", function() apex.snap("down") end)
-- Window layouts: quarters ⌥⌘U/I/J/K, thirds ⌥⌘D/F/G, two thirds ⌥⌘E/T, fill the screen ⌥⌘Return.
for k, where in pairs({ U = "tl", I = "tr", J = "bl", K = "br", D = "l3", F = "c3", G = "r3", E = "l23", T = "r23", Return = "fill" }) do
	bind(CMD .. " + ALT + " .. k, function() apex.snap(where) end)
end
bind(CMD .. " + ALT + SHIFT + Left", hl.dsp.focus({ direction = "left" }))
bind(CMD .. " + ALT + SHIFT + Right", hl.dsp.focus({ direction = "right" }))
bind(CMD .. " + ALT + SHIFT + Up", hl.dsp.focus({ direction = "up" }))
bind(CMD .. " + ALT + SHIFT + Down", hl.dsp.focus({ direction = "down" }))

-- Shell.
bind(CMD .. " + Space", hl.dsp.exec_cmd(IPC .. "spotlight toggle"))
bind(CMD .. " + CTRL + SHIFT + Space", hl.dsp.exec_cmd(IPC .. "spotlight search theme"))   -- theme picker
bind(CMD .. " + CTRL + ALT + Space", hl.dsp.exec_cmd("apex-theme wallpaper next"))        -- theme's next wallpaper
bind("CTRL + Up", hl.dsp.exec_cmd(IPC .. "mission toggle"))
bind("F3", hl.dsp.exec_cmd(IPC .. "mission toggle"))
bind("XF86LaunchA", hl.dsp.exec_cmd(IPC .. "mission toggle"))
bind("F4", hl.dsp.exec_cmd(IPC .. "launchpad toggle"))
bind("XF86LaunchB", hl.dsp.exec_cmd(IPC .. "launchpad toggle"))
bind(CMD .. " + CTRL + Space", hl.dsp.exec_cmd(IPC .. "spotlight emoji"))       -- emoji & symbols
bind(CMD .. " + ALT + V", hl.dsp.exec_cmd(IPC .. "spotlight clipboard"))        -- clipboard history
bind(CMD .. " + CTRL + C", hl.dsp.exec_cmd("apex-colorpick"))                  -- pick a colour on screen
-- Accessibility > Zoom keyboard shortcuts: ⌥⌘= / ⌥⌘- zoom in and out, ⌥⌘8 turns zoom on or off.
apex.zoomf = nil
function apex.zoom(step)
	local z = apex.zoomf or math.max(1, tonumber(prefs.zoom) or 1)
	if step == 0 then z = z > 1 and 1 or 2 else z = math.min(4, math.max(1, z + step)) end
	apex.zoomf = z
	hl.config({ cursor = { zoom_factor = z } })
end
if prefs.zoomKeys == true then
	bind(CMD .. " + ALT + equal", function() apex.zoom(0.5) end, { repeating = true })
	bind(CMD .. " + ALT + minus", function() apex.zoom(-0.5) end, { repeating = true })
	bind(CMD .. " + ALT + 8", function() apex.zoom(0) end)
end

-- Desktops (Spaces): Ctrl+arrows and Ctrl+number, like macOS.
bind("CTRL + Left", hl.dsp.focus({ workspace = "e-1" }))
bind("CTRL + Right", hl.dsp.focus({ workspace = "e+1" }))
for i = 1, 9 do
	bind("CTRL + " .. i, hl.dsp.focus({ workspace = i }))
	bind("CTRL + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Session.
bind(CMD .. " + CTRL + Q", hl.dsp.exec_cmd(LOCK))
bind(CMD .. " + SHIFT + Q", hl.dsp.exec_cmd(IPC .. "session logout"))

-- Screenshots, saved to ~/Pictures/Screenshots and copied to the clipboard.
bind(CMD .. " + SHIFT + 3", hl.dsp.exec_cmd("apex-screenshot screen"))
bind(CMD .. " + SHIFT + 4", hl.dsp.exec_cmd("apex-screenshot area"))
bind(CMD .. " + SHIFT + 5", hl.dsp.exec_cmd(IPC .. "capture toggle"))   -- screenshot & recording toolbar
bind(CMD .. " + CTRL + Escape", hl.dsp.exec_cmd("apex-record stop"))

-- AI: Ask (about the selected text, if any), ask about a screenshot, dictation, coding agent here.
bind(CMD .. " + SHIFT + Space", hl.dsp.exec_cmd(IPC .. "spotlight ask"))
bind(CMD .. " + SHIFT + 6", hl.dsp.exec_cmd("apex-screenshot ask"))
bind(CMD .. " + CTRL + D", hl.dsp.exec_cmd("apex-dictate"))
bind(CMD .. " + CTRL + V", hl.dsp.exec_cmd("apex-dictate --command"))   -- voice command
bind(CMD .. " + CTRL + A", hl.dsp.exec_cmd("apex-agent --here"))

-- Mouse: Cmd+drag moves, Cmd+right-drag resizes.
bind(CMD .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind(CMD .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Media keys (the shell shows the volume/brightness HUD).
local locked = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), locked)
bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), locked)
bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), locked)
bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked)
bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+ && " .. IPC .. "osd brightness"), locked)
bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%- && " .. IPC .. "osd brightness"), locked)
bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })

-- Trackpad: three fingers sideways switch desktops, up opens Mission Control.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up", action = function() hl.exec_cmd(IPC .. "mission toggle") end })

------------------------------------------------------------------- autostart
hl.on("hyprland.start", function()
	hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
	-- App menus for the menu bar: must be up before apps start, so Qt apps export their menus.
	hl.exec_cmd("apex-appmenu daemon")
	-- Clipboard history (⌥⌘V): text copied from now on, skipping password managers.
	hl.exec_cmd("wl-paste --type text --watch apex-clip store")
	-- Theme colours for GTK, kitty, editors (and the shell/Hyprland files above), before apps start.
	hl.exec_cmd("apex-theme apply")
	-- nice -5 (allowed by /etc/security/limits.d/90-apex.conf): the shell stays smooth under load.
	hl.exec_cmd("nice -n -5 qs -p " .. SHARE .. "/shell")
	hl.exec_cmd("hypridle -c " .. SHARE .. "/hypr/hypridle.conf")
	-- API keys typed in Setup Assistant move into the login keyring (now that it's open).
	hl.exec_cmd("apex-agent import-keys")
	-- Programs that install a login item (/etc/xdg/autostart): KDE Connect, printer status, user dirs.
	hl.exec_cmd("systemctl --user start xdg-desktop-autostart.target")
end)
