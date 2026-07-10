local lu = require 'luaunit'
local gerber_parser = require 'gerber.parser'
local drill_parser = require 'gerber.drill'

local M = {}

local function suppress_logger(parser)
	local plog = {}
	function parser:log_info(...)
		table.insert(plog, table.concat(table.pack(...), '\t'))
	end
	function parser:log_error(...)
		table.insert(plog, table.concat(table.pack(...), '\t'))
	end
	return plog
end

local function parse_lines(parser, lines)
	for _, line in ipairs(lines) do
		parser:parse(line)
	end
end

function M.parse_gerber_lines(lines)
	local parser = gerber_parser.new()
	suppress_logger(parser)
	parse_lines(parser, lines)
	local canvas = parser:finish()
	return parser, canvas
end

function M.parse_gerber_string(str)
	local lines = {}
	for line in string.gmatch(str .. '\n', '([^\n]*)\n') do
		if line ~= '' or #lines > 0 then
			table.insert(lines, line)
		end
	end
	if #lines > 0 and lines[#lines] == '' then
		table.remove(lines)
	end
	return M.parse_gerber_lines(lines)
end

function M.parse_drill_lines(lines)
	local parser = drill_parser.new()
	suppress_logger(parser)
	parse_lines(parser, lines)
	parser:finish()
	return parser
end

function M.parse_drill_string(str)
	local lines = {}
	for line in string.gmatch(str .. '\n', '([^\n]*)\n') do
		table.insert(lines, line)
	end
	if lines[#lines] == '' then
		table.remove(lines)
	end
	return M.parse_drill_lines(lines)
end

function M.geom_stats(canvas)
	local polys = canvas:export(1.0)
	local points = 0
	for _, pg in ipairs(polys) do
		points = points + #pg
	end
	return { polygons = #polys, points = points }
end

function M.count_apertures(parser)
	local n = 0
	for _ in pairs(parser._apertures or {}) do
		n = n + 1
	end
	return n
end

function M.drill_tool_count(parser)
	local n = 0
	for k in pairs(parser._tools or {}) do
		if type(k) == 'string' then
			n = n + 1
		end
	end
	return n
end

function M.assert_parse_error(fn, pattern)
	local ok, err = pcall(fn)
	lu.assertIsFalse(ok)
	if pattern then
		lu.assertStrContains(tostring(err), pattern)
	end
end

function M.gerber_preamble(extra)
	local lines = {
		'%FSLAX24Y24*%',
		'%MOMM*%',
		'%LPD*%',
	}
	if extra then
		for _, line in ipairs(extra) do
			table.insert(lines, line)
		end
	end
	return lines
end

return M
