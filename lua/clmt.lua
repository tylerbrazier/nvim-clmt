local M = {}

local state = {
	stl = nil
}

local function update_stl()
	vim.go.statusline = (vim.o.ignorecase
		and '  ignorecase'
		or 'NoIgnoreCase'
	)..' (ctrl-x to toggle)'
end

function M.setup()
	local augroup = vim.api.nvim_create_augroup('clmt', { clear = true })

	-- set the statusline
	vim.api.nvim_create_autocmd({ 'CmdlineEnter' }, {
		group = augroup,
		pattern = { "/", "\\?" },
		callback = function()
			state.stl = vim.go.statusline
			update_stl()
			vim.keymap.set('c', '<C-x>', function()
				vim.o.ignorecase = not vim.o.ignorecase
				update_stl()
				vim.cmd('redraw')
			end)
		end
	})

	-- restore the statusline
	vim.api.nvim_create_autocmd({ 'CmdlineLeave' }, {
		group = augroup,
		pattern = { "/", "\\?" },
		callback = function()
			vim.go.statusline = state.stl
			pcall(vim.keymap.del, 'c', '<C-x>')
		end
	})

	-- easier to type / than ctrl-d
	vim.keymap.set('c', '/', function()
		return (
			vim.fn.getcmdline():sub(-1) == '/'
			and vim.tbl_contains({
				'file', 'file_in_path', 'dir', 'dir_in_path',
			}, vim.fn.getcmdcompltype())
		) and '<C-d>' or '/'
	end, { expr = true })
end

return M
