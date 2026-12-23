vim.lsp.config('*', {
	capabilities = require('cmp_nvim_lsp').default_capabilities()
})

vim.diagnostic.config({
	virtual_text = true,
	signs = true,
	underline = true,
	update_in_insert = false,
	severity_sort = true,
	float = {
		border = "rounded",
		source = "always",
		header = "",
		prefix = "",
	},
})

local signs = { Error = "󰅚 ", Warn = "󰀪 ", Hint = "󰌶 ", Info = " " }
for type, icon in pairs(signs) do
	local hl = "DiagnosticSign" .. type
	vim.fn.sign_define(hl, { text = icon, texthl = hl, numhl = hl })
end

vim.lsp.enable({
	"lua_ls",
	"intelephense",
	"html",
	"cssls",
	"tailwindcss",
	"qmlls",
	"dartls",
	"svelte",
	"ts_ls",
	"nil_ls",
	"gopls",
	"rust_analyzer",
	"clangd",
	"wgsl_analyzer",
	"bashls"
})

vim.filetype.add({
	pattern = {
		['.*%.blade%.php'] = 'blade',
	},
})

require("require_all")(...)
