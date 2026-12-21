-- Numberings
vim.o.number = true
vim.o.relativenumber = true

-- Text format
vim.o.tabstop = 2

-- General options
vim.o.swapfile = false
vim.o.guicursor = ""
vim.o.ignorecase = true
vim.o.scrolloff = 10

vim.o.winborder = "rounded"

vim.api.nvim_create_user_command("Chat", "AvanteToggle", {})

-- leader d opens the pr diff, or closes it if it's already open
-- open the pr diff, or close it if it's already open
local function toggle_diff()
	local open_view = require("diffview.lib").get_current_view()

	if open_view then
		vim.cmd("DiffviewClose")
	else
		vim.cmd("DiffviewOpen main...HEAD")
	end
end

vim.api.nvim_create_user_command("DiffviewToggle", toggle_diff, {})
vim.keymap.set("n", "<leader>d", toggle_diff)
