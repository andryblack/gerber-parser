local class = require 'llae.class'
local log = require 'llae.log'

local Geometry = require 'gerber.geom.geometry'

local Aperture = class(nil,'gerber.Aperture')

local function parse_params( data )
	local r = {}
	for p in string.gmatch(data, '([%.%d]+)X?') do
		table.insert(r,tonumber(p))
	end
	return r
end 

function Aperture:_init( logger )
	self._logger = logger
end

function Aperture:log_info(...)
	if self._logger then
		self._logger:log_info('[Apperture]',...)
	else
		log.info('[Apperture]',...)
	end
end

function Aperture:log_error(...)
	if self._logger then
		self._logger:log_error('[Apperture]',...)
	else
		log.error('[Apperture]',...)
	end
end


function Aperture:draw_contour( canvas, contour )
	error('pure virtual aperture call')
end
function Aperture:flash( canvas, contour )
	error('pure virtual aperture call')
end


local ApertureCircle = class(Aperture,'gerber.ApertureCircle')

function ApertureCircle:_init( logger, diameter, hole )
	ApertureCircle.baseclass._init(self,logger)
	self._diameter = diameter
	self._hole = hole
end

function ApertureCircle:draw_contour( canvas, contour )
	self:log_info('draw circle contour',self._diameter)
	local g = contour:build_buffer(self._diameter)
	canvas:union(g,true)
	return canvas
end
function ApertureCircle:flash( canvas, x, y )
	--print('circle flash: ',x,y,self._diameter)
	local g = Geometry.new_circle(x,y,self._diameter / 2)
	--print(g:dump())
	canvas:union(g,true)
	return canvas
end


function Aperture.new_std_C( logger, data , s)
	local p = parse_params(data)
	if not p[1] then
		error('C need diameter')
	end
	return ApertureCircle.new(logger, p[1]*s,p[2] and p[2]*s)
end

local AperturePolygon = class(Aperture,'gerber.AperturePolygon')

function AperturePolygon:_init( logger, diameter, vertices, rot, hole )
	AperturePolygon.baseclass._init(self,logger)
	self._diameter = diameter
	self._vertices = vertices
	self._rot = rot
	self._hole = hole
end
function AperturePolygon:draw_contour( canvas, contour )
	error('draw polygon not supported')
	return canvas
end

function AperturePolygon:flash( canvas, x , y )
	--print('circle flash: ',x,y,self._diameter)
	local g = Geometry.new_circle(x,y,self._diameter / 2,self._vertices,self._rot)
	--print(g:dump())
	canvas:union(g,true)
	return canvas
end

function Aperture.new_std_P( logger, data , s)
	local p = parse_params(data)
	if not p[1] then
		error('P need Outer diameter')
	end
	if not p[2] then
		error('P need Number of vertices')
	end
	return AperturePolygon.new(logger, p[1]*s,p[2],p[3],p[4] and p[4]*s)
end

local ApertureRectangle = class(Aperture,'gerber.ApertureRectangle')

function ApertureRectangle:_init( logger, w,h , hole )
	ApertureRectangle.baseclass._init(self,logger)
	self._w = w
	self._h = h
	self._hole = hole
end

function ApertureRectangle:draw_contour( canvas, contour )
	error('draw rectangle not supported')
	return canvas
end

function ApertureRectangle:flash( canvas, x, y )
	local w = self._w
	local h = self._h
	local g = Geometry.new_polygon{
		{x-w/2,y-h/2},
		{x+w/2,y-h/2},
		{x+w/2,y+h/2},
		{x-w/2,y+h/2},
		
	}
	canvas:union(g,true)
	return canvas
end


function Aperture.new_std_R( logger, data , s)
	local p = parse_params(data)
	if not p[1] then
		error('P need X size')
	end
	if not p[2] then
		error('P need Y size')
	end
	return ApertureRectangle.new(logger, p[1]*s,p[2]*s,p[3] and p[3]*s)
end


local ApertureObround = class(Aperture,'gerber.ApertureObround')

function ApertureObround:_init( logger, x, y, hole )
	ApertureObround.baseclass._init(self,logger)
	self._x = x
	self._y = y
	self._hole = hole
end

function ApertureObround:draw_contour( canvas, contour )
	error('only flash supported for Obround')
	return canvas
end
function ApertureObround:flash( canvas, x, y )
	--print('circle flash: ',x,y,self._diameter)
	if self._x < self._y then
		local g1 = Geometry.new_circle(x,y+self._y/2-self._x/2,self._x / 2)
		local g2 = Geometry.new_circle(x,y-self._y/2+self._x/2,self._x / 2)
		local l = Geometry.new_line(x,y+self._y/2-self._x/2,x,y-self._y/2+self._x/2,self._x )
		g2:union(l,true)
		g2:union(g1,true)
		--print(g:dump())
		canvas:union(g2,true)
	else
		local g1 = Geometry.new_circle(x+self._x/2-self._y/2,y,self._y / 2)
		local g2 = Geometry.new_circle(x-self._x/2+self._y/2,y,self._y / 2)
		g2:union(g1,true)
		--print(g:dump())
		local l = Geometry.new_line(x+self._x/2-self._y/2,y,x-self._x/2+self._y/2,y,self._y )
		g2:union(l,true)
		canvas:union(g2,true)
	end
	

	return canvas
end

function Aperture.new_std_O( logger, data , s)
	local p = parse_params(data)
	if not p[1] then
		error('O need X size')
	end
	if not p[2] then
		error('O need Y size')
	end
	return ApertureObround.new(logger, p[1]*s,p[2]*s,p[3] and p[3]*s)
end

local ApertureMacros = class(Aperture,'gerber.ApertureMacros')

ApertureMacros._primitives = {}

ApertureMacros._primitives[1] = function(self,data) 
	local exp,dia,x,y = string.match(data,'^([01]),([^,]+),([^,]+),([^,]+)')
	if not exp then
		error('invalid circle data ' .. data)
	end
	x = self:parse_args(x,'x')
	y = self:parse_args(y,'y')
	dia = self:parse_args(dia,'dia')
	--print('circle',x,y,dia)
	if not self._canvas then
		self._canvas = Geometry.new_circle(x*self._s,y*self._s,dia*self._s / 2, num, angle)
	else
		self._canvas:union( Geometry.new_circle(x*self._s,y*self._s,dia*self._s / 2, num, angle ), true )
	end
end

ApertureMacros._primitives[4] = function(self,data) 
	local exp,cnt,x,y,tail = string.match(data,'^([01]),([%d.]+),([^,]+),([^,]+),(.+)')
	if not exp then
		error('invalid outline data ' .. data)
	end
	x = self:parse_args(x,'x')
	y = self:parse_args(y,'y')
	
	local poly = {{x*self._s,y*self._s}}
	cnt = tonumber(cnt)
	for i=1,cnt do
		x,y,tail = string.match(tail,'^([^,]+),([^,]+),(.+)')
		if not x then
			error('invalid outline data ' .. data .. ' at coord ' .. i)
		end
		x = self:parse_args(x,'x')
		y = self:parse_args(y,'y')
		table.insert(poly,1,{x*self._s,y*self._s})
	end
	-- The last parameter is the rotation angle around the macro origin, in
	-- degrees counterclockwise. It can be a macro variable (KiCad writes "$1").
	local angle = tonumber(self:parse_args(tail,'angle')) or 0
	if angle ~= 0 then
		local a = angle * math.pi / 180
		local s,c = math.sin(a),math.cos(a)
		for _,p in ipairs(poly) do
			p[1],p[2] = p[1]*c - p[2]*s, p[1]*s + p[2]*c
		end
	end

	--print('circle',x,y,dia)
	if not self._canvas then
		self._canvas = Geometry.new_polygon(poly)
	else
		self._canvas:union( Geometry.new_polygon(poly), true )
	end
end

ApertureMacros._primitives[5] = function(self,data) 
	local exp,num,x,y,dia,angle = string.match(data,'^([01]),([%d.]+),([%d.-]+),([%d.-]+),([%d.%-xX$]+),([%d.-]+)')
	if not exp then
		error('invalid polygonn data ' .. data)
	end
	x = tonumber(x)
	y = tonumber(y)
	dia = self:parse_args(dia,'dia')
	num = tonumber( num )
	angle = tonumber( angle )
	--print('circle',x,y,dia)
	if not self._canvas then
		self._canvas = Geometry.new_circle(x*self._s,y*self._s,dia*self._s / 2)
	else
		self._canvas:union( Geometry.new_circle(x*self._s,y*self._s,dia*self._s / 2) , true )
	end
end

ApertureMacros._primitives[20] = function(self,data) 
	-- MACRO1*21,1,$1,$2,0,0,$3*%
	local exp,w,sx,sy,ex,ey = string.match(data,'^([01]),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+)')
	if not exp then
		error('invalid Vector Line data ' .. data)
	end
	w = self:parse_args(w,'w')
	sx = self:parse_args(sx,'sx')
	sy = self:parse_args(sy,'sy')
	ex = self:parse_args(ex,'ex')
	ey = self:parse_args(ey,'ey')
	--print('rect',x,y,w,h,r)
	if not self._canvas then
		self._canvas = Geometry.new_line(sx*self._s,sy*self._s,ex*self._s,ey*self._s,w*self._s)
	else
		self._canvas:union( Geometry.new_line(sx*self._s,sy*self._s,ex*self._s,ey*self._s,w*self._s) )
	end
end


ApertureMacros._primitives[21] = function(self,data) 
	local exp,w,h,x,y,r = string.match(data,'^([01]),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+)')
	if not exp then
		error('invalid Center Line data "' .. data .. '"')
	end
	w = self:parse_args(w,'w')
	h = self:parse_args(h,'h')
	x = self:parse_args(x,'x')
	y = self:parse_args(y,'y')
	r = self:parse_args(r,'r')
	--print('rect',x,y,w,h,r)
	if not self._canvas then
		self._canvas = Geometry.new_rect(x*self._s,y*self._s,w*self._s,h*self._s,r)
	else
		self._canvas:union( Geometry.new_rect(x*self._s,y*self._s,w*self._s,h*self._s,r) )
	end
end

function ApertureMacros:flash( canvas, x, y )
	--
	-- self._canvas = nil
	-- for _,v in ipairs(self._commands) do
	-- 	self:primitive(v[1],v[2])
	-- end
	canvas:union(self._canvas:translate(x,y))
	return canvas
end

function ApertureMacros:rebuild()
	self._canvas = nil
	for _,v in ipairs(self._commands) do
		self:primitive(v[1],v[2])
	end
end

function ApertureMacros:apply_args(data)
	self:log_info('ApertureMacros: apply_args', data)
	self._args = {}
	while true do
		local val,tail = string.match(data,'^([^Xx]+)[Xx](.+)')
		if not val then
			table.insert(self._args,data)
			self:log_info('added arg',#self._args,data)
			break
		else
			table.insert(self._args,val)
			self:log_info('added arg',#self._args,val)
			data = tail
		end
	end
end

function ApertureMacros:build( data )
	local res = ApertureMacros.new(self._logger, self._s)
	res:apply_args(data)
	res._commands = self._commands
	res:rebuild()
	return res
end

function ApertureMacros:parse_args( str, name )
	local const,arg = string.match(str,'([%d.-]+)[Xx](%$%d+)')
	if const then
		self:log_info('found variable')
		return tostring(const)
	end
	local positioned = string.match(str,'^%$(%d)$')
	if positioned then
		if self._args then
			local val = self._args[tonumber(positioned)] or '0'
			self:log_info('apply positioned arg ',positioned,'->',val)
			return tonumber(val)
		end
		self:log_info('found positioned argument')
		return tonumber(positioned)
	else
		positioned = string.match(str,'%$(%d)')
		if positioned then
			local instr = str
			if self._args then
				for i,val in ipairs(self._args) do
					str = string.gsub(str,'%$(%d)',function(arg)
						local val = self._args[tonumber(arg)] or 0
						self:log_info('replace',arg,val)
						return val
					end)
				end
				self:log_info('eval',str)
				local func,err = load('return ' .. str ,'eval','t')
				if func then
					local res,err_val = pcall(func)
					if res and err_val then
						self:log_info('evaluated arg',instr,err_val)
						return err_val
					else
						self:log_info('pcall failed',err_val)
					end
				else
					self:log_info('load failed',err)
				end
			end
			self:log_info('found positioned argument')
			return tonumber(positioned)
		end
	end
	return tonumber(str)
end

function ApertureMacros:_init( logger, s )
	ApertureMacros.baseclass._init(self,logger)
	self._s = s
	self._commands = {}
end

function ApertureMacros:primitive( code, data )
	if not ApertureMacros._primitives[code] then
		error('unknown primitive code ' .. code)
	end
	ApertureMacros._primitives[code](self,data)
end
function Aperture.macros( logger, blocks , s)
	local m = ApertureMacros.new(logger, s)
	for i=2,#blocks do
		local block = blocks[i]
		local code,tail = string.match(block,'^(%d+),(.+)$')
		if code then
			table.insert(m._commands,{tonumber(code),tail})
			m:primitive(tonumber(code),tail)
		else
			if string.match(block,'^0%s.*$') then
				m:log_info('comment',block)
			else
				error('unexpeced macro data block [' .. tostring(block) .. ']')
			end
			
		end
	end
	return m
end

return Aperture
