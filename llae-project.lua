-- project .
project 'gerber-parser'
-- @modules@
module 'llae'
module 'premake-ecc'
module 'luaunit'
self_module 'gerber-parser'
-- @lock@
lock_module{"llae","93884b3996abc71cc183e2406390552b9abbc721"}
-- @endlock@
	
exe_command{
	name = 'tests',
	args = {
		'--dev',
		'--main=tests/main.lua'
	}
}