local lu = require 'luaunit'
local h = require 'tests.helpers'

TestGerberCommands = {}

-- FS absolute format: coordinates are interpreted as absolute positions.
function TestGerberCommands:test_fs_absolute_coords()
	local parser = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD10C,1.0*%',
		'D10*',
		'X1000Y2000D02*',
		'G01*',
		'X1100Y2000D01*',
		'M02*',
	}))
	lu.assertIsNil(parser._relative_coords)
	lu.assertEquals(parser._current_pos[1], 1100)
	lu.assertEquals(parser._current_pos[2], 2000)
end

-- FS incremental format: draw coordinates are relative to the current position.
function TestGerberCommands:test_fs_relative_coords()
	local lines = {
		'%FSLIX24Y24*%',
		'%MOMM*%',
		'%LPD*%',
		'%ADD10C,1.0*%',
		'D10*',
		'X1000Y2000D02*',
		'G01*',
		'X100Y0D01*',
		'M02*',
	}
	local parser = h.parse_gerber_lines(lines)
	lu.assertEquals(parser._relative_coords, true)
	lu.assertEquals(parser._current_pos[1], 1100)
	lu.assertEquals(parser._current_pos[2], 2000)
end

-- %MO MM* sets millimeter units.
function TestGerberCommands:test_mo_mm()
	local parser = h.parse_gerber_lines(h.gerber_preamble({ 'M02*' }))
	lu.assertEquals(parser._mm_scale, 1.0)
end

-- %MO IN* sets inch units.
function TestGerberCommands:test_mo_inches()
	local lines = {
		'%FSLAX24Y24*%',
		'%MOIN*%',
		'%LPD*%',
		'M02*',
	}
	local parser = h.parse_gerber_lines(lines)
	lu.assertEquals(parser._mm_scale, 25.4)
end

-- G70 switches units to inches.
function TestGerberCommands:test_g70_inches()
	local parser = h.parse_gerber_lines(h.gerber_preamble({
		'G70*',
		'M02*',
	}))
	lu.assertEquals(parser._mm_scale, 25.4)
end

-- %LP D*% selects draw polarity (additive geometry).
function TestGerberCommands:test_lpd_draw_polarity()
	local parser = h.parse_gerber_lines(h.gerber_preamble({ 'M02*' }))
	lu.assertEquals(parser._polarity, 'D')
end

-- %LP C*% selects clear polarity (subtractive geometry).
function TestGerberCommands:test_lpc_clear_polarity()
	local lines = {
		'%FSLAX24Y24*%',
		'%MOMM*%',
		'%LPC*%',
		'M02*',
	}
	local parser = h.parse_gerber_lines(lines)
	lu.assertEquals(parser._polarity, 'C')
end

-- Standard circle aperture (C) with D03 flash produces geometry.
function TestGerberCommands:test_aperture_circle_flash()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD10C,1.0*%',
		'D10*',
		'X5000Y5000D03*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- Standard rectangle aperture (R) with D03 flash produces geometry.
function TestGerberCommands:test_aperture_rect_flash()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD11R,2.0X3.0*%',
		'D11*',
		'X5000Y5000D03*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- Standard polygon aperture (P) with D03 flash produces geometry.
function TestGerberCommands:test_aperture_polygon_flash()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD12P,1.0X6*%',
		'D12*',
		'X5000Y5000D03*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- Standard obround aperture (O) with D03 flash produces geometry.
function TestGerberCommands:test_aperture_obround_flash()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD13O,2.0X4.0*%',
		'D13*',
		'X5000Y5000D03*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- D02 move followed by G01 linear D01 draw produces a stroked contour.
function TestGerberCommands:test_draw_contour_d01_d02()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD10C,0.5*%',
		'D10*',
		'X0Y0D02*',
		'G01*',
		'X5000Y0D01*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- G02 clockwise circular interpolation with I/J offsets produces geometry.
function TestGerberCommands:test_g02_circular_arc_cw()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD10C,0.5*%',
		'D10*',
		'X0Y0D02*',
		'G02*',
		'X2000Y0I1000J0D01*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- G03 counter-clockwise circular interpolation with I/J offsets produces geometry.
function TestGerberCommands:test_g03_circular_arc_ccw()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD10C,0.5*%',
		'D10*',
		'X0Y0D02*',
		'G03*',
		'X2000Y0I1000J0D01*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- G36/G37 region fill with draw polarity adds a filled polygon.
function TestGerberCommands:test_g36_g37_region_draw()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'G36*',
		'X0Y0D02*',
		'X10000Y0D01*',
		'X10000Y10000D01*',
		'X0Y10000D01*',
		'X0Y0D01*',
		'G37*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- G36/G37 region with clear polarity subtracts geometry from the canvas.
function TestGerberCommands:test_g36_g37_region_clear()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'G36*',
		'X0Y0D02*',
		'X10000Y0D01*',
		'X10000Y10000D01*',
		'X0Y10000D01*',
		'X0Y0D01*',
		'G37*',
		'%LPC*%',
		'G36*',
		'X2000Y2000D02*',
		'X8000Y2000D01*',
		'X8000Y8000D01*',
		'X2000Y8000D01*',
		'X2000Y2000D01*',
		'G37*',
		'M02*',
	}))
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- %AM* registers an aperture macro definition.
function TestGerberCommands:test_am_macro_aperture()
	local parser = h.parse_gerber_lines(h.gerber_preamble({
		'%AMTESTMAC*1,0,1.0,0.0,0.0*%',
		'M02*',
	}))
	lu.assertNotNil(parser._aperture_macroses['TESTMAC'])
end

-- %ADD* with a macro aperture must propagate the parser logger into built instances.
function TestGerberCommands:test_am_macro_ad_aperture()
	local gerber_parser = require 'gerber.parser'
	local parser = gerber_parser.new()
	function parser:log_info() end
	function parser:log_error() end
	for _, line in ipairs(h.gerber_preamble({
		'%AMTESTMAC*1,0,1.0,0.0,0.0*%',
		'%ADD20TESTMAC,1.0X1.0*%',
		'D20*',
		'X5000Y5000D03*',
		'M02*',
	})) do
		parser:parse(line)
	end
	local canvas = parser:finish()
	lu.assertNotNil(parser._apertures[20])
	lu.assertEquals(parser._apertures[20]._logger, parser)
	local stats = h.geom_stats(canvas)
	lu.assertTrue(stats.polygons >= 1)
end

-- %AM* outline primitive applies its rotation parameter (here the macro variable
-- $1, set to 180 by %ADD%) around the macro origin.
function TestGerberCommands:test_am_macro_outline_rotation()
	local _, canvas = h.parse_gerber_lines(h.gerber_preamble({
		'%AMFREEPOLY*4,1,6,1.0,0.0,0.5,-0.75,-0.5,-0.75,-0.5,0.75,0.5,0.75,1.0,0.0,1.0,0.0,$1*%',
		'%ADD20FREEPOLY,180.0*%',
		'D20*',
		'X0Y0D03*',
		'M02*',
	}))
	local min_x, min_y, max_x, max_y
	for _, polygon in ipairs(canvas:export(1.0)) do
		for _, point in ipairs(polygon) do
			min_x = math.min(min_x or point[1], point[1])
			min_y = math.min(min_y or point[2], point[2])
			max_x = math.max(max_x or point[1], point[1])
			max_y = math.max(max_y or point[2], point[2])
		end
	end
	lu.assertEquals(min_x, -10000)
	lu.assertEquals(max_x, 5000)
	lu.assertEquals(min_y, -7500)
	lu.assertEquals(max_y, 7500)
end

-- %MI* applies axis mirroring transforms.
function TestGerberCommands:test_mi_mirror()
	local parser = h.parse_gerber_lines(h.gerber_preamble({
		'%MIA1B0*%',
		'M02*',
	}))
	lu.assertEquals(parser._scale_x, -1)
	lu.assertEquals(parser._scale_y, 1)
end

-- %OF* applies coordinate offsets in internal units.
function TestGerberCommands:test_of_offset()
	local parser = h.parse_gerber_lines(h.gerber_preamble({
		'%OFA1.0B2*%',
		'M02*',
	}))
	lu.assertEquals(parser._offset_x, 10000)
	lu.assertEquals(parser._offset_y, 20000)
end

-- X-only and Y-only coordinate blocks update position incrementally.
function TestGerberCommands:test_split_xy_lines()
	local parser = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD10C,1.0*%',
		'D10*',
		'X1000D01*',
		'Y2000D01*',
		'M02*',
	}))
	lu.assertEquals(parser._current_pos[1], 1000)
	lu.assertEquals(parser._current_pos[2], 2000)
end

-- polygons() exports parsed geometry as scaled coordinate arrays.
function TestGerberCommands:test_polygons_export()
	local parser, _ = h.parse_gerber_lines(h.gerber_preamble({
		'%ADD10C,1.0*%',
		'D10*',
		'X5000Y5000D03*',
		'M02*',
	}))
	local polys = parser:polygons(1.0)
	lu.assertTrue(#polys >= 1)
	lu.assertTrue(#polys[1] >= 3)
	lu.assertIsNumber(polys[1][1][1])
	lu.assertIsNumber(polys[1][1][2])
end

-- Unknown G-codes are rejected with an error.
function TestGerberCommands:test_error_unknown_gcode()
	h.assert_parse_error(function()
		h.parse_gerber_lines(h.gerber_preamble({ 'G99*' }))
	end, 'unknown function code')
end

-- D03 flash without a selected aperture is rejected with an error.
function TestGerberCommands:test_error_missing_aperture()
	h.assert_parse_error(function()
		h.parse_gerber_lines(h.gerber_preamble({
			'X1000Y1000D03*',
		}))
	end, 'current aperture')
end
