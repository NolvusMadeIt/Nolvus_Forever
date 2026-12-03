







































local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav
local byte, floor = string.byte, math.floor
local sqrt = math.sqrt

Nav.BAKED_STRIP_YD = 2
local QXY, QZ = 0.5, 0.25

local VALUE = {}
do
	local digits = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, #digits do VALUE[byte(digits, i)] = i - 1 end
end


local SINGLE = { [25] = -3, [26] = -2, [27] = -1, [28] = 1, [29] = 2, [30] = 3 }

local leg = { xs = {}, ys = {}, zs = {}, left = {}, cls = {}, floor = {}, strip = {}, n = 0, m = 0 }
local cached
local decodes = 0

local function unzig(u)
	if u % 2 == 1 then return -(u + 1) / 2 end
	return u / 2
end


local function decode(s)
	local pos, len = 1, #s
	local function digit()
		if pos > len then return nil end
		local d = VALUE[byte(s, pos)]
		pos = pos + 1
		return d
	end
	local function nextVal()
		local v, mul = 0, 1
		while true do
			local d = digit()
			if not d then return nil end
			if d >= 32 then
				v = v + (d - 32) * mul
				mul = mul * 32
			else
				return v + d * mul
			end
		end
	end
	local function signed()
		local u = nextVal()
		return u and unzig(u)
	end
	local version = nextVal()
	if version ~= 1 and version ~= 2 then return false end
	local n = nextVal()
	if not n or n < 2 then return false end
	local xs, ys, zs, cls, fl, left, strip = leg.xs, leg.ys, leg.zs, leg.cls, leg.floor, leg.left, leg.strip
	local qx, qy, qz = 0, 0, 0
	for i = 1, n do
		local dx, dy, dz = signed(), signed(), signed()
		if not (dx and dy and dz) then return false end
		qx, qy, qz = qx + dx, qy + dy, qz + dz
		xs[i], ys[i], zs[i] = qx * QXY, qy * QXY, qz * QZ
	end
	for i = 1, n - 1 do
		local c = nextVal()
		if not c then return false end
		cls[i] = c
	end
	for i = 1, n - 1 do
		local f = 0
		if version == 2 then
			f = nextVal()
			if not f then return false end
		end
		fl[i] = f
	end
	local tail = nextVal()
	local m = nextVal()
	if not (tail and m) then return false end
	local sz = floor(zs[1] / QZ + 0.5)
	local k = 0
	while k < m do
		if version == 1 then
			local d = signed()
			if not d then return false end
			sz = sz + d
			k = k + 1
			strip[k] = sz * QZ
		else
			local d = digit()
			if not d then return false end
			if d >= 32 then
				for _ = 1, d - 31 do
					k = k + 1
					strip[k] = sz * QZ
				end
			elseif d < 25 then
				sz = sz + floor(d / 5) - 2
				k = k + 1
				strip[k] = sz * QZ
				sz = sz + d % 5 - 2
				k = k + 1
				strip[k] = sz * QZ
			else
				local c = SINGLE[d]
				if not c then
					local u = nextVal()
					if not u then return false end
					c = unzig(u)
				end
				sz = sz + c
				k = k + 1
				strip[k] = sz * QZ
			end
		end
	end
	if k ~= m or pos <= len then return false end

	left[n] = tail * QZ
	for i = n - 1, 1, -1 do
		local dx, dy, dz = xs[i + 1] - xs[i], ys[i + 1] - ys[i], zs[i + 1] - zs[i]
		left[i] = left[i + 1] + sqrt(dx * dx + dy * dy + dz * dz)
	end
	for i = n + 1, #xs do xs[i], ys[i], zs[i], left[i] = nil, nil, nil, nil end
	for i = n, #cls do cls[i] = nil end
	for i = n, #fl do fl[i] = nil end
	for i = m + 1, #strip do strip[i] = nil end
	leg.n, leg.m = n, m
	return true
end


function Nav.BakedLeg(step)
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	if not g or type(step) ~= "number" then return nil end
	local legs = rawget(g, "legs")
	if type(legs) ~= "table" then legs = ns.Guides and ns.Guides.Legs and ns.Guides.Legs(g.id) end
	local s = type(legs) == "table" and legs[step]
	if type(s) ~= "string" then return nil end
	if s ~= cached then
		cached = nil
		if not decode(s) then return nil end
		cached = s
		decodes = decodes + 1
		leg.id = decodes
	end


	local view = E.GetStepView and E.GetStepView(step, true)
	local c
	for _, gv in ipairs(view and view.goals or {}) do
		if gv.map and gv.x and gv.y then
			c = ns.Compat.MapToWorld(gv.map, gv.x, gv.y, gv.f)
			if c then break end
		end
	end
	leg.c, leg.step, leg.guide = c, step, g.id
	return leg
end
