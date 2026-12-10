-- Filters for dyninput's Rust rules that expand `->`, `::`, `=>`, and closures only
-- where Rust syntax allows them.
-- selene: allow(global_usage)
---@diagnostic disable-next-line: undefined-field
local vim = _G.vim
local M = {}

-- dyninput drops `!` and leaves the cursor there, between the parameter bars.
M.closure_template = "|!| {}"

local path_roots = { crate = true, self = true, Self = true, super = true }

-- Prefixes after which any name is being declared, so `:` starts its type.
local declaration_prefixes = {
	"%f[%w_]const%s+$",
	"%f[%w_]type%s+$",
	"%f[%w_]static%s+$",
	"%f[%w_]static%s+mut%s+$",
}

local binding_prefixes = { "%f[%w_]let%s+$", "%f[%w_]let%s+mut%s+$" }

local function line_before(opt)
	return vim.api.nvim_buf_get_text(opt.buf, opt.lnum - 1, 0, opt.lnum - 1, opt.col, {})[1]
end

-- Returns the 0-based column of the last non-space character, or -1 for a blank line.
local function last_char_col(line)
	return line:find("%s*$") - 2
end

local function node_at(opt, col)
	return vim.treesitter.get_node({ bufnr = opt.buf, pos = { opt.lnum - 1, math.max(col, 0) } })
end

local function matches_any(text, patterns)
	for _, pattern in ipairs(patterns) do
		if text:match(pattern) then
			return true
		end
	end
	return false
end

-- Walks up from node to the first kind in `found`, giving up at a kind in `stop` or the root.
local function find_ancestor(node, found, stop)
	while node and not stop[node:type()] do
		if found[node:type()] then
			return node
		end
		node = node:parent()
	end
	return nil
end

local function has_ancestor(node, found, stop)
	return find_ancestor(node, found, stop) ~= nil
end

-- Parses the buffer as if `text` were typed at the cursor and returns the syntax tree root.
local function parse_with(opt, text)
	local lines = vim.api.nvim_buf_get_lines(opt.buf, 0, -1, false)
	lines[opt.lnum] = line_before(opt) .. text .. lines[opt.lnum]:sub(opt.col + 1)
	local ok, parser = pcall(vim.treesitter.get_string_parser, table.concat(lines, "\n"), "rust")
	if not ok or not parser then
		return nil
	end
	return parser:parse()[1]:root()
end

function M.thin_arrow(opt)
	local ok, parser = pcall(vim.treesitter.get_parser, opt.buf)
	if not ok or not parser then
		return false
	end
	parser:parse()

	local node = node_at(opt, last_char_col(line_before(opt)))
	return has_ancestor(node, { parameters = true }, { block = true, source_file = true })
end

-- Expands only where a closure would be a call argument.
function M.closure_fn(opt)
	local root = parse_with(opt, "|__dyninput| {}")
	if not root then
		return false
	end

	local node = root:named_descendant_for_range(opt.lnum - 1, opt.col, opt.lnum - 1, opt.col)
	local closure = find_ancestor(node, { closure_expression = true }, {})
	return closure ~= nil and has_ancestor(closure:parent(), { arguments = true }, { block = true, source_file = true })
end

function M.double_colon(opt)
	local line = line_before(opt)
	local segment = line:match("([%a_][%w_]*)$")
	local prefix = segment and line:sub(1, #line - #segment) or ""

	-- Names being annotated take `: `, even when they look like types.
	if segment then
		local lower = not segment:match("^%u")
		local in_params = line:match("fn%s+[%w_]+[^(]*%(") and prefix:match("[(,]%s*$")
		local in_closure = line:match("|[^|]*$") and prefix:match("[|,]%s*$")
		local in_field = prefix:match("^%s*$") or prefix:match("^%s*pub[%w_()%s]*%s$")

		if
			matches_any(prefix, declaration_prefixes)
			or (lower and (matches_any(prefix, binding_prefixes) or in_params or in_closure))
		then
			return false
		end

		if
			in_field
			and has_ancestor(
				node_at(opt, opt.col - 1),
				{ field_declaration_list = true },
				{ block = true, source_file = true }
			)
		then
			return false
		end
	end

	if require("dyninput.lang.rust").double_colon(opt) then
		return true
	end

	return segment ~= nil
		and (
			path_roots[segment]
			or segment:match("^%u[%w_]+$") ~= nil
			or prefix:match("::%s*$") ~= nil
			or prefix:match("=%s*$") ~= nil
			or prefix:match("^%s*use%s+") ~= nil
		)
end

-- Upstream fat_arrow also fires on any parse ERROR, so `if a.len() =` became ` => `.
-- Parsing the line with ` => {}` completed tells real match arms apart.
function M.fat_arrow(opt)
	local line = line_before(opt)
	local pattern_col = last_char_col(line)
	if pattern_col < 0 or line:match("[=!<>+%-*/%%&|^]%s*$") then
		return false
	end

	local root = parse_with(opt, " => {}")
	if not root then
		return false
	end

	local node = root:named_descendant_for_range(opt.lnum - 1, pattern_col, opt.lnum - 1, pattern_col)
	if
		not has_ancestor(
			node,
			{ match_arm = true, match_block = true, match_pattern = true },
			{ block = true, closure_expression = true, function_item = true }
		)
	then
		return false
	end

	-- Drop typed spaces so the insertion at opt.col yields one ` => `.
	local spaces = #line - pattern_col - 1
	if spaces > 0 then
		vim.api.nvim_buf_set_text(opt.buf, opt.lnum - 1, opt.col - spaces, opt.lnum - 1, opt.col, { "" })
		opt.col = opt.col - spaces
	end
	return true
end

return M
