require("tree-sitter-manager").setup({
	ensure_installed = {
		"lua",
		"typescript",
		"javascript",
		"html",
		"css",
		"json",
		"tsx",
		"php",
		"svelte",
		"go",
		"python",
		"markdown",
		"markdown_inline",
		"typst",
		"rust",
		"wgsl"
	},
	border = nil,
	highlight = true,
})

vim.filetype.add({
	pattern = {
		[".*%.blade%.php"] = "blade",
	},
})
