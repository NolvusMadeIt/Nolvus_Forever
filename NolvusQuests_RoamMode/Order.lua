














local ns = NolvusQuests
local Order = {}
ns.FreeOrder = Order

local ipairs, pairs, type = ipairs, pairs, type
local floor, min, max, sort, remove, insert = math.floor, math.min, math.max, table.sort, table.remove, table.insert

local RUN = 7
Order.RUN = RUN
local CROSS = ns.TRAVEL_CROSS_CONTINENT or 3600







Order.EFFORT = {
	monster = { 23, 30, 36, 43, 45, 48 },
	item = { 36, 53, 56, 61, 59, 67 },
	other = 12,
	start = 15,
	ready = 6,
}



Order.NEAR = { yards = 150, bonus = 10, max = 3, ready = 6 }





Order.HOLD = { share = 1.2, seconds = 6 }







Order.BALANCED = {


	xp = 500,


	ready = 6,



	shareYards = 150,
	share = 0.35,
	shareMax = 3,


	started = 0.15,



	way = 0.25,
	wayYards = 150,
	wayDetour = 1.25,
	waySlack = 20,



	walk = 2,



	here = 45,
	leave = 4,
}




function Order.Effort(lines, ready, level)
	local E = Order.EFFORT
	if ready then return E.ready end
	local band = min(6, max(1, floor((level or 1) / 10) + 1))
	local s = E.start
	for _, line in ipairs(lines or {}) do
		if not line.finished then
			local left = max(1, (line.numRequired or 1) - (line.numFulfilled or 0))
			local per = E[line.type]
			s = s + left * (type(per) == "table" and per[band] or E.other)
		end
	end
	return s
end

local function tierOf(r)
	if not r.place or not r.travel or r.travel >= CROSS then return 2 end
	return r.hard and 1 or 0
end

local function before(a, b)
	if a.tier ~= b.tier then return a.tier < b.tier end
	if a.score ~= b.score then return a.score < b.score end
	return a.quest < b.quest
end



local function shares(a, b, yards, dist)
	if a.mobs and b.mobs then
		for k in pairs(a.mobs) do
			if b.mobs[k] then return true end
		end
	end
	if not a.place then return false end
	for _, p in ipairs(b.open or {}) do
		local d = dist(a.place, p)
		if d and d * RUN <= yards then return true end
	end
	return false
end




local function balanced(rows, dist)
	local B = Order.BALANCED
	local xps = {}
	for _, r in ipairs(rows) do
		if r.xp and r.xp > 0 then xps[#xps + 1] = r.xp end
	end
	sort(xps)
	local fill = #xps > 0 and xps[floor((#xps + 1) / 2)] or B.xp

	local stops = {}
	for _, r in ipairs(rows) do
		if r.ready and r.ender then
			local s = stops[r.ender]
			if not s then
				s = { n = 0, xp = 0, row = r }
				stops[r.ender] = s
			end
			s.n, s.xp = s.n + 1, s.xp + (r.xp or fill)
			if r.travel and (not s.row.travel or r.travel < s.row.travel) then s.row = r end
		end
	end
	local here = 0
	for _, o in ipairs(rows) do
		if not o.ready and o.travel and o.travel <= B.here then here = here + 1 end
	end
	for _, r in ipairs(rows) do
		local b = { gain = r.xp or fill, work = r.effort or 0, share = 0, way = false, stop = 1, leave = 0 }
		r.bal = b
		if r.ready then
			local s = r.ender and stops[r.ender]
			if s then b.gain, b.work, b.stop = s.xp, B.ready * s.n, s.n end
		else
			for _, o in ipairs(rows) do
				if o ~= r and not o.ready and shares(r, o, B.shareYards, dist) then
					b.share = b.share + 1
					if b.share >= B.shareMax then break end
				end
			end
			b.started = r.started and true or false
		end
		if r.place and r.travel then
			for key, s in pairs(stops) do
				local at = s.row
				if s.n >= 2 and key ~= r.ender and at.place and at.travel then
					local d = dist(at.place, r.place)
					if d and (d * RUN <= B.wayYards or at.travel + d <= r.travel * B.wayDetour + B.waySlack) then
						b.way = true
						break
					end
				end
			end
		end
		b.mult = 1 + B.share * b.share + (b.started and B.started or 0) + (b.way and B.way or 0)
		local t = r.travel
		local others = here - ((not r.ready and t and t <= B.here) and 1 or 0)
		if t and t > B.here and others > 0 then b.leave = t * B.leave end
	end
end



local function rateOf(r, travel, first)
	local b = r.bal
	return b.gain * b.mult * 60 / max(1, travel * Order.BALANCED.walk + b.work + (first and b.leave or 0))
end



local function lookahead(rows, dist)
	local B = Order.BALANCED
	for _, r in ipairs(rows) do
		local b, t = r.bal, r.travel or CROSS
		local best = b.rate
		if r.place then
			for _, o in ipairs(rows) do
				if o ~= r and o.tier == r.tier and o.place then
					local d = dist(r.place, o.place) or CROSS
					local v = (b.gain * b.mult + o.bal.gain * o.bal.mult) * 60 / max(1, (t + d) * B.walk + b.work + o.bal.work + b.leave)
					if v > best then best = v end
				end
			end
		end
		b.ahead = best
	end
	for _, r in ipairs(rows) do
		r.bal.rate = r.bal.ahead
		r.score = -r.bal.rate
	end
end









function Order.Sort(rows, rule, pin, last, dist)
	local N = Order.NEAR
	if rule == "balanced" then balanced(rows, dist) end
	local minTravel = {}
	for _, r in ipairs(rows) do
		r.tier = tierOf(r)
		local near = 0
		for _, o in ipairs(rows) do
			if o ~= r and r.place and o.place then
				local d = dist(r.place, o.place)
				if d and d * RUN <= N.yards then near = near + 1 end
			end
		end
		local t = r.travel or CROSS
		r.rate = (r.xp or 0) * 60 / max(1, t + (r.effort or 0))
		if rule == "xp" then

			r.score = -r.rate
		elseif rule == "balanced" then
			r.bal.rate = rateOf(r, t, true)
			r.score = -r.bal.rate
		else
			r.score = max(1, t - min(near, N.max) * N.bonus - (r.ready and N.ready or 0))
		end
		if not minTravel[r.tier] or t < minTravel[r.tier] then minTravel[r.tier] = t end
	end
	if rule == "balanced" then lookahead(rows, dist) end
	sort(rows, before)
	local best = rows[1]
	if best then
		best.held = nil
		best.nearest = (best.travel or CROSS) <= minTravel[best.tier] + 5
	end
	if best and last and best.quest ~= last then
		for i, r in ipairs(rows) do
			if r.quest == last and r.tier == best.tier then
				local holds
				if rule == "near" then
					holds = r.score <= best.score * Order.HOLD.share + Order.HOLD.seconds
				else
					holds = -r.score * Order.HOLD.share + 1 >= -best.score
				end
				if holds then
					remove(rows, i)
					insert(rows, 1, r)
					r.held = true
					r.nearest = (r.travel or CROSS) <= minTravel[r.tier] + 5
				end
				break
			end
		end
	end
	if rule ~= "xp" then


		local out, left = { rows[1] }, {}
		for i = 2, #rows do left[#left + 1] = rows[i] end
		while #left > 0 do
			local prev, bi, bv = out[#out], nil, nil
			for i, r in ipairs(left) do
				local d = (prev.place and r.place) and dist(prev.place, r.place) or CROSS
				local v = d
				if rule == "balanced" then v = -rateOf(r, d) end
				local b = left[bi]
				if not bi or r.tier < b.tier or (r.tier == b.tier and (v < bv or (v == bv and r.quest < b.quest))) then
					bi, bv = i, v
				end
			end
			out[#out + 1] = remove(left, bi)
		end
		rows = out
	end
	if pin then
		for i, r in ipairs(rows) do
			if r.quest == pin then
				remove(rows, i)
				insert(rows, 1, r)
				break
			end
		end
	end
	return rows
end







function Order.Why(rows, rule, pin)
	local r = rows[1]
	if not r then return {} end
	if pin and r.quest == pin then return { { key = "pinned" } } end
	local list = {}
	local function add(key, strength, n) list[#list + 1] = { key = key, s = strength, n = n } end
	local B = Order.BALANCED
	local b = rule == "balanced" and r.bal or nil
	if b then
		if b.stop >= 2 then add("stop", B.share * b.stop, b.stop) elseif r.ready then add("ready", 0.3) end
		if b.share > 0 then add("shared", B.share * b.share, b.share + 1) end
		if b.way then add("way", B.way) end
		if b.started then add("started", B.started) end
	end
	local function rate(x)
		if b then return x.bal and x.bal.rate or 0 end
		return x.rate or 0
	end
	local topRate = true
	for i = 2, #rows do
		if rows[i].tier == r.tier and rate(rows[i]) > rate(r) then topRate = false end
	end
	if r.nearest then add("nearest", rule == "near" and 1 or 0.1) end
	if topRate and rate(r) > 0 then add("xp", rule == "xp" and 1 or 0.05) end
	if r.held and #list == 0 then add("held", 0) end

	for i, e in ipairs(list) do e.i = i end
	sort(list, function(a, c)
		if a.s ~= c.s then return a.s > c.s end
		return a.i < c.i
	end)
	local out = {}
	for i = 1, min(3, #list) do out[i] = { key = list[i].key, n = list[i].n } end
	return out
end
