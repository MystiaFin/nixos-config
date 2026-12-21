-- obsidian: copy embedded image
local function find_image_name(line)
  -- ![[example.png]]
  local obsidian_name = line:match("!%[%[(.-)%]%]")

  if obsidian_name then
    return obsidian_name
  end

  -- ![alt text](example.png)
  local markdown_name = line:match("!%[.-%]%((.-)%)")

  return markdown_name
end

local function press_normal_ctrl_c()
  local key = vim.api.nvim_replace_termcodes("<C-c>", true, false, true)

  -- "n" = skip our own keymaps, otherwise this would call itself forever
  vim.api.nvim_feedkeys(key, "n", false)
end

local function find_image_path(filename)
  local current_file = vim.api.nvim_buf_get_name(0)
  local current_dir = vim.fn.fnamemodify(current_file, ":h")

  local next_to_note = current_dir .. "/attachments/" .. filename

  if vim.fn.filereadable(next_to_note) == 1 then
    return next_to_note
  end

  -- ";" = search upward through parent folders
  local obsidian_dir = vim.fn.finddir(".obsidian", current_dir .. ";")
  local vault_root = vim.fn.fnamemodify(obsidian_dir, ":h")

  return vault_root .. "/attachments/" .. filename
end

local function copy_image()
  local line = vim.api.nvim_get_current_line()
  local filename = find_image_name(line)

  if not filename then
    press_normal_ctrl_c()
    return
  end

  local path = find_image_path(filename)

  vim.cmd('silent !wl-copy --type image/png < "' .. path .. '"')

  vim.notify("Image " .. filename .. " copied")
end

vim.keymap.set("n", "<C-c>", copy_image, { desc = "Copy embedded image" })
