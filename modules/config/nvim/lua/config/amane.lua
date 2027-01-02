-- the amane colorscheme: config/amane/highlights.lua painted with the palette
-- amane derives from the wallpaper, and repainted when the palette changes

local M = {}

local folder = vim.fn.expand("~/.local/state/amane")
local file = "nvim-palette.lua"

local watcher = nil

-- also read by the amane lualine theme
function M.read()
	local ok, colors = pcall(dofile, folder .. "/" .. file)

	if ok and type(colors) == "table" then
		return colors
	end
end

-- amane writes by renaming a new file over the old one, so the folder is watched
local function watch()
	if watcher then
		return
	end

	watcher = vim.uv.new_fs_event()

	watcher:start(folder, {}, vim.schedule_wrap(function(_, name)
		if name == file and vim.g.colors_name == "amane" then
			M.load()

			-- :colorscheme would announce this itself; lualine redraws its theme on it
			vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "amane" })
		end
	end))
end

function M.load()
	local colors = M.read()

	if not colors then
		vim.notify("amane: no palette yet, turn on the Neovim integration in amane's settings", vim.log.levels.WARN)
		return
	end

	local palette = colors.palette
	palette.added = colors.added

	vim.cmd("highlight clear")
	vim.o.termguicolors = true
	vim.o.background = colors.light and "light" or "dark"

	for group, style in pairs(require("config.amane.highlights")(palette, colors.light)) do
		vim.api.nvim_set_hl(0, group, style)
	end

	-- black, red, green, yellow, blue, magenta, cyan and white, for :terminal
	local terminal = { "overlay0", "red", "green", "yellow", "blue", "pink", "sky", "text" }

	for index, name in ipairs(terminal) do
		vim.g["terminal_color_" .. index - 1] = palette[name]
		vim.g["terminal_color_" .. index + 7] = palette[name]
	end

	-- bright black
	vim.g.terminal_color_8 = palette.overlay1

	-- lualine keeps a loaded theme, so the next redraw has to read it again
	package.loaded["lualine.themes.amane"] = nil

	vim.g.colors_name = "amane"

	watch()
end

return M
