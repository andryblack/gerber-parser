local lu = require 'luaunit'
local h = require 'tests.helpers'

TestDrillCommands = {}

local function drill_header_metric_lz()
	return {
		'M48',
		'METRIC,LZ,000.000',
		';FILE_FORMAT=3:3',
		'T01C0.310',
		'%',
		'G05',
		'G90',
	}
end

-- METRIC LZ format with FILE_FORMAT comment scales trailing-zero coordinates.
function TestDrillCommands:test_metric_trailing_zeros()
	local lines = drill_header_metric_lz()
	table.insert(lines, 'T01')
	table.insert(lines, 'X050038Y080264')
	table.insert(lines, 'M30')
	local parser = h.parse_drill_lines(lines)
	lu.assertEquals(#parser.points, 1)
	lu.assertAlmostEquals(parser.points[1].x, 50.038, 0.001)
	lu.assertAlmostEquals(parser.points[1].y, 80.264, 0.001)
	lu.assertAlmostEquals(parser.points[1].tool.d, 0.31, 0.001)
end

-- Plain METRIC header accepts explicit decimal coordinates.
function TestDrillCommands:test_metric_explicit_format()
	local lines = {
		'M48',
		'METRIC',
		'T01C0.5',
		'%',
		'G05',
		'G90',
		'T01',
		'X50.000Y80.000',
		'M30',
	}
	local parser = h.parse_drill_lines(lines)
	lu.assertEquals(#parser.points, 1)
	lu.assertAlmostEquals(parser.points[1].x, 50.0, 0.001)
	lu.assertAlmostEquals(parser.points[1].y, 80.0, 0.001)
end

-- METRIC LZ header with FILE_FORMAT sets point scale from the format comment.
function TestDrillCommands:test_metric_lz_format()
	local lines = {
		'M48',
		'METRIC,LZ,000.000',
		';FILE_FORMAT=3:3',
		'T01C0.5',
		'%',
		'M30',
	}
	local parser = h.parse_drill_lines(lines)
	lu.assertAlmostEquals(parser._point_scale, 0.001, 0.0001)
	lu.assertEquals(parser._mm_scale, 1.0)
end

-- INCH LZ format sets inch units and parses coordinates.
function TestDrillCommands:test_inch_format()
	local lines = {
		'M48',
		'INCH,LZ,000.0000',
		';FILE_FORMAT=2:4',
		'T01C0.012',
		'%',
		'G05',
		'G90',
		'T01',
		'X1000Y2000',
		'M30',
	}
	local parser = h.parse_drill_lines(lines)
	lu.assertEquals(parser._mm_scale, 25.4)
	lu.assertEquals(#parser.points, 1)
	lu.assertNotNil(parser.points[1].tool)
end

-- Tool definitions in the header store diameter in millimeters.
function TestDrillCommands:test_tool_definition()
	local lines = {
		'M48',
		'METRIC',
		'T01C0.5',
		'%',
		'M30',
	}
	local parser = h.parse_drill_lines(lines)
	lu.assertAlmostEquals(parser._tools['01'].d, 0.5, 0.001)
end

-- Tool selection assigns the active tool to drilled points.
function TestDrillCommands:test_tool_select_and_hole()
	local lines = {
		'M48',
		'METRIC',
		'T01C0.5',
		'%',
		'G05',
		'G90',
		'T01',
		'X10.000Y20.000',
		'M30',
	}
	local parser = h.parse_drill_lines(lines)
	lu.assertEquals(#parser.points, 1)
	lu.assertAlmostEquals(parser.points[1].tool.d, 0.5, 0.001)
	lu.assertAlmostEquals(parser.points[1].x, 10.0, 0.001)
	lu.assertAlmostEquals(parser.points[1].y, 20.0, 0.001)
end

-- X-only lines reuse the Y coordinate from the previous point.
function TestDrillCommands:test_split_x_then_y()
	local lines = drill_header_metric_lz()
	table.insert(lines, 'T01')
	table.insert(lines, 'X050000Y080000')
	table.insert(lines, 'X060000')
	table.insert(lines, 'M30')
	local parser = h.parse_drill_lines(lines)
	lu.assertEquals(#parser.points, 2)
	lu.assertAlmostEquals(parser.points[1].x, 50.0, 0.001)
	lu.assertAlmostEquals(parser.points[1].y, 80.0, 0.001)
	lu.assertAlmostEquals(parser.points[2].x, 60.0, 0.001)
	lu.assertAlmostEquals(parser.points[2].y, 80.0, 0.001)
end

-- Embedded G85 in a coordinate line is currently rejected before slot parsing.
function TestDrillCommands:test_g85_slot()
	h.assert_parse_error(function()
		local lines = drill_header_metric_lz()
		table.insert(lines, 'T01')
		table.insert(lines, 'X050000Y080000G85X060000Y080000')
		h.parse_drill_lines(lines)
	end, 'unexpected G code')
end

-- G01 prefix is stripped and the coordinate line is parsed normally.
function TestDrillCommands:test_g01_coordinate_line()
	local lines = drill_header_metric_lz()
	table.insert(lines, 'T01')
	table.insert(lines, 'G01X050000Y080000')
	table.insert(lines, 'M30')
	local parser = h.parse_drill_lines(lines)
	lu.assertEquals(#parser.points, 1)
	lu.assertAlmostEquals(parser.points[1].x, 50.0, 0.001)
	lu.assertAlmostEquals(parser.points[1].y, 80.0, 0.001)
end

-- M30 marks the program end while preserving parsed points.
function TestDrillCommands:test_m30_end()
	local lines = drill_header_metric_lz()
	table.insert(lines, 'T01')
	table.insert(lines, 'X050038Y080264')
	table.insert(lines, 'M30')
	local parser = h.parse_drill_lines(lines)
	lu.assertEquals(parser._end, true)
	lu.assertEquals(#parser.points, 1)
end

-- Selecting an undefined tool is rejected with an error.
function TestDrillCommands:test_unknown_tool_error()
	h.assert_parse_error(function()
		local lines = drill_header_metric_lz()
		table.insert(lines, 'T99')
		h.parse_drill_lines(lines)
	end, 'unknown tool')
end
