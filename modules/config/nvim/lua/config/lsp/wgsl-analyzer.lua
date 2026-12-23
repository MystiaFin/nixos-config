vim.lsp.config.wgsl_analyzer = {
	cmd = { "wgsl-analyzer" },
	filetypes = { "wgsl" },
	root_markers = { ".git" },
}

vim.api.nvim_create_autocmd("BufWritePre", {
	pattern = "*.wgsl",
	callback = function(args)
		vim.lsp.buf.format({ bufnr = args.buf, name = "wgsl_analyzer" })
	end,
})
