
package.path = 'scripts/?.lua;build/scripts/?.lua'

local lu = require 'luaunit'
local log = require 'llae.log'

if args.verbose then
	lu:setVerbosity(lu.VERBOSITY_VERBOSE)
else
	log.redirect('build/test.log.txt',true)
end

local bypassargs = {}
local i = 1
while args[i] do
	bypassargs[i] = args[i]
	i = i + 1
end


local async = require 'llae.async'
local fs = require 'llae.fs'
local path = require 'llae.path'
local llae = require 'llae'
async.run(function()
	package.path = package.path .. ';./?.lua'
	for _,v in ipairs(fs.scanfiles_r('tests')) do
		local filename = path.basename(v)
		if path.extension(v)=='lua' and filename:sub(1,5) == 'test_' then
			log.debug('found file',v)
			dofile(path.join('tests',v))
		end
	end
	local before_tests = llae.get_stack()
	local res = lu.LuaUnit.run(table.unpack(bypassargs))
	assert(before_tests == llae.get_stack())
	os.exit( res )
end)