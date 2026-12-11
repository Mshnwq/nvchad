-- In-memory source patches for plugin modules.
--
-- Plugins patched on disk (e.g. from a lazy.nvim `build` hook) end up with a
-- dirty git tree, and lazy.nvim then refuses to update them ("You have local
-- changes ..."). Instead, this rewrites the module source when it is first
-- required: the checkout stays pristine, updates keep working, and a patch
-- that stops matching after an update is reported instead of silently lost.
local M = {}

---@param plugin string lazy.nvim plugin name (e.g. "render-markdown.nvim")
---@param modname string module to patch (e.g. "render-markdown.render.markdown.quote")
---@param subs string[][] { lua_pattern, replacement } pairs for string.gsub
function M.module(plugin, modname, subs)
	package.preload[modname] = function(...)
		local spec = require("lazy.core.config").plugins[plugin]
		local base = spec.dir .. "/lua/" .. modname:gsub("%.", "/")
		local file = vim.uv.fs_stat(base .. ".lua") and base .. ".lua"
			or base .. "/init.lua"
		local fd = assert(io.open(file, "r"))
		local src = fd:read("*a")
		fd:close()
		for _, sub in ipairs(subs) do
			local n
			src, n = src:gsub(sub[1], sub[2])
			if n == 0 then
				vim.notify(
					("patch for %s no longer matches: %s"):format(
						modname,
						sub[1]
					),
					vim.log.levels.WARN
				)
			end
		end
		return assert(load(src, "@" .. file))(...)
	end
end

return M
