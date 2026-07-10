local lu = require 'luaunit'
local fs = require 'llae.fs'
local path = require 'llae.path'
local log = require 'llae.log'
local gerber_parser = require 'gerber.parser'


TestParseGerber = {}

local files = {
	'Gerber_TopSilkscreenLayer.GTO',
	'Gerber_TopLayer.GTL',
	'Gerber_BottomLayer.GBL'
}

for _,v in ipairs(files) do

	local name = 'test_' .. string.gsub(v,'%.','_')
	TestParseGerber[name] = function()
		local parser = gerber_parser.new()
		local plog = {}
		function parser:log_info(...)
			table.insert(plog,table.concat(table.pack(...),'\t'))
		end
		local data = tostring(fs.load_file(path.join('tests','data',v)))
		local pos = 1
		while true do
			local npos = data:find('\n',pos,true)
			if not npos then
				parser:parse(tostring(data:sub(pos)))
				break
			end
			parser:parse(tostring(data:sub(pos,npos-1)))
			pos = npos + 1
			--log.debug(pos)
		end
		parser:finish()
	end

end