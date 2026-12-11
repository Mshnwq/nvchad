-- lua/configs/obsidian.lua
local vault = "~/Documents/Obsidian/Home"
local bin_dir = "~/Documents/NeoVim/bin"
local inbox_dir = "0_Inbox"
local notes_dir = "1_Notes"
local topics_dir = "2_Topics"
local indexes_dir = "3_Indexes"
local _pre_write_running = {}
local months = {
	"January",
	"February",
	"March",
	"April",
	"May",
	"June",
	"July",
	"August",
	"September",
	"October",
	"November",
	"December",
}
local days = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
local M = {
	-- What the old mshnwq/obsidian.nvim fork changed, done on upstream:
	-- * no <CR> smart action: vim.g.obsidian_default_keymap (]o/[o are
	--   re-mapped in callbacks.enter_note)
	-- * no obsidian-ls (markdown_oxide serves the vault): runtime patch
	-- * {{outlinks}} in the footer: runtime patch + M.outlinks below
	-- * templates out of searches: upstream default (search include_templates)
	-- Also: embed previews (![[...]] rendered as virtual lines, new in v3.16.10)
	-- attach to every note with no option to turn them off; they are off by
	-- default here and toggled with <leader>oe (vim.g.obsidian_embeds).
	-- Patches are applied in memory (lua/patch.lua): the checkout stays clean
	-- and a patch that stops matching after an update is reported.
	init = function()
		vim.g.obsidian_default_keymap = false
		local patch = require("patch")
		patch.module("obsidian.nvim", "obsidian.autocmds", {
			{
				'require%("obsidian%.lsp"%)%.start%(ev%.buf%)',
				"-- obsidian-ls disabled",
			},
			{
				'require%("obsidian%.embed"%)%.attach%(ev%.buf%)',
				'if vim.g.obsidian_embeds then require("obsidian.embed").attach(ev.buf) end',
			},
		})
		patch.module("obsidian.nvim", "obsidian.footer", {
			{
				"backlinks = state%.backlinks or 0,",
				'backlinks = state.backlinks or 0, outlinks = require("configs.obsidian").outlinks(buf),',
			},
		})
	end,
	event = {
		"BufReadPre " .. vim.fn.expand(vault .. "/**.md"),
		"BufNewFile " .. vim.fn.expand(vault .. "/**.md"),
	},
	keys = {
		{ "<leader>on", ":Obsidian new " }, -- args: title
		{ "<leader>om", ":Obsidian toc<cr>" },
		{ "<leader>og", ":Obsidian tags<cr>" },
		{ "<leader>oo", ":Obsidian open<cr>" },
		{ "<leader>oz", ":Obsidian search<cr>" },
		{ "<leader>or", ":Obsidian rename<cr>" }, -- works updating
		{ "<leader>ot", ":Obsidian template<cr>" },
		{ "<leader>ow", ":Obsidian workspace<cr>" },
		{ "<leader>op", ":Obsidian paste_img<cr>" },
		{ "<leader>ob", ":Obsidian backlinks<cr>" },
		{ "<leader>ou", ":Obsidian unique_note<cr>" },
		{ "<leader>of", ":Obsidian follow_link<cr>" },
		{ "<leader>os", ":Obsidian quick_switch<cr>" },
		{ "<leader>oa", ":Obsidian new_from_template<cr>" },
		-- visual (not block or inline)
		{ "<leader>ox", ":Obsidian extract_note<cr>", mode = "v" },
		{ "<leader>oL", ":Obsidian link_new<cr>", mode = "v" }, -- inline
		{ "<leader>ol", ":Obsidian link<cr>", mode = "v" }, -- inline
		-- workflow
		{ "<leader>od", ":Obsidian dailies<cr>" }, -- list out
		{ "<leader>oy", ":Obsidian today " }, -- args: offset, default is 0
		-- ui
		{
			"<leader>oe",
			function()
				require("configs.obsidian").toggle_embeds()
			end,
			desc = "Toggle embed previews",
		},
	},
	opts = {
		legacy_commands = false,
		workspaces = {
			{
				name = vim.fn.fnamemodify(vault, ":t"),
				path = vault,
			},
		},
		footer = {
			enabled = true,
			hl_group = "LspCodeLens",
			format = "{{backlinks}} <- | links | -> {{outlinks}}",
		},
		open = {
			use_advanced_uri = true,
			-- BUG: when toggling on same line,
			-- it returns to last previous line uri command
			func = function(uri)
				vim.ui.open(uri)
				if uri:find("advanced%-uri") and uri:find("line=") then
					local line = tonumber(uri:match("line=(%d+)"))
					if line then
						local encoded_vault = uri:match("vault=([^&]+)")
						local encoded_path = uri:match("filepath=([^&]+)")
						local uri_toggle = ("obsidian://advanced-uri?vault=%s&filepath=%s&line=%i&commandid=markdown%%3Atoggle-preview"):format(
							encoded_vault,
							encoded_path,
							line - 1
						)
						vim.defer_fn(function()
							vim.ui.open(uri_toggle)
						end, 100)
					end
				end
			end,
		},
		-- NOTE: Obsidian LSP needs to load for this to work
		callbacks = {
			-- post_write_note = function()
			-- 	vim.cmd("Obsidian open") -- sync scroll
			-- end,
			pre_write_note = function(note)
				local path = tostring(note.path)
				if _pre_write_running[path] then
					return
				end
				_pre_write_running[path] = true
				local bufnr = vim.fn.bufnr(tostring(note.path))
				if bufnr == -1 then
					_pre_write_running[path] = nil
					return
				end
				local t = os.date("*t")
				local hour = t.hour % 12
				if hour == 0 then
					hour = 12
				end
				local ampm = t.hour < 12 and "am" or "pm"
				local timestamp = string.format(
					"%04d-%02d-%02d-%s %02d:%02d %s",
					t.year,
					t.month,
					t.day,
					days[t.wday],
					hour,
					t.min,
					ampm
				)
				local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
				local original_lines = vim.deepcopy(lines)
				local tracked_tags = {}
				local in_frontmatter = false
				for i, line in ipairs(lines) do
					if i == 1 and line == "---" then
						in_frontmatter = true
					elseif in_frontmatter and line == "---" then
						break
					elseif in_frontmatter then
						local tag = line:match("^track_project_(%w+):")
						if tag then
							tracked_tags[tag] = true
						end
					end
				end
				local result = {}
				if next(tracked_tags) then
					for _, line in ipairs(lines) do
						local clean = line:gsub("%s+$", "")
						local h, m, ap, marker, tag = clean:match(
							"^(%d+):(%d+) ([AaPp][Mm]) (start) #project/(%w+)"
						)
						if not h then
							h, m, ap, marker, tag = clean:match(
								"^(%d+):(%d+) ([AaPp][Mm]) (end) #project/(%w+)"
							)
						end
						if h and tag and tracked_tags[tag] then
							if not result[tag] then
								result[tag] = {}
							end
							local hh = tonumber(h)
							local mm = tonumber(m)
							if ap:lower() == "pm" and hh ~= 12 then
								hh = hh + 12
							end
							if ap:lower() == "am" and hh == 12 then
								hh = 0
							end
							result[tag][marker] = hh * 60 + mm
						end
					end
				end
				for i, line in ipairs(lines) do
					if line:match("^id:") then
						lines[i] = string.format('id: "%s"', tostring(note.id))
					end
					if
						vim.bo[bufnr].modified and line:match("^updated_on:")
					then
						lines[i] = string.format('updated_on: "%s"', timestamp)
					end
					for tag, times in pairs(result) do
						local key = "track_project_" .. tag
						if line:match("^" .. key .. ":") then
							if times.start and times["end"] then
								local diff = times["end"] - times.start
								if diff < 0 then
									diff = diff + 24 * 60
								end
								local dh = math.floor(diff / 60)
								local dm = diff % 60
								lines[i] = string.format(
									'%s: "%02d:%02d"',
									key,
									dh,
									dm
								)
							end
						end
					end
				end
				local changed = false
				for i = 1, #lines do
					if lines[i] ~= original_lines[i] then
						changed = true
						break
					end
				end
				if changed then
					vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
					vim.bo[bufnr].modified = false
				end
				vim.schedule(function()
					_pre_write_running[path] = nil
				end)
			end,
			enter_note = function()
				vim.keymap.set("n", "]o", function()
					require("obsidian.api").nav_link("next")
					vim.cmd("normal! zz")
				end, { buffer = true, desc = "Obsidian Next Link" })
				vim.keymap.set("n", "[o", function()
					require("obsidian.api").nav_link("prev")
					vim.cmd("normal! zz")
				end, { buffer = true, desc = "Obsidian Prev Link" })
				vim.keymap.set(
					"n",
					"<leader>co",
					"<cmd>Obsidian toggle_checkbox<cr>",
					{
						buffer = true,
					}
				)
			end,
		},
		attachments = {
			folder = "_attachments",
			confirm_img_paste = false,
		},
		checkbox = {
			enabled = true,
			create_new = true,
			order = { " ", "x" },
		},
		frontmatter = {
			-- use pre write
			enabled = false,
			sort = vim.NIL,
		},
		ui = {
			enable = false,
		},
		picker = {
			name = nil,
			note_mappings = {
				new = "<C-n>",
				insert_link = "<C-l>",
			},
			tag_mappings = {
				tag_note = "<C-n>",
				insert_tag = "<C-l>",
			},
		},
		unique_note = {
			enabled = false,
		},
		note_id_func = function(title)
			if title ~= nil then
				return title:gsub(" ", "-"):gsub("[^A-Za-z0-9-]", ""):lower()
			end
			return nil
		end,
		note = {
			template = "default.md",
		},
		templates = {
			folder = "_templates",
			substitutions = {
				calendar = function(ctx, suffix)
					local date = ctx.partial_note
							and ctx.partial_note:display_name()
						or ""
					local handle = io.popen(
						bin_dir
							.. "/calendar "
							.. date
							.. " --"
							.. suffix
							.. "-latin"
					)
					if handle ~= nil then
						local result = handle:read("*l")
						handle:close()
						return result
					end
				end,
				gregorian_date_dd_mmmm_yy = function(ctx)
					local name = ctx.partial_note
							and ctx.partial_note:display_name()
						or ""
					local y, m, d = name:match("^(-?%d+)-(%d+)-(%d+)$")
					if not y then
						return ""
					end
					return string.format(
						"%d %s %d",
						tonumber(d),
						months[tonumber(m)],
						tonumber((y:gsub("^-", "")))
					)
				end,
				gregorian_date_mmmm_dd_yy = function(ctx)
					local name = ctx.partial_note
							and ctx.partial_note:display_name()
						or ""
					local y, m, d = name:match("^(-?%d+)-(%d+)-(%d+)$")
					if not y then
						return ""
					end
					return string.format(
						"%s %d, %d",
						months[tonumber(m)],
						tonumber(d),
						tonumber((y:gsub("^-", "")))
					)
				end,
				-- solves zero truncation and negative dates issues
				absolute_date = function(ctx)
					local name = ctx.partial_note
							and ctx.partial_note:display_name()
						or ""
					local n = tonumber((name:gsub("^-", "")))
					if not n then
						return ""
					end
					return string.format("%d", n)
				end,
			},
			customizations = (function()
				local function conflict_check(title, check_dir)
					if title == nil then
						return nil
					end
					if vim.fn.glob(check_dir .. title .. ".md") ~= "" then
						vim.notify(
							"[obsidian] ID conflict: '"
								.. title
								.. "' already exists in "
								.. check_dir,
							vim.log.levels.ERROR
						)
						return nil
					end
					return title
						:gsub(" ", "-")
						:gsub("[^A-Za-z0-9-]", "")
						:lower()
				end
				local result = {}
				local subdir_map = {
					["Default"] = inbox_dir,
					["Book"] = notes_dir .. "/Books",
					["Event"] = notes_dir .. "/Events",
					["Company-brand"] = notes_dir .. "/Companies/Brand",
					["Company-distributor"] = notes_dir .. "/Companies/DST",
					["Contact-distributor"] = notes_dir .. "/Contacts/DST",
					["Item"] = notes_dir .. "/Items",
					["People-figure"] = notes_dir .. "/People/Figures",
					["Quotation"] = notes_dir .. "/Quotas",
					["Topic"] = topics_dir,
					["Index"] = indexes_dir,
					["Date-bc-year"] = indexes_dir .. "/Dates/BC/Years",
					["Date-bc"] = indexes_dir .. "/Dates/BC",
					["Date-year"] = indexes_dir .. "/Dates/Years",
					["Date"] = indexes_dir .. "/Dates", -- be mindful of id conflict
					["Calendar"] = indexes_dir .. "/Calendar", -- be mindful of id conflict
				}
				local files =
					vim.fn.glob(vault .. "/_templates/*.md", false, true)
				for _, file in ipairs(files) do
					local name = vim.fn.fnamemodify(file, ":t:r")
					name = name:sub(1, 1):upper() .. name:sub(2)
					local key = name:gsub(" ", "-"):gsub("[^A-Za-z0-9-]", "")
					local subdir = subdir_map[name] or notes_dir
					result[key] = { notes_subdir = subdir }
					if name == "Quotation" then
						result[key].note_id_func = function()
							return "quo-" .. tostring(os.time())
						end
					elseif name == "Date" then
						result[key].note_id_func = function(title)
							return conflict_check(
								title,
								indexes_dir .. "/Calendar/"
							)
						end
					elseif name == "Calendar" then
						result[key].note_id_func = function(title)
							if title == nil then
								title = os.date("%Y-%m-%d")
							end
							return conflict_check(
								title,
								indexes_dir .. "/Dates/"
							)
						end
					end
				end
				return result
			end)(),
		},
		-- matches daily notes core plugin behavior
		daily_notes = {
			enabled = true,
			folder = notes_dir .. "/Daily",
			template = "daily",
			date_format = "YYYY-MM-DD-ddd",
			alias_format = nil,
			default_tags = { "daily" },
			workdays_only = false,
		},
	},
}
--- Show/hide ![[embed]] previews in all open vault notes (off by default).
function M.toggle_embeds()
	vim.g.obsidian_embeds = not vim.g.obsidian_embeds
	local embed = require("obsidian.embed")
	if not vim.g.obsidian_embeds then
		embed.detach_all()
	else
		local api = require("obsidian.api")
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			local name = vim.api.nvim_buf_get_name(buf)
			if
				vim.api.nvim_buf_is_loaded(buf)
				and vim.bo[buf].filetype == "markdown"
				and name ~= ""
				and api.find_workspace(name)
			then
				embed.attach(buf)
			end
		end
	end
	vim.notify(
		"Embed previews " .. (vim.g.obsidian_embeds and "on" or "off"),
		vim.log.levels.INFO
	)
end

--- Unique outgoing [[wikilinks]] in a buffer, embeds (![[...]]) excluded.
---@param buf integer
---@return integer
function M.outlinks(buf)
	local seen, n = {}, 0
	for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
		for pos, link in line:gmatch("()(%[%[.-%]%])") do
			if line:sub(pos - 1, pos - 1) ~= "!" and not seen[link] then
				seen[link], n = true, n + 1
			end
		end
	end
	return n
end

return M
