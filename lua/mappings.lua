require("nvchad.mappings")

local map = vim.keymap.set
-- tolerate NvChad dropping/renaming a default mapping on update
local function nomap(mode, lhs)
	pcall(vim.keymap.del, mode, lhs)
end

map("n", ";", ":", { desc = "CMD enter command mode" })

-- Focus buffer by number using tabufline (with safety check)
for i = 1, 6 do
	map("n", "<leader>" .. i, function()
		local bufs = vim.t.bufs or {}
		if bufs[i] then
			vim.api.nvim_set_current_buf(bufs[i])
		else
			vim.notify("Buffer " .. i .. " doesn't exist", vim.log.levels.WARN)
		end
	end, { desc = "Go to buffer " .. i })
end
map("n", "<leader><leader>", function()
	vim.api.nvim_feedkeys(
		vim.api.nvim_replace_termcodes("<C-6>", true, false, true),
		"n",
		true
	)
end, { desc = "Last Buffer" })

map("n", "<A-k>", "<Cmd>t-1<CR>")
map("n", "<A-j>", "<Cmd>t.<CR>")
map("n", "<A-K>", "<Cmd>normal gcc<CR><Cmd>t-1<CR><Cmd>normal gcc<CR>")
map("n", "<A-J>", "<Cmd>normal gcc<CR><Cmd>t.<CR><Cmd>normal gcc<CR>")

-- In visual mode, paste over selected text WITHOUT yanking the deleted text
map("x", "p", [["_dP]])
map("n", "x", '"_x') -- use x or X in Visual mode to cut
map("n", "X", "Vx") -- to cut is to visual first

-- Change without overwriting registers or clipboard
map({ "n", "v" }, "d", '"_d')
map({ "n", "v" }, "D", '"_D')
map({ "n", "v", "x" }, "c", '"_c', { noremap = true })
map({ "n", "v", "x" }, "C", '"_C', { noremap = true })

map("i", "{", "{", { noremap = true })
map("i", "}", "}", { noremap = true })

nomap("n", "<leader>n")
nomap("n", "<leader>rn")
map("n", "<leader>nt", "<Cmd>set nu!<CR>", { desc = "toggle line number" })
map("n", "<leader>nr", "<Cmd>set rnu!<CR>", { desc = "toggle relative number" })

map("n", "<leader>mp", function()
	require("conform").format({
		lsp_format = "fallback",
		async = false,
		timeout_ms = 500,
	})
end, { desc = "Format file" })
map("n", "<leader>mf", function()
	require("conform").format({ formatters = { "injected" }, timeout_ms = 1500 })
end, { desc = "Injected Formater" })

map("n", "<leader>do", vim.diagnostic.open_float, { desc = "Show diagnostic" })
map("n", "<leader>dc", function()
	local line = vim.api.nvim_win_get_cursor(0)[1] - 1 -- get current line (0-indexed)
	local diagnostics = vim.diagnostic.get(0, { lnum = line })
	if #diagnostics > 0 then
		local msgs = vim.tbl_map(function(d)
			return d.message
		end, diagnostics)
		vim.fn.setreg("+", table.concat(msgs, "\n")) -- copy to system clipboard
		vim.notify("Copied diagnostic to clipboard", vim.log.levels.INFO)
	else
		vim.notify("No diagnostics on this line", vim.log.levels.WARN)
	end
end, { desc = "Copy diagnostic" })
-- map({ "n", "i" }, "<C-k>", "<Cmd>lua vim.lsp.buf.hover()<CR>")

nomap("n", "<leader>ma")
nomap("n", "<leader>fm")
map(
	"n",
	"<leader>fm",
	"<Cmd>Telescope marks<CR>",
	{ desc = "telescope find marks" }
)
nomap("n", "<leader>cm")
map(
	"n",
	"<leader>gc",
	"<Cmd>Telescope git_commits<CR>",
	{ desc = "telescope git commits" }
)
map("n", "<leader>gs", "<Cmd>!sh OpenApps --serie<CR>", { desc = "Open Serie" })

-- Tabs
map("n", "<leader><A-.>", "<Cmd> tabnext <CR>", { desc = "Next Tab" })
map("n", "<leader><A-,>", "<Cmd> tabprev <CR>", { desc = "Prev Tab" })
map("n", "<leader><A-c>", "<Cmd> tabnew <CR>", { desc = "New Tab" })
map("n", "<leader><A-C>", "<Cmd> tabedit % <CR>", { desc = "New Tab on file" })
map("n", "<leader><A-q>", "<Cmd> tabclose <CR>", { desc = "Close Tab" })
-- map("n", "<leader><A-l>", "<Cmd> tab <CR>", { desc = "Last Tab" })

-- Windows
map("n", "<leader>X", "<Cmd> %bd|e# <CR>", { desc = "buffer close all" })
map(
	"n",
	"<leader><A-->",
	"<Cmd> sp <CR>",
	{ desc = "Split window horizontally" }
)
map(
	"n",
	"<leader><A-\\>",
	"<Cmd> vsp <CR>",
	{ desc = "Split window vertically" }
)
map("n", "<leader><A-w>", "<C-w>q", { desc = "Close Window" })

-- Navigate windows (also escapes terminal mode first)
for key, dir in pairs({ Left = "h", Right = "l", Down = "j", Up = "k" }) do
	map({ "n", "t" }, "<A-" .. key .. ">", function()
		local keys = (vim.fn.mode() == "t" and "<C-\\><C-n>" or "")
			.. "<C-w>"
			.. dir
		vim.api.nvim_feedkeys(
			vim.api.nvim_replace_termcodes(keys, true, false, true),
			"n",
			true
		)
	end, { desc = "Switch window " .. key:lower() })
end

-- NvimTree
nomap("n", "<C-n>")
map(
	"n",
	"<C-e>",
	"<Cmd>NvimTreeToggle<CR>",
	{ desc = "nvimtree toggle window" }
)

-- Terminal mappings
nomap("n", "<leader>h")
nomap("n", "<leader>v")
nomap({ "n", "t" }, "<A-v>")
nomap({ "n", "t" }, "<A-h>")
nomap({ "n", "t" }, "<A-i>")
nomap("n", "<leader>pt")

-- Helper function to get preferred shell
local function get_shell()
	local current_shell = vim.o.shell
	-- If current shell is bash (devenv), use zsh instead
	if current_shell:match("bash$") then
		return "zsh"
	end
	return ""
end

map(
	"n",
	"<A-=>",
	"<Cmd>Telescope terms<CR>",
	{ desc = "telescope pick hidden term" }
)
map({ "n", "t" }, "<A-\\>", function()
	require("nvchad.term").toggle({
		pos = "vsp",
		id = "vtoggleTerm",
		size = 0.325,
		cmd = get_shell(),
	})
end, { desc = "vterm" })
map({ "n", "t" }, "<A-->", function()
	require("nvchad.term").toggle({
		pos = "sp",
		id = "htoggleTerm",
		size = 0.275,
		cmd = get_shell(),
	})
end, { desc = "hterm" })
map({ "n", "t" }, "<A-f>", function()
	require("nvchad.term").toggle({
		pos = "float",
		id = "floatTerm",
		cmd = get_shell(),
	})
end, { desc = "floating term" })

map({ "n", "t" }, "<A-]>", function()
	require("nvchad.term").toggle({
		pos = "float",
		id = "vfloatTerm",
		cmd = get_shell(),
		float_opts = {
			row = 0.05,
			col = 0.8,
			width = 0.3,
			height = 0.9,
		},
	})
end, { desc = "floating vterm" })

map({ "n", "t" }, "<A-[>", function()
	require("nvchad.term").toggle({
		pos = "float",
		id = "hfloatTerm",
		cmd = get_shell(),
		float_opts = {
			row = 0.9,
			col = 0.15,
			width = 0.9,
			height = 0.3,
		},
	})
end, { desc = "floating hterm" })

-- NeoGit
map("n", "<leader>gn", "<Cmd>Neogit<CR>", { desc = "Open NeoGit" })
-- Worktree (telescope extension loaded on first use, not at startup)
map("n", "<leader>gws", function()
	local telescope = require("telescope")
	telescope.load_extension("worktrees")
	telescope.extensions.worktrees.list_worktrees()
end, { desc = "Manage Worktree" })
map(
	"n",
	"<leader>gwb",
	"<Cmd>GitWorktreeCreateExisting<CR>",
	{ desc = "Create Existing Worktree" }
)
map(
	"n",
	"<leader>gwc",
	"<Cmd>GitWorktreeCreate<CR>",
	{ desc = "Create New Worktree" }
)

-- Todo
map("n", "]t", function()
	require("todo-comments").jump_next()
end, { desc = "Next todo comment" })
map("n", "[t", function()
	require("todo-comments").jump_prev()
end, { desc = "Previous todo comment" })
map("n", "<leader>tdt", "<Cmd>TodoTelescope<CR>", { desc = "Telescope TODO" })
map("n", "<leader>tdl", "<Cmd>TodoLocList<CR>", { desc = "Local TODO" })
map("n", "<leader>tdg", "<Cmd>TodoQuickFix<CR>", { desc = "Global TODO" })

-- nomap("n", "<leader>tt")
-- map("n", "<leader>tt", function()
-- 	require("base46").toggle_transparency()
-- end, { desc = "Toggle transparency" })
nomap("n", "<leader>ch")
nomap("n", "<leader>th")
map("n", "<leader>tw", function()
	require("wal").reload()
end, {
	silent = true,
	desc = "Refresh Wal",
})

map("n", "tb", "<Cmd>ToggleBoolean<CR>", { desc = "Toggle Boolean String" })
map("n", "tn", "<Cmd>ToggleBinary<CR>", { desc = "Toggle Binary String" })
map("n", "<leader><A-x>", "<Cmd>!chmod +x %<CR>", { silent = true })
map("n", "gb", "<Cmd>GB<CR>", { silent = true })

-- replace template
map("n", "<leader>rs", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]])

-- centering
map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")
map({ "n", "v" }, "<C-d>", "<C-d>zz")
map({ "n", "v" }, "<C-u>", "<C-u>zz")
map({ "n", "v" }, "}", "}zz")
map({ "n", "v" }, "{", "{zz")
map({ "n", "v" }, "''", "''zz")

-- repeatable norm command
-- https://github.com/neovim/neovim/issues/26503
local function rmap(mode, lhs, cmd)
	map(mode, lhs, function()
		local cr = vim.api.nvim_replace_termcodes("<cr>", true, false, true)
		vim.api.nvim_feedkeys(cmd .. cr, "t", false)
	end)
end
map("n", "<C-.>", "@:", { noremap = true })

--        bash'isms
--    word    ->   "word"
--   "word"   ->    word
--   {word}   ->    word
--  [ word ]  -> [[ word ]]
-- [[ word ]] -> (( word ))
rmap("n", '<leader>r"', ':exe "norm viwxi\\"\\"\\<esc>hp"') --exe treats with my custom
-- rmap("n", "<leader>r'", ':norm F"xf"x') -- use mini.surround <leader>ss"'
-- rmap("n", "<leader>r{", ":norm F{xf}x") -- use mini.surround <leader>sd{ or sdb
rmap("n", "<leader>r[", ':exe "norm vi[xi[]\\<esc>hp"') -- can also vabsa[
rmap("n", "<leader>r(", ":norm 2F[r(lr(f]r)lr)")

--- from https://github.com/linkarzu/dotfiles-latest/tree/main/neovim
-------------------------------------------------------------------------------
--                           Folding section
-------------------------------------------------------------------------------

-- markdown_foldexpr + FileType setup live in autocmds.lua

-- Function to fold all headings of a specific level
local function fold_headings_of_level(level)
	-- typst headings are "= ", markdown headings are "# "
	local marker = vim.bo.filetype == "typst" and "=" or "#"
	local pattern = "^" .. string.rep(marker, level) .. "%s"
	for lnum = 1, vim.fn.line("$") do
		if
			vim.fn.getline(lnum):match(pattern)
			and vim.fn.foldlevel(lnum) > 0
			and vim.fn.foldclosed(lnum) == -1
		then
			-- move without touching the jumplist, then close this fold
			vim.cmd(("keepjumps call cursor(%d, 1)"):format(lnum))
			vim.cmd("normal! za")
		end
	end
end

local function fold_markdown_headings(levels)
	-- I save the view to know where to jump back after folding
	local saved_view = vim.fn.winsaveview()
	for _, level in ipairs(levels) do
		fold_headings_of_level(level)
	end
	vim.cmd("nohlsearch")
	-- Restore the view to jump to where I was
	vim.fn.winrestview(saved_view)
end

for level = 1, 4 do
	local levels = {}
	for l = 6, level, -1 do
		table.insert(levels, l)
	end
	map("n", "z" .. level, function()
		vim.cmd("silent update")
		vim.cmd("normal! zX")
		vim.cmd("normal! zR")
		fold_markdown_headings(levels)
		vim.cmd("normal! zz")
	end, { desc = "[P]Fold all headings level " .. level .. " or above" })
end

map(
	"n",
	"<leader>db",
	"<Cmd>CopyCodeBlock<CR>",
	{ desc = "Copy code block contents" }
)

-- Crate new task or checkbox
map("n", "<leader>cn", function()
	-- Get the current line/row/column
	local cursor_pos = vim.api.nvim_win_get_cursor(0)
	local row, _ = cursor_pos[1], cursor_pos[2]
	local line = vim.api.nvim_get_current_line()
	-- 1) If line is empty => replace it with "- [ ] " and set cursor after the brackets
	if line:match("^%s*$") then
		local final_line = "- [ ] "
		vim.api.nvim_set_current_line(final_line)
		-- "- [ ] " is 6 characters, so cursor col = 6 places you *after* that space
		vim.api.nvim_win_set_cursor(0, { row, 6 })
		return
	end
	-- 2) Check if line already has a bullet with possible indentation: e.g. "  - Something"
	--    We'll capture "  -" (including trailing spaces) as `bullet` plus the rest as `text`.
	local bullet, text = line:match("^([%s]*[-*]%s+)(.*)$")
	if bullet then
		-- Convert bullet => bullet .. "[ ] " .. text
		local final_line = bullet .. "[ ] " .. text
		vim.api.nvim_set_current_line(final_line)
		-- Place the cursor right after "[ ] "
		-- bullet length + "[ ] " is bullet_len + 4 characters,
		-- but bullet has trailing spaces, so #bullet includes those.
		local bullet_len = #bullet
		-- We want to land after the brackets (four characters: `[ ] `),
		-- so col = bullet_len + 4 (0-based).
		vim.api.nvim_win_set_cursor(0, { row, bullet_len + 4 })
		return
	end
	-- 3) If there's text, but no bullet => prepend "- [ ] "
	--    and place cursor after the brackets
	local final_line = "- [ ] " .. line
	vim.api.nvim_set_current_line(final_line)
	-- "- [ ] " is 6 characters
	vim.api.nvim_win_set_cursor(0, { row, 6 })
end, { desc = "Convert bullet to a task or insert new task bullet" })

-- Priority emojis matching Obsidian Tasks plugin format
local priorities = {
	["1"] = "🔺",
	["2"] = "⏫",
	["3"] = "🔼",
	["4"] = "🔽",
	["5"] = "⏬",
}
for level, emoji in pairs(priorities) do
	map("n", "<leader>c" .. level, function()
		local line = vim.api.nvim_get_current_line()
		-- Only act on task lines (must have "- [ ]" or "- [x]")
		if not line:match("^%s*[-*]%s+%[.%]") then
			vim.notify("Not a task line", vim.log.levels.WARN)
			return
		end
		-- Remove any existing priority emoji before setting new one
		local cleaned = line
		for _, e in pairs(priorities) do
			cleaned = cleaned:gsub("%s*" .. e .. "$", "")
		end
		local final_line = cleaned .. " " .. emoji
		vim.api.nvim_set_current_line(final_line)
		local row = vim.api.nvim_win_get_cursor(0)[1]
		vim.api.nvim_win_set_cursor(0, { row, #final_line })
	end, { desc = "Set task priority " .. level .. " (" .. emoji .. ")" })
end

map("n", "<leader>cx", function()
	local tasks_heading = "### Completed"
	vim.cmd("mkview")
	local api = vim.api
	local buf = api.nvim_get_current_buf()
	local cursor_pos = vim.api.nvim_win_get_cursor(0)
	local start_line = cursor_pos[1] - 1
	local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
	local total_lines = #lines
	if start_line >= total_lines then
		vim.cmd("loadview")
		return
	end
	--  Move upwards to find the bullet line
	while start_line > 0 do
		local line_text = lines[start_line + 1]
		if line_text == "" or line_text:match("^%s*%-") then
			break
		end
		start_line = start_line - 1
	end
	if lines[start_line + 1] == "" and start_line < (total_lines - 1) then
		start_line = start_line + 1
	end
	-- Validate it's a task bullet
	local bullet_line = lines[start_line + 1]
	if not bullet_line:match("^%s*%- %[[x ]%]") then
		print("Not a task bullet: no action taken.")
		vim.cmd("loadview")
		return
	end
	-- Identify chunk boundaries
	local chunk_start = start_line
	local chunk_end = start_line
	while chunk_end + 1 < total_lines do
		local next_line = lines[chunk_end + 2]
		if next_line == "" or next_line:match("^%s*%-") then
			break
		end
		chunk_end = chunk_end + 1
	end
	local chunk = {}
	for i = chunk_start, chunk_end do
		table.insert(chunk, lines[i + 1])
	end
	-- Only act if task is NOT already done
	if chunk[1]:match("^%s*%- %[x%]") then
		print("Task already completed: no action taken.")
		vim.cmd("loadview")
		return
	end
	-- Mark as done (no label, no timestamp)
	chunk[1] = chunk[1]:gsub("^(%s*%- )%[%s*%]", "%1[x]")
	-- Remove chunk from original position
	local win = api.nvim_get_current_win()
	local view = api.nvim_win_call(win, function()
		return vim.fn.winsaveview()
	end)
	for i = chunk_end, chunk_start, -1 do
		table.remove(lines, i + 1)
	end
	-- Insert under ### Completed with a blank line after heading
	local heading_index = nil
	for i, line in ipairs(lines) do
		if line:match("^" .. tasks_heading) then
			heading_index = i
			break
		end
	end
	if heading_index then
		-- Ensure blank line exists right after the heading
		if lines[heading_index + 1] ~= "" then
			table.insert(lines, heading_index + 1, "")
		end
		-- Insert chunk after the blank line
		local insert_at = heading_index + 1
		for j, cLine in ipairs(chunk) do
			table.insert(lines, insert_at + j, cLine)
		end
	else
		-- Create heading with blank line before the tasks
		table.insert(lines, "")
		table.insert(lines, tasks_heading)
		table.insert(lines, "")
		for _, cLine in ipairs(chunk) do
			table.insert(lines, cLine)
		end
	end
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.notify("Completed", vim.log.levels.INFO)
	api.nvim_win_call(win, function()
		vim.fn.winrestview(view)
	end)
	vim.cmd("silent update")
	vim.cmd("loadview")
end, { desc = "Toggle task done and move to '### Completed'" })

-- Add Telescope tasks and done
