local lint = require("lint")

-- kube-linter only makes sense on Kubernetes manifests, not on every YAML file
local function is_kubernetes(bufnr)
	local has_api, has_kind = false, false
	for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)) do
		has_api = has_api or line:find("^apiVersion:") ~= nil
		has_kind = has_kind or line:find("^kind:") ~= nil
		if has_api and has_kind then
			return true
		end
	end
	return false
end

vim.api.nvim_create_autocmd({
	"BufReadPost",
	"BufWritePost",
	"InsertLeave",
}, {
	group = vim.api.nvim_create_augroup("nvim_lint", { clear = true }),
	callback = function(args)
		lint.try_lint(nil, {
			filter = function(linter)
				-- the others read the file from disk: unsaved text is invisible
				if args.event == "InsertLeave" and not linter.stdin then
					return false
				end
				return linter.name ~= "kubelint" or is_kubernetes(args.buf)
			end,
		})
	end,
})

lint.linters_by_ft = {
	lua = { "luacheck" },
	sh = { "shellcheck" }, -- there is no "shell" filetype
	bash = { "shellcheck" },
	nix = { "nix" },
	python = { "ruff" },
	-- golang = { "golangci-lint" },
	-- WebDev --
	javascript = { "eslint_d" },
	typescript = { "eslint_d" },
	svelte = { "eslint_d" },
	-- DevOps --
	terraform = { "tflint" },
	dockerfile = { "hadolint" },
	["yaml.docker-compose"] = { "dclint" }, -- custom (my fork merged)
	yaml = { "kubelint" }, -- custom
	markdown = { "rumdl" },
}

-- in front of the default args, which end in "-" (read stdin)
lint.linters.luacheck.args =
	vim.list_extend({ "--globals", "love", "vim" }, lint.linters.luacheck.args)

lint.linters.kubelint = {
	cmd = "kube-linter",
	stdin = false, -- or false if it doesn't support content input via stdin. In that case the filename is automatically added to the arguments.
	append_fname = true, -- Automatically append the file name to `args` if `stdin = false` (default: true)
	args = {
		"lint",
		"--add-all-built-in",
		-- "--output", "json",
	}, -- list of arguments. Can contain functions with zero arguments that will be evaluated once the linter is used.
	stream = "stdout", -- ('stdout' | 'stderr' | 'both') configure the stream to which the linter outputs the linting result.
	ignore_exitcode = true, -- set this to true if the linter exits with a code != 0 and that's considered normal.
	parser = require("lint.parser").from_pattern(
		"([^:]+): %((.-)%) (.+) %(check: ([^,]+), remediation: (.+)%)",
		{ "file", "code", "message", "check", "remediation" },
		{
			source = "kube-linter",
		}
	),
}
