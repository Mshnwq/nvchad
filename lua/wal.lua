-- pywal -> NvChad, read straight from wal's cache (no copying, no rewriting).
-- wal renders two templates (~/.config/wal/templates):
--   base46-dark.lua   the base46 theme "chadwal"   (lua/themes/chadwal.lua)
--   custom-nvchad.sh  hl_override/hl_add fields   (chadrc.lua)
-- A file watcher reloads the theme whenever wal rewrites either of them, and
-- startup recompiles base46's cache if wal ran while nvim was closed.
local M = {}

local uv = vim.uv
-- PYWAL_CACHE_DIR: set by the devenv sandbox, which moves XDG_CACHE_HOME
M.dir = vim.env.PYWAL_CACHE_DIR
	or ((vim.env.XDG_CACHE_HOME or (vim.env.HOME .. "/.cache")) .. "/wal")
local files = { theme = "base46-dark.lua", hl = "custom-nvchad.sh" }

local function path(name)
	return M.dir .. "/" .. name
end

local function mtime(p)
	local st = uv.fs_stat(p)
	return st and st.mtime.sec or 0
end

--- The generated base46 theme table, or nil if wal has not produced it.
function M.theme()
	local ok, theme = pcall(dofile, path(files.theme))
	return ok and type(theme) == "table" and theme or nil
end

--- { hl_override = {...}, hl_add = {...} } from wal, or {} if missing/broken.
function M.hl()
	local f = io.open(path(files.hl))
	if not f then
		return {}
	end
	local src = f:read("a")
	f:close()
	-- the template is bare table fields; evaluate with an empty environment
	local chunk = load("return {" .. src .. "}", "@" .. path(files.hl), "t", {})
	local ok, tbl = pcall(chunk or error)
	return ok and type(tbl) == "table" and tbl or {}
end

--- Recompile base46's highlight cache if wal ran after it was last built.
function M.sync_cache()
	local cache = vim.g.base46_cache .. "defaults"
	local built = mtime(cache)
	if
		built == 0
		or mtime(path(files.theme)) > built
		or mtime(path(files.hl)) > built
	then
		require("base46").load_all_highlights()
	end
end

--- Re-read wal's files and re-apply all highlights in this session.
function M.reload()
	package.loaded["themes.chadwal"] = nil
	require("nvchad.utils").reload() -- reloads chadrc + base46, recompiles cache
end

--- Watch wal's cache dir; debounce because wal writes several files at once.
function M.watch()
	if M._watcher then
		return
	end
	local w, timer = uv.new_fs_event(), uv.new_timer()
	if not (w and timer) then
		return
	end
	local ok = w:start(M.dir, {}, function(err, fname)
		if err or (fname ~= files.theme and fname ~= files.hl) then
			return
		end
		timer:stop()
		timer:start(300, 0, vim.schedule_wrap(M.reload))
	end)
	if ok then
		M._watcher = w
	else -- dir missing (wal never ran): nothing to watch
		w:close()
		timer:close()
	end
end

return M
