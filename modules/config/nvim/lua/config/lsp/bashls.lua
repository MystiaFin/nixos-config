vim.lsp.config.bashls = {
	cmd = { "bash-language-server", "start" },
	filetypes = { "sh", "bash", "zsh" },
	root_markers = { ".git" },
}

vim.api.nvim_create_autocmd("BufWritePre", {
	pattern = { "*.sh", "*.bash" },
	callback = function(args)
		vim.lsp.buf.format({ bufnr = args.buf, name = "bashls" })
	end,
})
