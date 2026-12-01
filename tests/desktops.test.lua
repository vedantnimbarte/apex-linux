-- Desktops in osprey.lua: full-screen windows stay on their desktop, desktops are removed without closing
-- anything, ⌃1…⌃9 count by position, and each screen has its own row. Runs osprey.lua against a fake
-- Hyprland that keeps screens, windows and desktops in memory and fires window.fullscreen like the real one.
-- Run: lua5.4 tests/desktops.test.lua
local ROOT = arg[0]:match("^(.*)/tests/") or "."
local SHARE = ROOT .. "/config/includes.chroot/usr/share/osprey"

-- /usr/share/osprey/... reads come from the repository
local real_dofile, real_open = dofile, io.open
local function here(p) return (p:gsub("^/usr/share/osprey", SHARE)) end
dofile = function(p) return real_dofile(here(p)) end
io.open = function(p, m) return real_open(here(p), m) end

-- ------------------------------------------------------------------ fake Hyprland
-- Screens (monitors) "A" and "B" each show one workspace (M[name].active). A workspace belongs to the screen
-- it was made on (WSM), is made on the focused screen, and goes away once empty and not shown, like Hyprland.
local W, handlers = {}, {}                      -- W: address -> { class, ws = id, fullscreen = 0..3 }
local M, focused, WSM = {}, "A", {}

local function count(id)
	local n = 0
	for _, w in pairs(W) do if w.ws == id then n = n + 1 end end
	return n
end
local function cur() return M[focused].active end
local function exists(id)
	for _, m in pairs(M) do if m.active == id then return true end end
	return count(id) > 0
end
local function claim(id) if type(id) == "number" and not exists(id) then WSM[id] = focused end end
local function mon_obj(name) return name and { name = name, active_workspace = { id = M[name].active } } end
local function ws_obj(id) return { id = id, special = type(id) ~= "number", windows = count(id), monitor = mon_obj(WSM[id]) } end
local function win_obj(a)
	local w = W[a]
	return w and { address = a, class = w.class, fullscreen = w.fullscreen, floating = true, workspace = ws_obj(w.ws), monitor = mon_obj(WSM[w.ws]) }
end
local function fire(name, ...) for _, f in ipairs(handlers[name] or {}) do f(...) end end
local function addr_of(s) return (s:gsub("^address:", ""):gsub("^0x", "")) end   -- sel() adds 0x
local function num(x) return tonumber(x) or x end
local function show(id) focused = WSM[id] or focused; M[focused].active = id end   -- its screen shows it, focused

local dispatchers = {}
function dispatchers.focus(a)
	if a.monitor then focused = assert(M[a.monitor] and a.monitor, "no such screen") end
	if a.workspace then
		local id = num(a.workspace)
		claim(id)
		show(id)
	end
end
dispatchers["window.move"] = function(a)
	local w = W[addr_of(a.window)]
	local id = num(a.workspace)
	claim(id)
	w.ws = id                                    -- like Hyprland: a full-screen window stays full screen
	if a.follow ~= false then show(id) end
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
		local ids, out = {}, {}
		for _, m in pairs(M) do ids[m.active] = true end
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
	get_active_workspace = function() return ws_obj(cur()) end,
	get_active_monitor = function() return mon_obj(focused) end,
	get_window = function(s) return win_obj(addr_of(type(s) == "table" and s.address or s)) end,
	exec_cmd = function() end,
}, { __index = function() return noop() end })

dofile("/usr/share/osprey/hypr/osprey.lua")

-- ------------------------------------------------------------------ helpers
-- layout: { addr = desktop }; screen A shows `at`. b: a second screen { active = id, ids = { its desktops } }.
local function setup(layout, at, b)
	W, WSM, focused = {}, {}, "A"
	M = { A = { active = at or 1 } }
	if b then
		M.B = { active = b.active }
		for _, id in ipairs(b.ids or {}) do WSM[id] = "B" end
		WSM[b.active] = "B"
	end
	for a, id in pairs(layout) do
		W[a] = { class = a, ws = id, fullscreen = 0 }
		WSM[id] = WSM[id] or "A"
	end
	WSM[M.A.active] = WSM[M.A.active] or "A"
	osprey.tiled = {}
end
local function where(a) return W[a].ws end
local function full(a, on) hl.dispatch(hl.dsp.window.fullscreen({ window = "address:" .. a, mode = "fullscreen", action = on and "set" or "unset" })) end
local function desktops(screen)                -- "1,2": a screen's desktops (default: every desktop)
	local ids = {}
	for _, ws in ipairs(hl.get_workspaces()) do
		if type(ws.id) == "number" and (not screen or WSM[ws.id] == screen) then ids[#ids + 1] = ws.id end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end
local function eq(a, b, what) assert(a == b, what .. ": expected " .. tostring(b) .. ", got " .. tostring(a)) end

-- ------------------------------------------------------------------ full screen stays on its desktop
setup({ editor = 1, browser = 1, music = 2 }, 1)
full("browser", true)
eq(where("browser"), 1, "full screen: same desktop")
eq(where("music"), 2, "other desktops don't move")
eq(cur(), 1, "you stay where you were")
eq(W.browser.fullscreen, 2, "full screen")
full("browser", false)
eq(where("browser"), 1, "leaving full screen: still there")
eq(desktops(), "1,2", "no desktop added or removed")

-- ⌃1…⌃9 count by position: a gap left by a removed desktop doesn't show.
setup({ a = 1, b = 3 }, 1)
eq(osprey.desktop_at(2), 3, "⌃2 goes to the second desktop, whatever its number")
eq(osprey.desktop_at(3), 4, "⌃3 past the last one makes a new desktop after it")
osprey.go_desktop(2)
eq(cur(), 3, "go_desktop (⌃2, \"desktop 2\" by voice) goes to the second desktop")

-- ------------------------------------------------------------------ removing a desktop
-- Its windows go to the desktop before it (after it, for the first), out of full screen; you follow if you were on it.
setup({ a = 1, b = 2, c = 2, d = 3 }, 2)
W.c.fullscreen = 2
osprey.remove_desktop(2)
eq(where("b") .. where("c"), "11", "windows moved to the desktop before")
eq(W.c.fullscreen, 0, "out of full screen")
eq(cur(), 1, "you follow them")
eq(desktops(), "1,3", "desktop removed")

setup({ a = 1, b = 3 }, 3)
osprey.remove_desktop(1)
eq(where("a"), 3, "the first desktop's windows go to the next one")
eq(cur(), 3, "you stay where you were")

setup({ a = 1 }, 1)
osprey.remove_desktop(1)
eq(where("a"), 1, "the last desktop can't be removed")

-- New desktop: after the last one.
setup({ a = 1, b = 4 }, 1)
osprey.new_desktop()
eq(cur(), 5, "new desktop after the last")

setup({ a = 1, b = 2 }, 1)
osprey.move_to_new_desktop("b")
eq(where("b"), 3, "Move to New Desktop: after the last")
eq(cur(), 1, "you stay where you were")

-- ------------------------------------------------------------------ two screens, a row each
-- A has desktops 1, 2, 5; B has 3, 4. Each screen counts its own.
local function two() setup({ a = 1, b = 2, e = 5, c = 3, d = 4 }, 1, { active = 3, ids = { 3, 4 } }) end

two()
eq(osprey.desktop_at(2), 2, "A: ⌃2 is its second desktop")
eq(osprey.desktop_at(3), 5, "A: ⌃3 is its third, skipping B's")
eq(osprey.desktop_at(4), 6, "A: past the last, a free id after it")
focused = "B"
eq(osprey.desktop_at(1), 3, "B: ⌃1 is its own first desktop")
eq(osprey.desktop_at(2), 4, "B: ⌃2 is its second")
eq(osprey.desktop_at(3), 6, "B: past the last, skipping A's 5")
osprey.go_desktop(2)
eq(M.B.active .. M.A.active, "41", "go_desktop changes the focused screen only")

two()
focused = "B"
osprey.new_desktop()
eq(M.B.active, 6, "new desktop on B, after its last, with a free id")
eq(desktops("B"), "3,4,6", "it is B's")
eq(M.A.active, 1, "A doesn't change")

two()
osprey.new_desktop("B")                          -- B's Overview or menu bar while A is focused
eq(focused, "B", "the shell's screen gets focus")
eq(desktops("B"), "3,4,6", "new desktop on that screen")
eq(desktops("A"), "1,2,5", "A keeps its row")

two()
focused = "B"
osprey.move_to_new_desktop("d")
eq(where("d"), 6, "Move to New Desktop: a new desktop on the window's screen")
eq(desktops("B"), "3,6", "it is B's (4 went away empty)")

-- Removing: windows go to the previous desktop on the same screen; a screen's last desktop stays.
two()
osprey.remove_desktop(4)
eq(where("d"), 3, "B's desktop 4: windows go to B's 3, not A's 2")
eq(M.A.active .. M.B.active .. focused, "13A", "nothing else moves")
two()
osprey.remove_desktop(5)
eq(where("e"), 2, "A's desktop 5: windows go to A's 2, not B's 4")
two()
W.d = nil
osprey.remove_desktop(3)
eq(desktops("B"), "3", "B's only desktop stays")
eq(where("c"), 3, "and keeps its windows")
two()
M.B.active = 4
osprey.remove_desktop(4)
eq(M.B.active, 3, "B was showing it: B shows the desktop before")
eq(M.A.active, 1, "A doesn't change")

print("desktops.test.lua: all checks passed")
