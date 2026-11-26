local ADDON, ns = ...
local Nav = ns.Nav
if not Nav then return end

local floor, sqrt, cos, sin, pi, max, min, ceil = math.floor, math.sqrt, math.cos, math.sin, math.pi, math.max, math.min, math.ceil

local Objective = {}
Nav.objective = Objective

local LOOK = 1
local MOVED = 8        -- inside the area: check again after this many yards
local MISSED = 32      -- no area found: look again after this many yards
local RELOOK = 60      -- outside the area: the aim stays put until you have moved this far...
local BETTER = 30      -- ...and a new look only wins when its point is this much nearer
local NEAR = 15        -- close to the aimed edge: look again so stepping in is seen
local STEP = 8
local PAST = 40
local REACH = 400
local PROBES = 2500

local probe
local probeMap
local last
local ticker

local function secret(v)
	return v ~= nil and issecretvalue ~= nil and issecretvalue(v) and true or false
end

local function getProbe()
	if probe ~= nil then return probe or nil end
	local okMake, f = pcall(CreateFrame, "QuestPOIFrame", nil, UIParent)
	if not (okMake and f and f.DrawBlob and f.UpdateMouseOverTooltip and f.SetMapID) then
		probe = false
		return nil
	end
	f:SetSize(256, 256)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	f:SetFrameStrata("BACKGROUND")
	f:EnableMouse(false)
	if f.SetFillAlpha then f:SetFillAlpha(0) end
	if f.SetBorderAlpha then f:SetBorderAlpha(0) end
	f:SetAlpha(0)
	f:Show()
	probe = f
	return f
end

local function openQuest(t)
	if not t then return nil end
	local kind = t.kind
	if kind == "accept" or kind == "turnin" or kind == "manual" or kind == "hearth" or kind == "fly" then return nil end
	if t.area then return nil end
	if t.point then return nil end
	local q = t.quest
	if not q and t.kind == "tracked" and type(t.key) == "string" and t.key:sub(1, 1) == "s" then q = t.trackedQuest end
	if type(q) ~= "number" or q <= 0 then return nil end
	local QL = C_QuestLog
	if not (QL and QL.GetLogIndexForQuestID) then return nil end
	local okIdx, idx = pcall(QL.GetLogIndexForQuestID, q)
	if not okIdx or idx == nil or secret(idx) then return nil end
	if QL.IsComplete then
		local okDone, done = pcall(QL.IsComplete, q)
		if okDone and done == true then return nil end
	end
	return q
end

-- Scans rings around the player; on each ring the probes start toward the step's point (heading
-- angle `toward`) and fan out both ways, so the first hit is the area's edge on the way there.
local function nearest(f, q, map, px, py, reach, toward)
	local C = ns.Compat
	local c0, wx0, wy0 = C.MapToWorld(map, px, py)
	local c1, wx1, wy1 = C.MapToWorld(map, px + 1, py)
	local c2, wx2, wy2 = C.MapToWorld(map, px, py + 1)
	if not (c0 and c1 and c2) then return nil end
	local ydx = sqrt((wx1 - wx0) ^ 2 + (wy1 - wy0) ^ 2)
	local ydy = sqrt((wx2 - wx0) ^ 2 + (wy2 - wy0) ^ 2)
	if ydx <= 0 or ydy <= 0 then return nil end
	local function covers(x, y)
		if x < 0 or x > 100 or y < 0 or y > 100 then return false end
		local okHit, hitQ = pcall(f.UpdateMouseOverTooltip, f, x / 100, y / 100)
		return okHit and hitQ ~= nil and not secret(hitQ) and hitQ == q
	end
	if covers(px, py) then return px, py, true end
	local tested = 1
	local r = STEP
	while r <= reach and tested < PROBES do
		local n = max(8, ceil(2 * pi * r / STEP))
		local best, bx, by
		for k = 0, n - 1 do
			local j = (k % 2 == 1) and (k + 1) / 2 or -k / 2
			local a = (toward or 0) + 2 * pi * j / n
			local x, y = px + r * cos(a) / ydx, py + r * sin(a) / ydy
			tested = tested + 1
			if covers(x, y) then
				best, bx, by = true, x, y
				break
			end
		end
		if best then return bx, by, false end
		r = r + STEP
	end
	return nil
end

local function drop()
	if Nav.Aimed() then Nav.SetAim(nil) end
end

-- The heading from the player toward the step's point, in the ring's map-axis angles.
local function headingTo(map, px, py, wx, wy, tx, ty)
	local C = ns.Compat
	local c0, x0, y0 = C.MapToWorld(map, px, py)
	local c1, x1, y1 = C.MapToWorld(map, px + 1, py)
	local c2, x2, y2 = C.MapToWorld(map, px, py + 1)
	if not (c0 and c1 and c2) then return nil end
	local ax, ay = x1 - x0, y1 - y0
	local bx, by = x2 - x0, y2 - y0
	local la, lb = sqrt(ax * ax + ay * ay), sqrt(bx * bx + by * by)
	if la <= 0 or lb <= 0 then return nil end
	local dx, dy = tx - wx, ty - wy
	local u, v = (dx * ax + dy * ay) / la, (dx * bx + dy * by) / lb
	if u == 0 and v == 0 then return nil end
	return math.atan2(v, u)
end

-- What the quest's objectives read now; the area is looked at again only when this changes.
local function progress(q)
	local QL = C_QuestLog
	if not (QL and QL.GetQuestObjectives) then return "" end
	local ok, list = pcall(QL.GetQuestObjectives, q)
	if not ok or type(list) ~= "table" then return "" end
	local out = {}
	for i, o in ipairs(list) do
		local n = o and o.numFulfilled
		if secret(n) then n = nil end
		local done = o and o.finished
		if secret(done) then done = nil end
		out[i] = tostring(n or "") .. (done and "!" or "")
	end
	return table.concat(out, ",")
end

local function look(force)
	local target = Nav.GetTarget()
	local q = ns.Get("nav.arrow") and openQuest(target)
	if not q then
		last = nil
		drop()
		return
	end
	local C = ns.Compat
	if not (C and C.GetPlayerMapPosition and C.MapToWorld) then return end
	local map, px, py = C.GetPlayerMapPosition()
	if not map then drop(); return end
	local tc, tx, ty = Nav.GetTargetWorld()
	local pc, wx, wy = C.MapToWorld(map, px, py)
	if not (tc and pc and tc == pc) then drop(); return end
	local now = GetTime()
	local keep
	if not force and last and last.target == target and last.quest == q and last.map == map then
		local lc, lx, ly = C.MapToWorld(map, last.px, last.py)
		local moved = lc == pc and sqrt((lx - wx) ^ 2 + (ly - wy) ^ 2) or math.huge
		local hc, hx, hy
		if last.hit then hc, hx, hy = C.MapToWorld(map, last.hit.x, last.hit.y) end
		local edge = hc == pc and sqrt((hx - wx) ^ 2 + (hy - wy) ^ 2) or nil
		local still
		if not last.hit then
			still = moved < MISSED
		elseif last.hit.inside then
			still = moved < MOVED
		else
			-- Locked on the edge point found: only walking a long way or reaching it looks again
			still = moved < RELOOK and not (edge and edge <= NEAR)
			if not still and edge and edge > NEAR then keep = { c = hc, x = hx, y = hy, d = edge } end
		end
		if still then
			if hc and not Nav.Aimed() then Nav.SetAim(hc, hx, hy, last.hit.inside) end
			return
		end
	end
	local f = getProbe()
	if not f then return end
	if probeMap ~= map then
		local okSet = pcall(f.SetMapID, f, map)
		if not okSet then return end
		probeMap = map
	end
	pcall(f.DrawNone, f)
	pcall(f.DrawBlob, f, q, true)
	local toPoint = sqrt((tx - wx) ^ 2 + (ty - wy) ^ 2)
	local reach = min(REACH, toPoint + PAST)
	local hx, hy, inside = nearest(f, q, map, px, py, reach, headingTo(map, px, py, wx, wy, tx, ty))
	if keep and hx and not inside then
		-- A new edge point must be clearly nearer than the one the arrow is on
		local nc, nx, ny = C.MapToWorld(map, hx, hy)
		local nd = nc == pc and sqrt((nx - wx) ^ 2 + (ny - wy) ^ 2) or math.huge
		if nd > keep.d - BETTER then hx, hy = last.hit.x, last.hit.y end
	end
	last = { target = target, quest = q, map = map, px = px, py = py, t = now, done = last and last.quest == q and last.done or progress(q),
		hit = hx and { x = hx, y = hy, inside = inside } or false }
	if hx then
		local hc, ax, ay = C.MapToWorld(map, hx, hy)
		if hc then
			Nav.SetAim(hc, ax, ay, inside)
			if ns.debug then ns.Print(("objective area of quest %d: %s"):format(q, inside and "you are in it" or ("%.0f yd away"):format(sqrt((ax - wx) ^ 2 + (ay - wy) ^ 2)))) end
			return
		end
	end
	if ns.debug then ns.Print(("objective area of quest %d: none within %.0f yd, the step's point"):format(q, reach)) end
	drop()
end

local function tick() ns.SafeCall(look, false) end

local M = {}
function M:OnTarget(target)
	last = nil
	if target and not ticker then
		ticker = ns.NewTicker(LOOK, tick)
	elseif not target and ticker then
		ticker:Cancel()
		ticker = nil
	end
	if target then ns.After(0, function() look(true) end) end
end
Nav.RegisterModule(M)

local function areaChanged() last = nil end
for _, event in ipairs({ "QUEST_POI_UPDATE", "ZONE_CHANGED_NEW_AREA" }) do
	ns.RegisterEvent(event, areaChanged)
end
-- The quest log updates often (loot, any quest); the area is looked at again only when this
-- quest's objectives moved.
ns.RegisterEvent("QUEST_LOG_UPDATE", function()
	if last and last.quest and progress(last.quest) ~= last.done then last = nil end
end)

ns.On("SETTING_CHANGED", function(path)
	if path == "nav.arrow" or path == "nav" or path == "" then last = nil end
end)
