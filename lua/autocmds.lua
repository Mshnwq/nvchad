require("nvchad.autocmds")

local autocmd = vim.api.nvim_create_autocmd
local augroup = function(name)
	return vim.api.nvim_create_augroup(name, { clear = true })
end
local usercmd = vim.api.nvim_create_user_command

-- -----------------------------------------------------------------------------
-- Clipboard (wayland): NvChad sets clipboard=unnamedplus, so nvim runs wl-copy
-- itself on every yank
-- -----------------------------------------------------------------------------
autocmd("TextYankPost", {
	group = augroup("yankhighlight"),
	callback = function()
		vim.hl.hl_op() -- 0.13: replaces the deprecated vim.hl.on_yank()
	end,
})

-- Paste from system clipboard / primary selection with \r cleanup
local function wl_paste(extra)
	return function()
		local cmd = { "wl-paste", "--no-newline" }
		if extra then
			cmd[#cmd + 1] = extra
		end
		local paste = vim.system(cmd, { text = true }):wait().stdout or ""
		vim.fn.setreg('"', (paste:gsub("\r", "")))
		vim.cmd("normal! p")
	end
end
vim.keymap.set("n", '"+p', wl_paste(), { silent = true })
vim.keymap.set("n", '"*p', wl_paste("--primary"), { silent = true })

-- -----------------------------------------------------------------------------
-- filetype functions
-- -----------------------------------------------------------------------------
local ft_lsp_group = augroup("ft_lsp_group")

local function set_ft(pattern, ft, desc)
	autocmd({ "BufReadPost", "BufNewFile" }, {
		pattern = pattern,
		group = ft_lsp_group,
		desc = desc,
		callback = function()
			vim.bo.filetype = ft
		end,
	})
end
set_ft(
	"*compose*.{yml,yaml}",
	"yaml.docker-compose",
	"Fix the issue where the LSP does not start with docker-compose."
)
set_ft(
	{ "*.gitlab-ci*.{yml,yaml}", "*/.gitlab-ci/*.{yml,yaml}" },
	"yaml.gitlab",
	"Fix the issue where the LSP does not start with gitlab-ci."
)
set_ft(
	"*.{yml,yaml}.tftpl",
	"yaml",
	"Fix the issue where the LSP for yaml.tftpl."
)

-- TODO: fix in conform
usercmd("DCLint", function()
	local file = vim.fn.expand("%:p")
	vim.system(
		{ "dclint", "--quiet", "--fix", file },
		{ text = true },
		function()
			vim.schedule(function()
				vim.cmd("edit!") -- reload buffer with fixed content
			end)
		end
	)
end, { desc = "Fix docker-compose" })

-- -----------------------------------------------------------------------------
-- Large files: drop tree-sitter highlighting. Registered after
-- nvchad.autocmds, whose FileType autocmd starts it.
-- -----------------------------------------------------------------------------
autocmd("FileType", {
	group = augroup("bigfile_highlight"),
	callback = function(args)
		local bigfile = require("bigfile")
		if bigfile.is_big(args.buf, bigfile.max_highlight_lines) then
			vim.treesitter.stop(args.buf)
		end
	end,
})

-- -----------------------------------------------------------------------------
-- Macro notifications
-- -----------------------------------------------------------------------------
local function notify_macro(event, title, icon)
	autocmd(event, {
		desc = "Notify " .. title:lower(),
		callback = function()
			local register = vim.fn.reg_recording()
			if register ~= "" then
				vim.notify(
					" " .. title .. " on register: " .. register,
					vim.log.levels.INFO,
					{ icon = icon .. " ", title = title }
				)
			end
		end,
	})
end
notify_macro("RecordingEnter", "Macro Started", "")
notify_macro("RecordingLeave", "Macro Ended", "")

-- -----------------------------------------------------------------------------
-- Spelling
-- -----------------------------------------------------------------------------
autocmd("FileType", {
	pattern = { "markdown", "txt", "env" },
	callback = function()
		-- window-local: re-enable spellchecking for these files only
		vim.opt_local.spell = true
		vim.opt_local.spelllang = "en_us"
	end,
})

autocmd("TermOpen", {
	callback = function()
		vim.opt_local.spell = false
	end,
})

-- -----------------------------------------------------------------------------
-- Toggle word under line: true/false, yes/no
-- -----------------------------------------------------------------------------
---@param pairs_ string[][] tried in order, first match on the line wins
---@param what string
local function toggle_cmd(name, pairs_, what)
	usercmd(name, function()
		local line = vim.api.nvim_get_current_line()
		for _, p in ipairs(pairs_) do
			if line:find(p[1], 1, true) then
				vim.api.nvim_set_current_line((line:gsub(p[1], p[2])))
				return
			end
		end
		print("No " .. what:lower() .. " found on line")
	end, { desc = "Toggle " .. what .. " String" })
end
toggle_cmd("ToggleBoolean", {
	{ "true", "false" },
	{ "false", "true" },
	{ "True", "False" },
	{ "False", "True" },
}, "Boolean")
toggle_cmd("ToggleBinary", {
	{ "yes", "no" },
	{ "no", "yes" },
	{ "Yes", "No" },
	{ "No", "Yes" },
}, "Binary")

usercmd("GB", function()
	-- Extract the first http(s) URL from the current line
	local url = vim.api.nvim_get_current_line():match(
		"https?://[%w%.%-%_%~%:%/%?%#%[%]%@%!%$%&%'%(%)%*%+%,%;%=]+"
	)
	if not url then
		vim.notify("No URL found on current line", vim.log.levels.WARN)
		return
	end
	url = url:gsub("%)$", "")
	vim.system({ "wl-copy", url })
	-- argv, not a shell string: the URL can't inject shell commands
	if vim.env.BROWSER and vim.env.BROWSER ~= "" then
		vim.system({ vim.env.BROWSER, url }, { detach = true })
	else
		vim.ui.open(url)
	end
end, { desc = "Stupid GX" })

-- switch to last active tab (built-in since nvim 0.10, no per-TabLeave remap)
vim.keymap.set("n", "<leader>tl", "g<Tab>", { desc = "Last active tab" })

-- follow pywal: reload the theme whenever wal regenerates it
require("wal").watch()

-- -----------------------------------------------------------------------------
-- Markdown
-- -----------------------------------------------------------------------------
-- Heading fold expression (from linkarzu/dotfiles-latest), for notes too big
-- for ufo, which provides the folds otherwise (lua/bigfile.lua).
-- Kept here instead of mappings.lua: mappings load in vim.schedule, which is
-- too late for a markdown file passed on the command line.
function _G.markdown_foldexpr()
	local heading = vim.fn.getline(vim.v.lnum):match("^(#+)%s")
	if heading and #heading <= 6 then
		return ">" .. #heading
	end
	return "="
end

autocmd("FileType", {
	pattern = "markdown",
	callback = function(args)
		if require("bigfile").is_big(args.buf) then
			vim.opt_local.foldmethod = "expr"
			vim.opt_local.foldexpr = "v:lua.markdown_foldexpr()"
			vim.opt_local.foldlevel = 99
		end

		-- ]] / [[ + center
		local function wrap(key)
			local orig = vim.fn.maparg(key, "n", false, true)
			vim.keymap.set("n", key, function()
				if orig.callback then
					orig.callback()
				elseif orig.rhs and orig.rhs ~= "" then
					vim.cmd("normal! " .. orig.rhs)
				else
					vim.cmd("normal! " .. key)
				end
				vim.cmd("normal! zz")
			end, { buffer = true, silent = true, desc = key .. " + center" })
		end
		wrap("]]")
		wrap("[[")
	end,
})

usercmd("CopyCodeBlock", function()
	local row = vim.api.nvim_win_get_cursor(0)[1]
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local block_start, block_end
	for i = row, 1, -1 do
		if lines[i]:match("^```") then
			block_start = i
			break
		end
	end
	for i = row + 1, #lines do
		if lines[i]:match("^```") then
			block_end = i
			break
		end
	end
	if not block_start or not block_end then
		vim.notify("Not inside a code block", vim.log.levels.WARN)
		return
	end
	vim.fn.setreg(
		"+",
		table.concat(lines, "\n", block_start + 1, block_end - 1)
	)

	-- flash the copied region (rows are 0-based, end row inclusive)
	local ns = vim.api.nvim_create_namespace("CopyCodeBlockHl")
	local buf = vim.api.nvim_get_current_buf()
	local end_row = block_end - 2
	vim.hl.range(
		buf,
		ns,
		"Visual",
		{ block_start - 1, 0 },
		{ end_row, #(lines[end_row + 1] or "") },
		{ timeout = 300, priority = 100 }
	)
	vim.notify(
		"Copied code block (" .. (block_end - block_start - 1) .. " lines)"
	)
end, { desc = "Copy code block contents" })
