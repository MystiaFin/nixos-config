-- easy insert with ctrl-t timestamp
local function insert_time()
	local time = os.date("%H:%M")
	local text = "## " .. time

	-- "c" = inside the current line, true = after cursor, true = move cursor past it
	vim.api.nvim_put({ text }, "c", true, true)
end

vim.keymap.set("i", "<C-t>", insert_time, { desc = "Insert current time" })
