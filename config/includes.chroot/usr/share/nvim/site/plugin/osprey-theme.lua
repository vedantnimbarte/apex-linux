-- Osprey: Neovim follows the desktop theme (System Settings > Appearance) unless your config picks a
-- colorscheme. Colours are written by osprey-theme to ~/.config/osprey/theme/nvim.lua; it sends SIGUSR1
-- to running Neovims when the theme changes.
local path = vim.fn.expand("~/.config/osprey/theme/nvim.lua")

local function apply()
	if vim.g.colors_name and vim.g.colors_name ~= "osprey" then return end
	if vim.fn.filereadable(path) == 1 then pcall(dofile, path) end
end

-- VimEnter runs after your init.lua, so a colorscheme you set there wins.
vim.api.nvim_create_autocmd("VimEnter", { callback = apply })
vim.api.nvim_create_autocmd("Signal", { pattern = "SIGUSR1", callback = function() vim.schedule(apply) end })
