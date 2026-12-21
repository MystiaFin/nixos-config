-- obsidian
vim.keymap.set("n", "<leader>b", ":Obsidian backlinks<CR>", { silent = true })


-- must match attachments.folder in config/obsidian.lua
local vault = vim.fn.expand("~/Obsidian/Site of Grace")
local attachments = "assets/tmp"

local function save_clipboard_image(path)
	local command = string.format("wl-paste --no-newline --type image/png > '%s'", path)

	vim.fn.system(command)

	return vim.v.shell_error == 0
end

local function paste_image()
	local folder = vault .. "/" .. attachments

	vim.fn.mkdir(folder, "p")

	-- e.g. 20261221143005.png
	local filename = os.date("%Y%m%d%H%M%S") .. ".png"
	local path = folder .. "/" .. filename

	if not save_clipboard_image(path) then
		vim.notify("Failed to paste. Is wl-paste missing from Neovim's PATH?", vim.log.levels.ERROR)
		return
	end

	local link = string.format("![%s](%s/%s)", filename, attachments, filename)

	vim.api.nvim_put({ link }, "c", true, true)

	vim.notify("Image pasted: " .. filename)
end

vim.keymap.set("n", "<leader>p", paste_image, { desc = "Paste clipboard image" })
