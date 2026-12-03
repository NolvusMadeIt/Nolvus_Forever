
















































































local ADDON, ns = (...), NolvusQuests
local Nav, Strokes, Sparkle = ns.Nav, ns.RouteStrokes, ns.RouteSparkle

if not (Nav and Nav.GetRouteGeometry and Strokes) then return end

local type, ipairs, pairs, abs, cos, sin, floor, pcall = type, ipairs, pairs, math.abs, math.cos, math.sin, math.floor, pcall

local RouteLines = {}
ns.RouteLines = RouteLines



ns.RegisterDefaults("nav", { routeLines = true, lineStyle = "line", lineWidth = Strokes.LINE_WIDTH, dotColor = "route", minimapRouteAlpha = 1,
	minimapLineSize = 0.5, minimapDotsSize = 0.8, minimapSparkleSize = 1.5,


	minimapRouteSize = 1,





	walkColor = false, flightColor = false, boatColor = false, zeppelinColor = false, tramColor = false,
	worldRoute = true, worldRouteAlpha = 1, laterAlpha = Strokes.LATER_ALPHA, walkedFade = true, routeChevrons = false, flightDash = true,
	dotSize = Strokes.DOT, dotSpacing = Strokes.SPACING, drawIn = true, lineOutline = 1 })
if Sparkle then ns.RegisterDefaults("nav", Sparkle.DEFAULTS) end


local L = ns.L
RouteLines.STYLE_CHOICES = {
	{ value = "line", label = L["Line"] }, { value = "dots", label = L["Dots"] }, { value = "sparkle", label = L["Sparkles"] },
}



RouteLines.DOT_COLORS = { cyan = { 0.2, 0.9, 1 }, magenta = { 1, 0.3, 0.85 }, white = { 1, 1, 1 } }

RouteLines.MINIMAP_LIMITS = {
	minimapRouteAlpha = { 0.2, 1 }, minimapLineSize = { 0.5, 1.5 }, minimapDotsSize = { 0.5, 1.5 }, minimapSparkleSize = { 0.5, 1.5 },
}


RouteLines.SIZE_KEYS = { line = "minimapLineSize", dots = "minimapDotsSize", sparkle = "minimapSparkleSize" }

RouteLines.LOOK_LIMITS = {
	worldRouteAlpha = { 0.2, 1 }, laterAlpha = { 0, 1 }, lineOutline = { 0, 2 },
	dotSize = Strokes.DOTS, dotSpacing = Strokes.SPACINGS, lineWidth = Strokes.LINE_WIDTHS,
}

RouteLines.COLOR_KEYS = { walk = "walkColor", flight = "flightColor", boat = "boatColor", zeppelin = "zeppelinColor", airship = "zeppelinColor",
	tram = "tramColor", lift = "tramColor" }




local function splitSize()
	local nav = ns.DB().settings.nav
	if type(nav) ~= "table" or nav.minimapRouteSize == nil then return end
	for _, key in pairs(RouteLines.SIZE_KEYS) do
		if nav[key] == nil then nav[key] = nav.minimapRouteSize end
	end
	nav.minimapRouteSize = nil
end
ns.OnInit(splitSize)

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\Nav\\"
local DOT_TEXTURE = MEDIA .. "pin-fill"
local SOFT_TEXTURE = MEDIA .. "line-soft"
local UNDER_ALPHA, SOFT_ALPHA = 0.5, 0.75
local MINIMAP_LIMIT = 600
local DRIVE_INTERVAL = 0.1
local SPARKLE_TEXTURE, GLOW_TEXTURE = MEDIA .. "sparkle", MEDIA .. "glow"
local SPARKLE_INTERVAL = 1 / 30
local SPARKLE_SCAN = 4000
local PROGRESS_INTERVAL = 0.25



local STOP_MARK, GOAL_MARK, MINIMAP_GOAL = 7, 11, 10

local LIVE_REACH = 60

local JUMP = { hearth = true, teleport = true, portal = true }


local TOKEN = { walk = "arrow", flight = "success", boat = "npc", zeppelin = "place", airship = "place", tram = "object", lift = "object" }
local colors = {}
for kind in pairs(TOKEN) do colors[kind] = { 1, 1, 1 } end
local under = { 0.02, 0.03, 0.06 }


local single = {}
local palette = colors

local mmAlpha, mmSize = 1, 1

local lineStyle, lineWidth = "dots", Strokes.LINE_WIDTH



local worldAlpha, laterAlpha, outlineK = 1, Strokes.LATER_ALPHA, 1
local dotSize, dotSpacing = Strokes.DOT, Strokes.SPACING
local tailOn, chevronsOn, dashOn = true, false, true





local function keepDots()
	local db = ns.DB()
	if db.lineStyleKept then return end
	db.lineStyleKept = true
	if ns.IsNewAccount and ns.IsNewAccount() then return end
	if type(db.settings.nav) ~= "table" then db.settings.nav = {} end
	if db.settings.nav.lineStyle == nil then db.settings.nav.lineStyle = "dots" end
end
ns.OnInit(keepDots)





local paths = {}
local guesses = {}
local marks = {}
local markCount = 0
local goalC, goalX, goalY
local live, liveC, liveX, liveY = nil, nil, nil, nil
local revision = 0




local sparkling, sparkleStyle = false, nil
local runs, runFrom = {}, {}
local phase, phaseAt = 0, 0
local progressAt = 0

local function sparkleClock()
	return GetTime and GetTime() or 0
end


local function sparklePhase(now)
	return phase + (now - phaseAt) * (sparkleStyle and sparkleStyle.flow or 0)
end



local function surfaces()
	if not ns.Get("nav.routeLines") or ns.Hidden() then return false, false end
	if Nav and Nav.PinsHiddenWithGuide and Nav.PinsHiddenWithGuide() then return false, false end
	return (ns.Get("nav.worldPins") and ns.Get("nav.worldRoute") ~= false) and true or false,
		(ns.Get("nav.minimapPins") and ns.Get("nav.minimapRoute") ~= false) and true or false
end


local function nodeAt(data, c, wx, wy)
	for _, node in ipairs(data and data.taxi or {}) do
		if node.c == c and abs(node.wx - wx) < 1 and abs(node.wy - wy) < 1 then return node.id end
	end
end

local function rebuild()
	for i = #paths, 1, -1 do paths[i] = nil end
	for i = #guesses, 1, -1 do guesses[i] = nil end
	markCount, goalC, live = 0, nil, nil
	local geometry = Nav and Nav.GetRouteGeometry and Nav.GetRouteGeometry()
	local legs = type(geometry) == "table" and geometry.legs or nil
	if not legs then return end
	local data = Nav.GetTravelData and Nav.GetTravelData()
	local seenCurrent = false
	for _, leg in ipairs(legs) do
		local pts = type(leg.pts) == "table" and leg.pts or {}
		local later = seenCurrent and not leg.current
		if leg.current then seenCurrent = true end
		if RouteLines.Drawable(leg) then
			local nodes
			if leg.kind == "flight" then
				nodes = {}
				for i, p in ipairs(pts) do nodes[i] = nodeAt(data, p[1], p[2], p[3]) end
			end
			paths[#paths + 1] = Strokes.Path(leg.kind, pts, later, ns.FlightTracks, nodes, leg.straight)
		end
		local last = pts[#pts]
		if last then
			marks[markCount * 4 + 1], marks[markCount * 4 + 2], marks[markCount * 4 + 3] = last[1], last[2], last[3]
			marks[markCount * 4 + 4] = STOP_MARK
			markCount = markCount + 1
			goalC, goalX, goalY = last[1], last[2], last[3]
		end
	end
	if markCount > 0 then marks[markCount * 4] = GOAL_MARK end
	for _, p in ipairs(paths) do if p.guess then guesses[#guesses + 1] = p end end
end



local function playerPosition()
	local C = ns.Compat
	if not (C and C.GetPlayerWorldPosition) then return nil end
	local pc, px, py = C.GetPlayerWorldPosition()
	local secret = C.IsSecret
	if secret and (secret(pc) or secret(px) or secret(py)) then return nil end
	return pc, px, py
end















local JOIN_BESIDE = 15
local function joinPoint(pc, px, py)
	local W = Nav.walk
	local first = paths[1]
	local i, nx, ny = Strokes.Live(first, pc, px, py, nil, LIVE_REACH)
	local off2 = i and (nx - px) * (nx - px) + (ny - py) * (ny - py)
	if i and off2 <= JOIN_BESIDE * JOIN_BESIDE then return px, py end
	local ac, ax, ay
	if W and W.SightAim then ac, ax, ay = W.SightAim() end
	if not (ac == pc and ax) and not i and W and W.LastAim then ac, ax, ay = W.LastAim() end
	if ac == pc and ax then return ax, ay end
	return px, py
end







local function sparkleProgress()
	for i = 1, #runs do runFrom[i] = 0 end
	local first = runs[1]
	if not (first and not first.later) then return end
	local pc, px, py = playerPosition()
	if not pc then return end
	local along, off = Sparkle.Nearest(first, pc, px, py)
	if along and off <= LIVE_REACH then runFrom[1] = along end
end



local function limited(key, ranges)
	local range, v = (ranges or RouteLines.MINIMAP_LIMITS)[key], tonumber(ns.Get("nav." .. key))
	if not v then v = tonumber(ns.GetDefault("nav." .. key)) or 1 end
	return v < range[1] and range[1] or v > range[2] and range[2] or v
end


local function ownColor(key)
	local c = key and ns.Get("nav." .. key)
	if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then return c end
end

local function restyle()
	mmAlpha = limited("minimapRouteAlpha")
	local tint = not ownColor("walkColor") and RouteLines.DOT_COLORS[ns.Get("nav.dotColor")]
	if tint then


		for kind in pairs(TOKEN) do single[kind] = kind == "walk" and tint or colors[kind] end
		palette = single
	else
		palette = colors
	end

	local style = ns.Get("nav.lineStyle")
	if style == "sparkle" and (Sparkle == nil or ns.Get("ui.reduceMotion")) then style = "dots" end
	if style ~= "line" and style ~= "sparkle" then style = "dots" end
	lineStyle = style
	mmSize = limited(RouteLines.SIZE_KEYS[style])
	local look = RouteLines.LOOK_LIMITS
	lineWidth = limited("lineWidth", look)
	worldAlpha, laterAlpha, outlineK = limited("worldRouteAlpha", look), limited("laterAlpha", look), limited("lineOutline", look)
	dotSize, dotSpacing = limited("dotSize", look), limited("dotSpacing", look)
	tailOn, chevronsOn, dashOn = ns.Get("nav.walkedFade") ~= false, ns.Get("nav.routeChevrons") == true, ns.Get("nav.flightDash") ~= false
	sparkling = style == "sparkle"
	if not sparkling then return end
	local now = sparkleClock()
	phase, phaseAt = sparklePhase(now), now
	sparkleStyle = Sparkle.Style(function(key) return ns.Get("nav." .. key) end)
end

local function rebuildRuns()
	for i = #runs, 1, -1 do runs[i], runFrom[i] = nil, nil end
	if not sparkling then return end
	for i, run in ipairs(Sparkle.Paths(paths, sparkleStyle.later)) do runs[i] = run end
	sparkleProgress()
end




function RouteLines.Drawable(leg)
	local pts = type(leg) == "table" and leg.pts
	if type(pts) ~= "table" or #pts < 2 or JUMP[leg.kind] or not colors[leg.kind] then return false end
	local a = pts[1]
	for i = 2, #pts do
		local b = pts[i]
		if b[1] ~= a[1] or b[2] ~= a[2] or b[3] ~= a[3] then return true end
	end
	return false
end




function RouteLines.Shown()
	local world, minimap = surfaces()
	return world or minimap
end


function RouteLines.Active()
	if not ns.Get("nav.routeLines") then return false end
	local geometry = Nav and Nav.GetRouteGeometry and Nav.GetRouteGeometry()
	local legs = type(geometry) == "table" and geometry.legs
	if type(legs) ~= "table" then return false end
	for i = 1, #legs do
		if RouteLines.Drawable(legs[i]) then return true end
	end
	return false
end


function RouteLines.GetPaths()
	return paths
end










local function texture(owner, index, dot, soft)
	local use = dot and "dot" or soft and "soft" or "flat"
	if owner.dots[index] == use then return end
	owner.dots[index] = use
	local line, outline = owner.lines[index], owner.outlines[index]
	if dot then
		line:SetTexture(DOT_TEXTURE)
		outline:SetTexture(DOT_TEXTURE)
	else
		line:SetColorTexture(1, 1, 1, 1)
		if soft then outline:SetTexture(SOFT_TEXTURE) else outline:SetColorTexture(1, 1, 1, 1) end
	end

	line.psRouteAlpha, outline.psRouteAlpha = nil, nil
	line:SetTexCoord(0, 1, 0, 1)
	outline:SetTexCoord(0, 1, 0, 1)
end






local DRAW_IN = 0.6
local drawInAt
local drawnGoalC, drawnGoalX, drawnGoalY

local function drawInto(n)
	if not drawInAt then return n end
	local share = (sparkleClock() - drawInAt) / DRAW_IN
	if share >= 1 then return n end
	return floor(n * share)
end



local function drawingIn()
	if drawInAt and sparkleClock() - drawInAt > DRAW_IN + 0.1 then drawInAt = nil end
	return drawInAt ~= nil
end


local function startDrawIn()
	if goalC == drawnGoalC and goalX == drawnGoalX and goalY == drawnGoalY then return end
	drawnGoalC, drawnGoalX, drawnGoalY = goalC, goalX, goalY
	if goalC and not sparkling and not ns.Get("ui.reduceMotion") and ns.Get("nav.drawIn") ~= false then drawInAt = sparkleClock() end
end



local function strokeLook(region, color, alpha, width, shadow)
	local r, g, b = color[1], color[2], color[3]
	if r ~= region.psRouteR or g ~= region.psRouteG or b ~= region.psRouteB or alpha ~= region.psRouteAlpha then
		region.psRouteR, region.psRouteG, region.psRouteB, region.psRouteAlpha = r, g, b, alpha
		if shadow then region:SetAlpha(alpha) end
		region:SetVertexColor(r, g, b)
		if not shadow then region:SetAlpha(alpha) end
	end
	if width ~= region.psRouteWidth then
		region.psRouteWidth = width
		region:SetThickness(width)
	end
end



local themeRevision = 0



local function place(region, owner, x1, y1, x2, y2)
	if x1 ~= region.psRouteX1 or y1 ~= region.psRouteY1 or x2 ~= region.psRouteX2 or y2 ~= region.psRouteY2 then
		region.psRouteX1, region.psRouteY1, region.psRouteX2, region.psRouteY2 = x1, y1, x2, y2
		region:SetStartPoint("TOPLEFT", owner, x1, y1)
		region:SetEndPoint("TOPLEFT", owner, x2, y2)
	end
end





local function paint(owner, strokes, count)
	local lines, outlines, opacity = owner.lines, owner.outlines, owner.opacity or 1
	local themeChanged = owner.psRouteTheme ~= themeRevision
	if themeChanged then
		owner.psRouteTheme = themeRevision
		for i = 1, #lines do
			local line, outline = lines[i], outlines[i]
			line.psRouteAlpha, line.psRouteWidth = nil, nil
			outline.psRouteAlpha, outline.psRouteWidth, outline.psRouteVisible = nil, nil, nil
		end
	end
	local n = count or drawInto(strokes.n)
	for index = 1, n do
		local line, outline = lines[index], outlines[index]
		if not line then
			outline = owner:CreateLine(nil, "ARTWORK", nil, -1)
			line = owner:CreateLine(nil, "ARTWORK")
			lines[index], outlines[index] = line, outline
		end
		local soft = strokes.soft[index]
		texture(owner, index, strokes.dot[index], soft)
		local x1, y1, x2, y2 = strokes.x1[index], strokes.y1[index], strokes.x2[index], strokes.y2[index]
		local ux, uy, alpha = strokes.ux[index], strokes.uy[index], strokes.alpha[index] * opacity
		local thickness = strokes.under[index]
		if thickness > 0 and outlineK > 0 then
			local k = (soft and SOFT_ALPHA or UNDER_ALPHA) * outlineK
			strokeLook(outline, under, alpha * (k < 1 and k or 1), thickness, true)
			place(outline, owner, x1 - ux, y1 - uy, x2 + ux, y2 + uy)
			if not outline.psRouteVisible then
				outline:Show()
				outline.psRouteVisible = true
			end
		elseif outline.psRouteVisible ~= false then

			outline:Hide()
			outline.psRouteVisible = false
		end
		strokeLook(line, strokes.color[index], alpha, strokes.width[index], false)
		place(line, owner, x1, y1, x2, y2)
		if themeChanged or index > owner.used then line:Show() end
	end
	for index = n + 1, owner.used do
		lines[index]:Hide()
		outlines[index]:Hide()
		outlines[index].psRouteVisible = false
	end
	owner.used = n
end

local function newOwner(owner)
	owner.lines, owner.outlines, owner.dots, owner.used = {}, {}, {}, 0


	owner.stars, owner.halos, owner.sparkles, owner.tints, owner.tinted, owner.glows = {}, {}, 0, {}, {}, {}
	return owner
end









local function look(v, surface, scale)
	v.colors, v.style, v.lineWidth = palette, lineStyle == "line" and "line" or nil, lineWidth
	v.dot, v.spacing, v.laterAlpha, v.tail, v.dash = dotSize, dotSpacing, laterAlpha, tailOn, dashOn
	if surface == "minimap" then
		v.scale, v.chevrons = scale / mmSize, false
		return mmAlpha
	end


	v.scale, v.chevrons, v.chevronColor = scale, chevronsOn, under
	return worldAlpha
end







local rotates = true

local function sparkle(owner, i, x, y, size, alpha, rotation, c)
	local star, halo = owner.stars[i], owner.halos[i]
	if not star then
		halo = owner:CreateTexture(nil, "ARTWORK", nil, 1)
		halo:SetTexture(GLOW_TEXTURE)
		halo:SetBlendMode("ADD")
		halo:Hide()
		star = owner:CreateTexture(nil, "ARTWORK", nil, 2)
		star:SetTexture(SPARKLE_TEXTURE)
		star:SetBlendMode("ADD")
		owner.stars[i], owner.halos[i] = star, halo
	end
	if owner.tints[i] ~= c or owner.tinted[i] ~= revision then
		owner.tints[i], owner.tinted[i] = c, revision
		star:SetVertexColor(c[1], c[2], c[3])
		halo:SetVertexColor(c[1], c[2], c[3])
	end
	star:ClearAllPoints()
	star:SetPoint("CENTER", owner, "TOPLEFT", x, y)
	star:SetSize(size, size)
	star:SetAlpha(alpha)
	if rotates and star.SetRotation and not pcall(star.SetRotation, star, rotation) then rotates = false end
	if i > owner.sparkles then star:Show() end
	local st = sparkleStyle
	local h = st.alpha > 0 and st.halo * alpha / st.alpha or 0
	if h > 0.01 then
		halo:ClearAllPoints()
		halo:SetPoint("CENTER", owner, "TOPLEFT", x, y)
		halo:SetSize(size * 2.2, size * 2.2)
		halo:SetAlpha(h)
		if not owner.glows[i] then
			owner.glows[i] = true
			halo:Show()
		end
	elseif owner.glows[i] then
		owner.glows[i] = false
		halo:Hide()
	end
end

local function finishSparkles(owner, used)
	local glows = owner.glows
	for i = used + 1, owner.sparkles do
		owner.stars[i]:Hide()
		if glows[i] then
			glows[i] = false
			owner.halos[i]:Hide()
		end
	end
	owner.sparkles = used
end



local function runLook(run)
	return sparkleStyle.color or colors[run.kind] or colors.walk, run.later and laterAlpha or 1
end





local worldStrokes = Strokes.New()
local view, worldPin


local views, worldPins = {}, {}
local bounds = {}

local mapView = { width = 0, height = 0, scale = 1, small = false, marks = {}, markCount = 0, colors = colors }

local function boundsOf(mapID)
	local b = bounds[mapID]
	if b ~= nil then return b or nil end
	local C = ns.Compat
	if not (C and C.MapToWorld) then return nil end
	local c1, top, left = C.MapToWorld(mapID, 0, 0)
	local c2, bottom, right = C.MapToWorld(mapID, 100, 100)
	if c1 and c1 == c2 and top ~= bottom and left ~= right then
		b = { c = c1, left = left, top = top, kx = 1 / (right - left), ky = 1 / (bottom - top) }
		bounds[mapID] = b
		return b
	end


	c1, top, left = C.MapToWorld(mapID, 0, 0, "e")
	c2, bottom, right = C.MapToWorld(mapID, 100, 100, "e")
	if c1 and c1 == c2 and top ~= bottom and left ~= right then
		b = { c = c1, left = left, top = top, kx = 1 / (right - left), ky = 1 / (bottom - top) }
		bounds[mapID] = b
		return b
	end


	return nil
end



local function isSmall(mapID)
	local C = ns.Compat
	return C and C.GetContinentMap and C.GetContinentMap(mapID) == mapID or false
end



local function advance(pc, px, py)
	local first = paths[1]
	if not (first and first.kind == "walk" and not first.later and pc) then
		if live then live = nil; return true end
		return false
	end
	local jx, jy = joinPoint(pc, px, py)
	local i = Strokes.Live(first, pc, jx, jy, live, LIVE_REACH)
	if i then
		local moved = i ~= live
		live, liveC, liveX, liveY = i, pc, px, py
		return moved
	end
	return false
end





local function openMap()
	local O = _G.OpenMapAPI
	if type(O) ~= "table" or type(O.CanvasFromWorldPos) ~= "function" or type(O.IsStitched) ~= "function" then return nil end
	local ok, stitched = pcall(O.IsStitched)
	return ok and stitched and O or nil
end




local stitched
local STITCHED_LO, STITCHED_HI = -1, 2
local function stitchedPoint(c, x, y)
	local ok, u, v = pcall(stitched.CanvasFromWorldPos, c, x, y)
	if ok and type(u) == "number" and type(v) == "number" then return u, v end
end



local function pinLevel(view, O)
	local level = view:Level("PIN_FRAME_LEVEL_QUEST_BLOB")
	if O and type(O.ArtTopLevel) == "function" then
		local ok, top = pcall(O.ArtTopLevel)
		if ok and type(top) == "number" and top + 1 > level then level = top + 1 end
	end
	return level
end




local function projector(O, mapID, c, wx, wy, width, height)
	if O then
		stitched = O
		local u1, v1 = stitchedPoint(c, wx, wy)
		local u2, v2 = stitchedPoint(c, wx + 100, wy)
		if not (u1 and u2) then return nil end
		local du, dv = (u2 - u1) * width, (v2 - v1) * height
		local perYard = math.sqrt(du * du + dv * dv) / 100
		if perYard <= 0 then return nil end
		return stitchedPoint, perYard, STITCHED_LO, STITCHED_HI
	end
	local b = mapID and boundsOf(mapID)
	if not b then return nil end
	local project = function(pc, x, y)
		if pc ~= b.c then return nil end
		return (y - b.left) * b.kx, (x - b.top) * b.ky
	end
	return project, (width * abs(b.kx) + height * abs(b.ky)) / 2, 0, 1
end




local function worldProjection(pin, width, height)
	local view = pin.view
	local P, O = pin.projection, view.map == WorldMapFrame and openMap() or nil
	if P.project and P.revision == revision and P.O == O and P.mapID == view.mapID and P.width == width and P.height == height then
		return P
	end

	P.project = nil
	local ref = runs[1]
	if not ref then return nil end
	local project, perYard, lo, hi = projector(O, view.mapID, ref.c, ref.xs[1], ref.ys[1], width, height)
	if not project then return nil end
	P.revision, P.O, P.mapID, P.width, P.height = revision, O, view.mapID, width, height
	P.project, P.perYard, P.lo, P.hi = project, perYard, lo, hi
	for i = 1, #runs do
		local run, us, vs = runs[i], P.us[i] or {}, P.vs[i] or {}
		P.us[i], P.vs[i] = us, vs
		for j = 1, run.n do us[j], vs[j] = project(run.c, run.xs[j], run.ys[j]) end
	end
	return P
end

local spans = {}


local worldDraw = { used = 0 }

local function worldSparkle(wx, wy, k, nx, ny, fade)
	local d, st = worldDraw, sparkleStyle
	local alpha, scale, rotation, side = Sparkle.Twinkle(k, d.now, st, fade)
	alpha = alpha * d.strength
	if alpha <= 0.01 then return end
	local s = d.size * scale
	local shift = side * st.jitter * s / d.perYard
	local u, v = d.project(d.c, wx + nx * shift, wy + ny * shift)
	local lo, hi = d.lo, d.hi
	if u and u >= lo and u <= hi and v >= lo and v <= hi then
		local used = d.used + 1
		d.used = used
		sparkle(d.owner, used, u * d.width, -v * d.height, s, alpha, rotation, d.color)
		if used >= st.max then return false end
	end
end







local function mapSparkles(owner, runList, froms, P, width, height, zoom, alpha)
	local d, st = worldDraw, sparkleStyle
	d.used = 0
	local now = sparkleClock()
	local at = sparklePhase(now)
	d.owner, d.now, d.size, d.perYard, d.project = owner, now, st.size / zoom, P.perYard, P.project
	d.lo, d.hi, d.width, d.height = P.lo, P.hi, width, height
	local spacing = st.spacing / zoom / P.perYard


	local margin = 2 * st.jitter * 1.2 * d.size + 1
	local mu, mv = margin / width, margin / height
	local x1, x2, y1, y2 = P.lo - mu, P.hi + mu, P.lo - mv, P.hi + mv
	local budget = SPARKLE_SCAN
	for i = 1, #runList do
		if d.used >= st.max or budget <= 0 then break end
		local run = runList[i]
		local c, strength = runLook(run)
		d.color, d.strength, d.c = c, strength * alpha, run.c
		local from = froms and froms[i] or 0
		for j = 1, Sparkle.Spans(run, P.us[i], P.vs[i], x1, x2, y1, y2, spans) do
			budget = budget - Sparkle.Emit(run, from, spacing, at, budget, worldSparkle, spans[j * 2 - 1], spans[j * 2])
			if d.used >= st.max or budget <= 0 then break end
		end
	end
	finishSparkles(owner, d.used)
end

local function drawWorldSparkles(pin)
	local view = pin.view
	local width, height = view.width or 0, view.height or 0
	local P = width > 0 and height > 0 and worldProjection(pin, width, height) or nil
	if not P then
		finishSparkles(pin, 0)
		return
	end
	pin:SetSize(width, height)
	local level = pinLevel(view, P.O)
	if pin:GetFrameLevel() ~= level then pin:SetFrameLevel(level) end
	local zoom = view.scale and view.scale > 0 and view.scale or 1
	mapSparkles(pin, runs, runFrom, P, width, height, zoom, (view.alpha or 1) * worldAlpha)
end

local function drawWorld(pin)
	local view, worldStrokes = pin.view, pin.strokes

	if sparkling then
		drawWorldSparkles(pin)
		if #guesses == 0 then
			if pin.used > 0 then
				worldStrokes.n = 0
				paint(pin, worldStrokes)
			end
			pin.revision = revision
			return
		end
	else
		finishSparkles(pin, 0)
	end
	local mapID = view.mapID





	local O = view.map == WorldMapFrame and openMap() or nil
	local b = not O and mapID and boundsOf(mapID)
	if not (O or b) then
		worldStrokes.n = 0
		paint(pin, worldStrokes)
		return
	end
	local width, height = view.width, view.height
	pin:SetSize(width, height)
	local level = pinLevel(view, O)
	if pin:GetFrameLevel() ~= level then pin:SetFrameLevel(level) end
	local zoom = view.scale
	local v = mapView
	if O then
		stitched = O
		v.c, v.project, v.lo, v.hi = nil, stitchedPoint, STITCHED_LO, STITCHED_HI
	else
		v.c, v.left, v.top, v.kx, v.ky, v.project = b.c, b.left, b.top, b.kx, b.ky, nil
	end
	v.width, v.height, v.small = width, height, isSmall(mapID)
	pin.opacity = look(v, "world", pin:GetEffectiveScale())

	local vm, n = v.marks, 0
	for i = 1, markCount * 4, 4 do
		local fx, fy
		if O then
			fx, fy = stitchedPoint(marks[i], marks[i + 1], marks[i + 2])
		elseif marks[i] == b.c then
			fx, fy = (marks[i + 2] - b.left) * b.kx, (marks[i + 1] - b.top) * b.ky
		end
		if fx then
			vm[n * 3 + 1], vm[n * 3 + 2], vm[n * 3 + 3] = fx, fy, marks[i + 3] / zoom
			n = n + 1
		end
	end
	v.markCount = sparkling and 0 or n

	local pc, px, py = playerPosition()
	advance(pc, px, py)
	pin.drawnX, pin.drawnY = px, py
	v.from, v.fromIndex, v.fromC, v.fromX, v.fromY = live ~= nil and (not sparkling or guesses[1] == paths[1]), live, liveC, liveX, liveY
	Strokes.Map(worldStrokes, sparkling and guesses or paths, v)

	paint(pin, worldStrokes, sparkling and worldStrokes.n or nil)
	pin.revision = revision
end



local WORLD_INTERVAL, WORLD_MOVED = 0.25, 10
local function worldTick(pin, elapsed)

	if pin.view.covered then return end
	pin.elapsed = (pin.elapsed or 0) + elapsed
	if sparkling then
		if pin.elapsed < SPARKLE_INTERVAL then return end
		pin.elapsed = 0
		local now = sparkleClock()
		if now - progressAt >= PROGRESS_INTERVAL then
			progressAt = now
			sparkleProgress()
		end
		drawWorldSparkles(pin)
		return
	end
	if drawingIn() then
		if pin.elapsed < SPARKLE_INTERVAL then return end
		pin.elapsed = 0
		paint(pin, pin.strokes)
		return
	end
	if pin.elapsed < WORLD_INTERVAL then return end
	pin.elapsed = 0
	local first = paths[1]
	if not (first and first.kind == "walk" and not first.later) then return end
	local pc, px, py = playerPosition()
	if not pc then return end
	local dx, dy = px - (pin.drawnX or px), py - (pin.drawnY or py)
	if advance(pc, px, py) or (live and dx * dx + dy * dy >= WORLD_MOVED * WORLD_MOVED) then drawWorld(pin) end
end




local function ensureWorldPin(v)
	local pin = worldPins[v]
	if pin then return pin end
	local canvas = v.canvas
	pin = newOwner(ns.CreateFrameUnder("Frame", nil, v.frame))
	pin.view, pin.strokes, pin.projection = v, v == view and worldStrokes or Strokes.New(), { us = {}, vs = {} }
	pin:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, 0)
	pin:EnableMouse(false)
	pin:SetScript("OnUpdate", ns.Safe(worldTick))
	worldPins[v] = pin
	if v == view then worldPin = pin end
	return pin
end



local function refreshView(v)
	if not v.shown then return end
	local world = surfaces()
	local pin = worldPins[v]
	if world and #paths > 0 then
		pin = ensureWorldPin(v)
		pin:SetFrameLevel(v:Level("PIN_FRAME_LEVEL_QUEST_BLOB"))
		pin:Show()
		drawWorld(pin)
	elseif pin then
		pin.strokes.n = 0
		paint(pin, pin.strokes)
		pin:Hide()
	end
end

local function refreshWorld()
	for i = 1, #views do refreshView(views[i]) end
end

local function onView(v, what)
	if what == "show" or what == "map" or what == "size" or what == "scale" then refreshView(v) end
end

local function installWorld()
	if view then return true end
	local M = ns.MapCanvas
	view = WorldMapFrame and M and M.Watch(WorldMapFrame, onView) or nil
	if view then table.insert(views, 1, view) end
	return view ~= nil
end





local minimapStrokes = Strokes.New(MINIMAP_LIMIT)
local mm, driver
local minimapView = { width = 0, height = 0, scale = 1, colors = colors }
local last = {}
local elapsedSince = 0


local minimapDraw = { used = 0 }

local function minimapSparkle(wx, wy, k, nx, ny, fade)
	local d, st = minimapDraw, sparkleStyle
	local alpha, scale, rotation, side = Sparkle.Twinkle(k, d.now, st, fade)
	alpha = alpha * d.strength * d.alpha
	if alpha <= 0.01 then return end
	local s = st.size * scale * d.size
	local shift = side * st.jitter * s / d.perYard
	local x, y = Strokes.Project(wx + nx * shift, wy + ny * shift, d.px, d.py, d.radius, d.cosine, d.sine)
	if Sparkle.OnFace(x, y, d.square, d.inset) then
		local used = d.used + 1
		d.used = used
		sparkle(d.owner, used, (x + 1) * d.width / 2, (y - 1) * d.height / 2, s, alpha, rotation, d.color)
		if used >= st.max then return false end
	end
end





local function minimapSparkles(owner, runList, froms, pc, px, py, radius, facing, square, width, height, size, alpha)
	local d = minimapDraw
	d.used = 0
	local half = width / 2
	if pc and radius and radius > 0 and half > 0 and #runList > 0 then
		local st = sparkleStyle
		local now = sparkleClock()
		local at = sparklePhase(now)
		local perYard = half / radius
		local spacing = st.spacing / perYard
		d.owner, d.size, d.alpha = owner, size, alpha
		d.now, d.perYard, d.px, d.py, d.radius, d.square, d.width, d.height = now, perYard, px, py, radius, square, width, height
		d.inset = 1 - st.size * size / 2 / half
		d.cosine, d.sine = cos(facing or 0), sin(facing or 0)


		local reach = radius * 1.415 + st.jitter * 1.2 * st.size * size / perYard + 1
		local x1, x2, y1, y2 = px - reach, px + reach, py - reach, py + reach
		local budget = SPARKLE_SCAN
		for i = 1, #runList do
			local run = runList[i]
			if d.used >= st.max or budget <= 0 then break end
			if run.c == pc then
				d.color, d.strength = runLook(run)
				local from = froms and froms[i] or 0
				for j = 1, Sparkle.Spans(run, run.xs, run.ys, x1, x2, y1, y2, spans) do
					budget = budget - Sparkle.Emit(run, from, spacing, at, budget, minimapSparkle, spans[j * 2 - 1], spans[j * 2])
					if d.used >= st.max or budget <= 0 then break end
				end
			end
		end
	end
	finishSparkles(owner, d.used)
end

local function drawMinimapSparkles(pc, px, py, radius, facing, square, width, height)
	minimapSparkles(mm, runs, runFrom, pc, px, py, radius, facing, square, width, height, mmSize, mmAlpha)
end




local TRAIL_INTERVAL = 1 / 20
local trailPace
local function crawling()
	return lineStyle == "dots" and not ns.Get("ui.reduceMotion")
end
local function trailPhase()
	if lineStyle ~= "dots" then return 0 end
	if not crawling() then return 0.5 end
	if not trailPace then
		local st = Sparkle and Sparkle.Style(function(key) return Sparkle.DEFAULTS[key] end)
		trailPace = st and st.flow * st.spacing or Strokes.SPACING / 1.5
	end
	return (sparkleClock() * trailPace / dotSpacing) % 1
end



local seen = { ok = false }


local function drawMinimap(force, given, pc, px, py, radius, facing, square)
	local C = ns.Compat
	if not given then
		if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
		radius, facing, square = ns.Pins.MinimapView()
	end
	seen.ok, seen.c, seen.x, seen.y, seen.radius, seen.facing, seen.square = pc ~= nil, pc, px, py, radius, facing, square

	local secret = C and C.IsSecret
	if secret and (secret(pc) or secret(px) or secret(py) or secret(radius) or secret(facing)) then
		if minimapStrokes.n > 0 then
			minimapStrokes.n = 0
			paint(mm, minimapStrokes)
		end
		finishSparkles(mm, 0)
		last.revision = nil
		return
	end

	local width, height, scale = Minimap:GetWidth(), Minimap:GetHeight(), mm:GetEffectiveScale()

	if sparkling then
		drawMinimapSparkles(pc, px, py, radius, facing, square, width, height)
		if #guesses == 0 then
			if minimapStrokes.n > 0 then
				minimapStrokes.n = 0
				paint(mm, minimapStrokes)
			end
			last.revision = nil
			return
		end
	else
		finishSparkles(mm, 0)
	end
	local phase = trailPhase()
	if not force and last.c == pc and last.x == px and last.y == py and last.radius == radius and last.facing == facing
		and last.square == square and last.width == width and last.height == height and last.scale == scale
		and last.revision == revision and last.phase == phase then
		return
	end
	last.c, last.x, last.y, last.radius, last.facing, last.square = pc, px, py, radius, facing, square
	last.width, last.height, last.scale, last.revision, last.phase = width, height, scale, revision, phase
	if advance(pc, px, py) then
		for v, pin in pairs(worldPins) do
			if pin:IsShown() and v.shown then drawWorld(pin) end
		end
	end
	local v = minimapView
	v.c, v.x, v.y, v.radius, v.facing, v.square = pc, px, py, radius, facing, square
	v.width, v.height = width, height
	mm.opacity = look(v, "minimap", scale)
	v.goalC, v.goalX, v.goalY, v.goalRadius = not sparkling and goalC or nil, goalX, goalY, MINIMAP_GOAL

	v.phase, v.record = phase, crawling()
	v.from, v.fromIndex, v.fromC, v.fromX, v.fromY = live ~= nil and (not sparkling or guesses[1] == paths[1]), live, liveC, liveX, liveY
	Strokes.Minimap(minimapStrokes, sparkling and guesses or paths, v)
	paint(mm, minimapStrokes, sparkling and minimapStrokes.n or nil)
end






local function animating()
	return sparkling or drawingIn() or crawling()
end

local function tick(_, elapsed)
	elapsedSince = elapsedSince + elapsed
	local growing = drawingIn()
	local interval = (sparkling or growing) and SPARKLE_INTERVAL or crawling() and TRAIL_INTERVAL or DRIVE_INTERVAL
	if elapsedSince < interval then return end
	elapsedSince = 0
	if sparkling then
		local now = sparkleClock()
		if now - progressAt >= PROGRESS_INTERVAL then
			progressAt = now
			sparkleProgress()
		end
	elseif not growing and crawling() and last.revision == revision then


		local phase = trailPhase()
		if phase == last.phase then return end
		if Strokes.Flow(minimapStrokes, phase) then
			last.phase = phase
			paint(mm, minimapStrokes)
			return
		end
	end
	drawMinimap(false, seen.ok, seen.c, seen.x, seen.y, seen.radius, seen.facing, seen.square)
	if growing and mm:IsShown() then paint(mm, minimapStrokes) end

	if not animating() then driver:Hide() end
end

local function ensureMinimap()
	if mm or not Minimap then return mm ~= nil end
	mm = newOwner(ns.CreateFrameUnder("Frame", nil, Minimap))
	mm:SetAllPoints(Minimap)
	mm:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 3)
	mm:EnableMouse(false)
	driver = ns.CreateFrameUnder("Frame", nil, mm)
	driver:SetScript("OnUpdate", ns.Safe(tick))
	driver:Hide()
	return true
end



local function onMinimapView(pc, px, py, radius, facing, square)
	if not (mm and mm:IsShown()) then return end
	elapsedSince = 0
	drawMinimap(false, true, pc, px, py, radius, facing, square)
end

local function refreshMinimap()
	local _, minimap = surfaces()
	if not (minimap and #paths > 0) then
		if mm then
			minimapStrokes.n = 0
			paint(mm, minimapStrokes)
			mm:Hide()
		end
		ns.Pins.WatchMinimapView("routeLines", nil)
		return
	end
	if not ensureMinimap() then return end
	mm:Show()
	drawMinimap(true)
	elapsedSince = 0
	driver:SetShown(animating())
	ns.Pins.WatchMinimapView("routeLines", onMinimapView)
end







local function recolor()
	local T = ns.Theme
	for kind, token in pairs(TOKEN) do
		local c, mine = colors[kind], ownColor(RouteLines.COLOR_KEYS[kind])
		if mine then
			c[1], c[2], c[3] = mine[1], mine[2], mine[3]
		elseif T and T.Color then
			c[1], c[2], c[3] = T.Color(token)
		else
			c[1], c[2], c[3] = 1, 1, 1
		end
	end
	if T and T.Color then under[1], under[2], under[3] = T.Color("scrim") end
end

function RouteLines.Refresh()
	restyle()
	rebuild()
	startDrawIn()
	rebuildRuns()
	revision = revision + 1
	installWorld()
	refreshWorld()
	refreshMinimap()
end



function RouteLines.GetWorldFrame()
	return worldPin
end


function RouteLines.GetMinimapFrame()
	return mm
end



function RouteLines.GetStrokes(surface)
	return surface == "minimap" and minimapStrokes or worldStrokes
end


function RouteLines.MinimapSize()
	return mmSize
end



function RouteLines.Style()
	return lineStyle
end



function RouteLines.GetSparkles(surface)
	local owner = surface == "minimap" and mm or worldPin
	return owner and owner:IsShown() and owner.sparkles or 0, runs
end



function RouteLines.ApplySparklePreset(name)
	local preset = Sparkle and Sparkle.PRESETS[name]
	if not preset then return false end
	for key, value in pairs(preset) do ns.Set("nav." .. key, value) end
	return true
end




function RouteLines.DefaultColor(kind)
	local tint = kind == "walk" and RouteLines.DOT_COLORS[ns.Get("nav.dotColor")]
	if tint then return tint[1], tint[2], tint[3] end
	local T = ns.Theme
	if T and T.Color and TOKEN[kind] then return T.Color(TOKEN[kind]) end
	return 1, 1, 1
end








RouteLines.NewCanvas = newOwner



function RouteLines.Paint(owner, strokes)
	paint(owner, strokes, strokes.n)
end



RouteLines.Look = look



function RouteLines.SparkleRuns(drawPaths)
	if not (sparkling and sparkleStyle) then return nil end
	return Sparkle.Paths(drawPaths, sparkleStyle.later)
end





RouteLines.MapSparkles = mapSparkles
RouteLines.MinimapSparkles = minimapSparkles


function RouteLines.ClearSparkles(owner)
	finishSparkles(owner, 0)
end

ns.On("NAV_ROUTE_GEOMETRY", function()
	if ns.IsLoggedIn() then RouteLines.Refresh() end
end)



ns.On("NOLVUSQUESTS_HIDDEN", function()
	if not ns.IsLoggedIn() then return end
	refreshWorld()
	refreshMinimap()
end)



local function guideShown()
	if ns.IsLoggedIn() and ns.Get("nav.hidePinsWithGuide") then RouteLines.Refresh() end
end
ns.On("GUIDE_SHOWN", guideShown)

local WATCH = {
	["nav.routeLines"] = true, ["nav.worldPins"] = true, ["nav.minimapPins"] = true, ["nav.minimapRoute"] = true, ["nav.worldRoute"] = true,
	["nav"] = true, [""] = true, ["nav.lineStyle"] = true, ["nav.sparkleLater"] = true,
	["nav.hidePinsWithGuide"] = true,

	["ui"] = true, ["ui.reduceMotion"] = true,
}

local LOOK = {
	["nav.dotColor"] = true, ["nav.minimapRouteAlpha"] = true, ["nav.lineWidth"] = true,
	["nav.minimapLineSize"] = true, ["nav.minimapDotsSize"] = true, ["nav.minimapSparkleSize"] = true,
	["nav.worldRouteAlpha"] = true, ["nav.laterAlpha"] = true, ["nav.walkedFade"] = true, ["nav.routeChevrons"] = true,
	["nav.flightDash"] = true, ["nav.dotSize"] = true, ["nav.dotSpacing"] = true, ["nav.drawIn"] = true, ["nav.lineOutline"] = true,
}
for _, key in pairs(RouteLines.COLOR_KEYS) do LOOK["nav." .. key] = true end
ns.On("SETTING_CHANGED", function(path)
	if not ns.IsLoggedIn() then return end
	if path == "ui.shown" then return guideShown() end
	if WATCH[path] then
		recolor()
		RouteLines.Refresh()
	elseif LOOK[path] then
		recolor()
		restyle()
		revision = revision + 1
		refreshWorld()
		refreshMinimap()
	elseif sparkling and type(path) == "string" and Sparkle.DEFAULTS[path:match("^nav%.(.+)$") or ""] ~= nil then

		restyle()
	end
end)

ns.OnLogin(function()
	local T = ns.Theme
	if T and T.OnChanged then
		T.OnChanged(function()
			themeRevision = themeRevision + 1
			recolor()
			revision = revision + 1
			refreshWorld()
			refreshMinimap()
		end)
	end
	recolor()
	RouteLines.Refresh()
	if ns.MapCanvas then
		ns.MapCanvas.OnAdd(function(map)
			local v = ns.MapCanvas.Watch(map, onView)
			if not v then return end
			views[#views + 1] = v
			refreshView(v)
		end, true)
	end


	if view then return end
	local function onLoaded(_, name)
		if name == "Blizzard_WorldMap" and installWorld() then
			ns.UnregisterEvent("ADDON_LOADED", onLoaded)
			refreshWorld()
		end
	end
	ns.RegisterEvent("ADDON_LOADED", onLoaded)
end)
