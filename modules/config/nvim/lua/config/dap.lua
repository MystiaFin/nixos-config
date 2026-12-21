local dap = require("dap")
local dapui = require("dapui")

dapui.setup()
require("nvim-dap-virtual-text").setup()

-- codelldb comes from nix (extraPackages), it knows how to print rust types
dap.adapters.codelldb = {
	type = "executable",
	command = "codelldb",
}

-- builds the crate's binaries in debug mode and picks one from target/debug
local function cargo_program()
	local root = vim.fs.root(0, "Cargo.toml") or vim.fn.getcwd()
	vim.notify("cargo build...")
	local out = vim.fn.system({ "cargo", "build", "--manifest-path", root .. "/Cargo.toml", "--message-format=json", "-q" })
	if vim.v.shell_error ~= 0 then
		vim.notify("cargo build failed", vim.log.levels.ERROR)
		return dap.ABORT
	end

	local bins = {}
	for line in out:gmatch("[^\n]+") do
		local ok, msg = pcall(vim.json.decode, line)
		if ok and msg.reason == "compiler-artifact" and msg.executable ~= vim.NIL and msg.executable
			and vim.tbl_contains(msg.target.kind, "bin") then
			table.insert(bins, msg.executable)
		end
	end

	if #bins == 1 then
		return bins[1]
	elseif #bins > 1 then
		return coroutine.create(function(co)
			vim.ui.select(bins, { prompt = "Binary: " }, function(choice)
				coroutine.resume(co, choice or dap.ABORT)
			end)
		end)
	end
	return vim.fn.input("Executable: ", root .. "/target/debug/", "file")
end

dap.configurations.rust = {
	{
		name = "cargo build & debug",
		type = "codelldb",
		request = "launch",
		program = cargo_program,
		cwd = "${workspaceFolder}",
		stopOnEntry = false,
	},
	{
		name = "cargo build & debug (with args)",
		type = "codelldb",
		request = "launch",
		program = cargo_program,
		args = function()
			return vim.split(vim.fn.input("Args: "), " ", { trimempty = true })
		end,
		cwd = "${workspaceFolder}",
	},
	{
		name = "attach to process",
		type = "codelldb",
		request = "attach",
		pid = require("dap.utils").pick_process,
	},
}
-- same adapter works for C/C++
dap.configurations.c = {
	{
		name = "debug executable",
		type = "codelldb",
		request = "launch",
		program = function() return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file") end,
		cwd = "${workspaceFolder}",
	},
}
dap.configurations.cpp = dap.configurations.c

dap.listeners.after.event_initialized.dapui = dapui.open
dap.listeners.before.event_terminated.dapui = dapui.close
dap.listeners.before.event_exited.dapui = dapui.close

vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticOk", linehl = "Visual" })

local map = vim.keymap.set
map("n", "<F5>", dap.continue, { desc = "Debug: start/continue" })
map("n", "<S-F5>", dap.terminate, { desc = "Debug: stop" })
map("n", "<F10>", dap.step_over, { desc = "Debug: step over" })
map("n", "<F11>", dap.step_into, { desc = "Debug: step into" })
map("n", "<F12>", dap.step_out, { desc = "Debug: step out" })
map("n", "<leader>B", dap.toggle_breakpoint, { desc = "Debug: toggle breakpoint" })
map("n", "<leader>C", function()
	dap.set_breakpoint(vim.fn.input("Condition: "))
end, { desc = "Debug: conditional breakpoint" })
map("n", "<leader>R", dap.run_to_cursor, { desc = "Debug: run to cursor" })
map("n", "<leader>U", dapui.toggle, { desc = "Debug: toggle UI" })
map({ "n", "v" }, "<leader>K", dapui.eval, { desc = "Debug: eval expression" })
