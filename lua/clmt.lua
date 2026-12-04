local M = {}

M.default_opts = {
	-- stylua: ignore
	autocomplete_commands = {
		"e", "edit",
		"b", "buffer",
		"bd", "bdelete",
		"cd", "lcd", "tcd",
	},
}

local completing = false
local saved = {
	stl = nil,
	wim = nil,
	wop = nil,
}

local function update_stl()
	vim.go.statusline = (
		vim.o.ignorecase and "  ignorecase" or "NoIgnoreCase"
	) .. " (ctrl-x to toggle)"
end

local function should_autocomplete_cmd()
	if vim.fn.getcmdtype() ~= ":" then
		return false
	end
	local cmd = vim.fn.getcmdline():match("^(%a+)%s")
	return vim.tbl_contains(M.opts.autocomplete_commands, cmd)
end

function M.setup(opts)
	M.opts = vim.tbl_deep_extend("force", M.default_opts, opts or {})

	local augroup = vim.api.nvim_create_augroup("clmt", { clear = true })

	-- :help cmdline-autocompletion
	vim.api.nvim_create_autocmd({ "CmdlineChanged" }, {
		group = augroup,
		pattern = { ":" },
		callback = function()
			if should_autocomplete_cmd() and not completing then
				completing = true
				saved.wim = vim.o.wildmode
				saved.wop = vim.o.wildoptions
				vim.o.wildmode = "noselect:lastused,full"
				vim.o.wildoptions = "pum"
			end

			if completing then
				vim.fn.wildtrigger()
			end
		end,
	})

	-- restore wild opts after completing
	vim.api.nvim_create_autocmd("CmdlineLeave", {
		group = augroup,
		pattern = ":",
		callback = function()
			if not completing then
				return
			end
			completing = false
			vim.o.wildmode = saved.wim
			vim.o.wildoptions = saved.wop
			saved.wim = nil
			saved.wop = nil
		end,
	})

	-- set the statusline
	vim.api.nvim_create_autocmd({ "CmdlineEnter" }, {
		group = augroup,
		pattern = { "/", "\\?" },
		callback = function()
			saved.stl = vim.go.statusline
			update_stl()
			vim.keymap.set("c", "<C-x>", function()
				vim.o.ignorecase = not vim.o.ignorecase
				update_stl()
				vim.cmd("redraw")
			end)
		end,
	})

	-- restore the statusline
	vim.api.nvim_create_autocmd({ "CmdlineLeave" }, {
		group = augroup,
		pattern = { "/", "\\?" },
		callback = function()
			vim.go.statusline = saved.stl
			pcall(vim.keymap.del, "c", "<C-x>")
		end,
	})

	-- easier to type / than ctrl-d
	vim.keymap.set("c", "/", function()
		return (
			    vim.fn.getcmdline():sub(-1) == "/"
			    and vim.tbl_contains({
				    "file",
				    "file_in_path",
				    "dir",
				    "dir_in_path",
			    }, vim.fn.getcmdcompltype())
		    )
		    and "<C-d>"
		    or "/"
	end, { expr = true })

	-- disable ctrl-d for commands that we're autocompleting
	vim.keymap.set("c", "<C-d>", function()
		return should_autocomplete_cmd() and "" or "<C-d>"
	end, { expr = true })
end

return M
