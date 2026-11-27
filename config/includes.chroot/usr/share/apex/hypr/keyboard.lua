-- Keyboard layout chosen in the installer (/etc/default/keyboard), so Hyprland matches it.
local kb = { layout = "us", variant = "", options = "" }
local f = io.open("/etc/default/keyboard")
if f then
	local s = f:read("a")
	f:close()
	kb.layout = s:match('XKBLAYOUT="([^"]*)"') or kb.layout
	kb.variant = s:match('XKBVARIANT="([^"]*)"') or ""
	kb.options = s:match('XKBOPTIONS="([^"]*)"') or ""
end
return kb
