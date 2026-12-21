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
