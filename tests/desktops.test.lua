-- Desktops in opal.lua: full-screen windows stay on their desktop, desktops are removed without closing
-- anything, ⌃1…⌃9 count by position. Runs opal.lua against a fake Hyprland that keeps
-- windows and desktops in memory and fires window.fullscreen / window.close like the real one.
-- Run: lua5.4 tests/desktops.test.lua
local ROOT = arg[0]:match("^(.*)/tests/") or "."
local SHARE = ROOT .. "/config/includes.chroot/usr/share/opal"

-- /usr/share/opal/... reads come from the repository
local real_dofile, real_open = dofile, io.open
local function here(p) return (p:gsub("^/usr/share/opal", SHARE)) end
dofile = function(p) return real_dofile(here(p)) end
io.open = function(p, m) return real_open(here(p), m) end

-- ------------------------------------------------------------------ fake Hyprland
local W, active, handlers = {}, 1, {}           -- W: address -> { class, ws = id, fullscreen = 0..3 }

local function count(id)
	local n = 0
	for _, w in pairs(W) do if w.ws == id then n = n + 1 end end
	return n
end
local function ws_obj(id) return { id = id, special = type(id) ~= "number", windows = count(id) } end
local function win_obj(a)
	local w = W[a]
	return w and { address = a, class = w.class, fullscreen = w.fullscreen, floating = true, workspace = ws_obj(w.ws) }
end
local function fire(name, ...) for _, f in ipairs(handlers[name] or {}) do f(...) end end
local function addr_of(s) return (s:gsub("^address:", ""):gsub("^0x", "")) end   -- sel() adds 0x
local function num(x) return tonumber(x) or x end

local dispatchers = {}
function dispatchers.focus(a)
	if a.workspace then active = num(a.workspace) end
end
dispatchers["window.move"] = function(a)
	local w = W[addr_of(a.window)]
	w.ws = num(a.workspace)                      -- like Hyprland: a full-screen window stays full screen
	if a.follow ~= false then active = w.ws end
end
dispatchers["window.fullscreen"] = function(a)
	local addr = addr_of(a.window)
	local w = W[addr]
	local on = a.action == "set" or (a.action == "toggle" and w.fullscreen < 2)
	if (w.fullscreen >= 2) == on then return end
	w.fullscreen = on and 2 or 0
	fire("window.fullscreen", win_obj(addr))
end

-- hl.dsp.window.move{...} -> { path = "window.move", args }, hl.dispatch runs it.
local function dsp(path)
	return setmetatable({}, {
		__index = function(_, k) return dsp(path and path .. "." .. k or k) end,
		__call = function(_, args) return { path = path, args = args or {} } end,
	})
end
-- Anything else (hl.config, hl.bind, rules, gestures…) accepts anything and returns an object of no-ops.
local function noop()
	return setmetatable({}, { __index = function() return noop() end, __call = function() return noop() end })
end

hl = setmetatable({
	dsp = dsp(nil),
	dispatch = function(d) assert(dispatchers[d.path], "unexpected dispatcher " .. tostring(d.path))(d.args) end,
	on = function(name, f) handlers[name] = handlers[name] or {}; table.insert(handlers[name], f) end,
	get_workspaces = function()
		local ids, out = { [active] = true }, {}
		for _, w in pairs(W) do ids[w.ws] = true end
		for id in pairs(ids) do out[#out + 1] = ws_obj(id) end
		return out
	end,
	get_workspace_windows = function(id)
		local out = {}
		for a, w in pairs(W) do if w.ws == id then out[#out + 1] = win_obj(a) end end
		table.sort(out, function(x, y) return x.address < y.address end)
		return out
	end,
	get_active_workspace = function() return ws_obj(active) end,
	get_window = function(s) return win_obj(addr_of(type(s) == "table" and s.address or s)) end,
	exec_cmd = function() end,
}, { __index = function() return noop() end })

dofile("/usr/share/opal/hypr/opal.lua")

-- ------------------------------------------------------------------ helpers
local function setup(layout, at)               -- layout: { addr = desktop }
	W = {}
	for a, id in pairs(layout) do W[a] = { class = a, ws = id, fullscreen = 0 } end
	active = at or 1
	opal.tiled = {}
end
local function where(a) return W[a].ws end
local function full(a, on) hl.dispatch(hl.dsp.window.fullscreen({ window = "address:" .. a, mode = "fullscreen", action = on and "set" or "unset" })) end
local function desktops()
	local ids = {}
	for _, ws in ipairs(hl.get_workspaces()) do if type(ws.id) == "number" and (ws.windows > 0 or ws.id == active) then ids[#ids + 1] = ws.id end end
	table.sort(ids)
	return table.concat(ids, ",")
end
local function eq(a, b, what) assert(a == b, what .. ": expected " .. tostring(b) .. ", got " .. tostring(a)) end

-- ------------------------------------------------------------------ full screen stays on its desktop
setup({ editor = 1, browser = 1, music = 2 }, 1)
full("browser", true)
eq(where("browser"), 1, "full screen: same desktop")
eq(where("music"), 2, "other desktops don't move")
eq(active, 1, "you stay where you were")
eq(W.browser.fullscreen, 2, "full screen")
full("browser", false)
eq(where("browser"), 1, "leaving full screen: still there")
eq(desktops(), "1,2", "no desktop added or removed")

-- ⌃1…⌃9 count by position: a gap left by a removed desktop doesn't show.
setup({ a = 1, b = 3 }, 1)
eq(opal.desktop_at(2), 3, "⌃2 goes to the second desktop, whatever its number")
eq(opal.desktop_at(3), 4, "⌃3 past the last one makes a new desktop after it")
opal.go_desktop(2)
eq(active, 3, "go_desktop (⌃2, \"desktop 2\" by voice) goes to the second desktop")

-- ------------------------------------------------------------------ removing a desktop
-- Its windows go to the desktop before it (after it, for the first), out of full screen; you follow if you were on it.
setup({ a = 1, b = 2, c = 2, d = 3 }, 2)
W.c.fullscreen = 2
opal.remove_desktop(2)
eq(where("b") .. where("c"), "11", "windows moved to the desktop before")
eq(W.c.fullscreen, 0, "out of full screen")
eq(active, 1, "you follow them")
eq(desktops(), "1,3", "desktop removed")

setup({ a = 1, b = 3 }, 3)
opal.remove_desktop(1)
eq(where("a"), 3, "the first desktop's windows go to the next one")
eq(active, 3, "you stay where you were")

setup({ a = 1 }, 1)
opal.remove_desktop(1)
eq(where("a"), 1, "the last desktop can't be removed")

-- New desktop: after the last one.
setup({ a = 1, b = 4 }, 1)
opal.new_desktop()
eq(active, 5, "new desktop after the last")

print("desktops.test.lua: all checks passed")
