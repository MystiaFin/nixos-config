vim.lsp.config.tailwindcss = {
	cmd = { "tailwindcss-language-server", "--stdio" },
	filetypes = { "html", "css", "blade", "php" },
	root_markers = { "tailwind.config.js", "tailwind.config.ts", ".git" },
	settings = {
		tailwindCSS = {
			experimental = {
				classRegex = {
					"class\\s*=\\s*['\"]([^'\"]*)['\"]",
				},
			},
		},
	},
}
