-- require every .lua file in the caller's folder and subfolders
local function require_all(caller_module)
	local caller_path = debug.getinfo(2, "S").source:sub(2)

	local dir = caller_path:match("(.*)/")

	-- works for both "keymaps.default" and "keymaps/default"
	local prefix = caller_module:match("(.*)[./]")

	-- -L because home-manager puts the config behind store symlinks
	local list = io.popen('find -L "' .. dir .. '" -name "*.lua"')

	for path in list:lines() do
		if path ~= caller_path then
			local relative = path:sub(#dir + 2):gsub("%.lua$", ""):gsub("/", ".")

			require(prefix .. "." .. relative)
		end
	end

	list:close()
end

return require_all
