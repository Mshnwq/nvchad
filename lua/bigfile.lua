-- Size limits above which per-buffer features cost more than they give.
-- Measured on a 20,000-line Lua file: opening and the first new line froze for
-- about 0.4 s each, and every typed key took 40-50 ms.
local M = {}

-- tree-sitter folds (ufo), tree-sitter indent, words from the buffer in cmp
M.max_lines = 5000
-- tree-sitter highlighting; vim's regex syntax takes over
M.max_highlight_lines = 10000

---@param buf integer
---@param limit? integer defaults to M.max_lines
function M.is_big(buf, limit)
	return vim.api.nvim_buf_line_count(buf) > (limit or M.max_lines)
end

return M
