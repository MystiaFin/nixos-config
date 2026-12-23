vim.lsp.config.intelephense = {
	cmd = { "intelephense", "--stdio" },
	filetypes = { "php", "blade" },
	root_markers = { "composer.json", ".git" },
	settings = {
		intelephense = {
			files = { maxSize = 5000000 },
			environment = { phpVersion = "8.2" },
			completion = {
				insertUseDeclaration = true,
			},
		},
	},
}
