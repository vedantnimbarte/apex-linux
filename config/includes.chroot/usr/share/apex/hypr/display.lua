-- Default mode for every display (desktop, login screen, installer).
-- Hyper-V marks 1024x768 as preferred whatever the window size, so its VMs start at 1080p instead.
local function first_line(path)
	local f = io.open(path)
	if not f then return "" end
	local s = f:read("l") or ""
	f:close()
	return s
end

local hyperv = first_line("/sys/class/dmi/id/sys_vendor") == "Microsoft Corporation"
	and first_line("/sys/class/dmi/id/product_name") == "Virtual Machine"

return { mode = hyperv and "1920x1080@60" or "highrr" }
