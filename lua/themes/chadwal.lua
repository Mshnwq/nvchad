-- base46 theme "chadwal": pywal's generated theme, read from wal's cache.
-- Falls back to onedark until wal has rendered it (see lua/wal.lua).
local theme = require("wal").theme()
if theme then
	return theme
end
vim.schedule(function()
	vim.notify(
		"pywal theme not generated yet (run wal); using onedark",
		vim.log.levels.WARN
	)
end)
return require("base46.themes.onedark")
