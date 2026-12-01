-- Default rule for every display (desktop, login screen, installer).
-- Hyper-V marks 1024x768 as preferred whatever the window size, so its VMs start at 1080p instead.
-- Its screen reports no physical size, which Hyprland's "auto" scale reads as high-DPI (2x), so use 1.
local function first_line(path)
	local f = io.open(path)
	if not f then return "" end
	local s = f:read("l") or ""
	f:close()
	return s
end

local hyperv = first_line("/sys/class/dmi/id/sys_vendor") == "Microsoft Corporation"
	and first_line("/sys/class/dmi/id/product_name") == "Virtual Machine"

return { output = "", mode = hyperv and "1920x1080@60" or "highrr", position = "auto", scale = hyperv and 1 or "auto" }
