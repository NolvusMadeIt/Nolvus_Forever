-- Nolvus Guides: waypoint arrow and waypoint list.
-- The arrow points at the current guide step (its NPC or objective), or at a map pin
-- only while you have placed one (the game's Ctrl+click pin, Ctrl or Shift + right-click
-- on the world map, or /ng way). Your waypoints work as a short list: reaching one that has
-- another behind it removes it and the arrow turns to the next; the last one is cleared
-- on arrival when "Clear final waypoint on reach" is on (otherwise it stays and the arrow
-- says "You are here").
--
-- Two styles:
--   "orbit" (default): the arrow circles the middle of the screen, where your character
--     stands, on the side the target lies, and turns to point at it. Method: an ellipse
--     around the screen centre, because the game gives addons no way to draw on the ground.
--   "fixed": the arrow stays where you drag it and turns in place.
-- Art is our own 128x128 high-res copies of four Forever in-game arrows (nav chevron,
-- super-tracker, quest, vignette). The default is the quest arrow. Each is a TGA with a
-- true alpha channel, drawn at or below its native 128 px so it stays sharp. The art
-- points up, the same way GetPlayerFacing of 0 does.
-- While shown it turns every frame: the angle eases toward the target along the shortest way
-- round, the yards ease too, and the text is only rewritten when the whole number changes.
-- Positions come from a cached per-map linear transform, so a frame costs one position read.
-- The arrival checks and the time to arrive run on the "Arrow update interval" timer.
-- "3D arrow" is our own pre-rendered glossy arrow (Media\ArrowSolid.tga, one picture per
-- angle, the nearest picked each frame); it goes red, gold, then green as you face the target.
-- With nothing to point at, OnUpdate is removed.
--
-- Under the distance it shows the time to arrive ("time to arrive": distance change over the
-- last seconds, "***" while you are not getting closer). The arrow is tinted by how well
-- you face the target: bad (facing away) through middle and good to exact (facing it), the
-- colours and ranges. While you are dead or a ghost it points at your
-- corpse ("My Corpse"), ahead of every other target, and never clears it on arrival; it
-- goes when you are alive again. A short ping plays when one of your waypoints or a guide
-- point is reached.
local _, NG = ...

local MEDIA = "Interface\\AddOns\\NolvusQuests\\Media\\"
local ICONS = {
	nav      = MEDIA .. "ArrowNav",
	super    = MEDIA .. "ArrowSuper",
	quest    = MEDIA .. "ArrowQuest",
	vignette = MEDIA .. "ArrowVignette",
	solid    = MEDIA .. "ArrowQuest",
}
local BASE   = 64                -- size at arrowScale 1 (100%); the art is 256 px, smooth at any size
-- The art is drawn with trilinear filtering (mipmaps), so it stays clean scaled up or down.
local function setArt(t, path)
	t:SetTexCoord(0, 1, 0, 1)
	if not pcall(t.SetTexture, t, path, "CLAMP", "CLAMP", "TRILINEAR") then t:SetTexture(path) end
end

local arrow, tex, dot, label, sub, etaFs

-- Text: the name in white, the
-- distance and the time in the game's gold, all with the game's drop shadow and no outline;
-- the time 8 px right of the distance, the pair centred under the name.
local lastEtaW
local function status(dist, eta)
	NG:SetLabel(sub, dist)
	NG:SetLabel(etaFs, eta or "")
	local w = (eta and eta ~= "") and ((etaFs:GetStringWidth() or 0) + 8) or 0
	if w ~= lastEtaW then
		lastEtaW = w
		sub:ClearAllPoints()
		sub:SetPoint("TOP", label, "BOTTOM", -w / 2, 0)
	end
	-- Keep the HUD text hidden while the droplet already shows the same line,
	-- including "You are here". SetLabel / SetTextColor would otherwise show it again.
	if arrow and arrow._quiet then
		if label then label:SetAlpha(0) end
		if sub then sub:SetAlpha(0) end
		if etaFs then etaFs:SetAlpha(0) end
		if dot then dot:SetAlpha(0) end
	end
end

local function styleText(fs, size, r, g, b)
	NG:StyleText(fs, size)
	fs:SetTextColor(r, g, b, 1)
	if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 1) end
	if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
end
local target          -- the point the arrow is on: { mapID, x, y, title, radius, key, icon, manual }
local manual = {}     -- your own waypoints, first = the one the arrow points at
NG.manual = manual
local elapsed = 0
local axes = {}       -- per-map world axis cache: east/south unit vectors
local corpse          -- while dead or a ghost: { mapID, x, y, title = "My Corpse", corpse = true }
local deathSpot       -- where you died this session (PLAYER_DEAD), used until the game gives the corpse
local etaTarget, etaDist, etaAt, etaSpeed, etaText   -- time-to-arrive samples for the current target
local lastTint
local PING_FILE = 567455   -- sound/interface/magicclick.ogg, the waypoint ping
local ourNavPin            -- user waypoint we set so the in-world label can follow C_Navigation.GetFrame
local lastPinKey

local function worldPos(mapID, x, y)
	local cont, pos = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
	if not cont or not pos then return end
	return cont, pos.x, pos.y
end
NG.WorldPos = worldPos

-- Work out how map directions line up with world coordinates for this map, once.
local function mapAxes(mapID)
	local a = axes[mapID]
	if a ~= nil then return a end
	local c0, x0, y0 = worldPos(mapID, 0, 0)
	local _, x1, y1 = worldPos(mapID, 1, 0)
	local _, x2, y2 = worldPos(mapID, 0, 1)
	if not (c0 and x1 and x2) then axes[mapID] = false; return false end
	local ex, ey = x1 - x0, y1 - y0
	local sx, sy = x2 - x0, y2 - y0
	local el, sl = math.sqrt(ex * ex + ey * ey), math.sqrt(sx * sx + sy * sy)
	if el == 0 or sl == 0 then axes[mapID] = false; return false end
	a = { ex / el, ey / el, sx / sl, sy / sl }
	axes[mapID] = a
	return a
end

-- The player's map position, read at most once per frame: the arrow, the in-world label,
-- the ground chevron and the minimap pins all ask in the same frame and share one read.
-- Map to world is linear on each map, so three world reads per map, once, give every
-- point after that with plain sums: { continent, origin x, origin y, x step, y step }.
local linear = {}
local function mapLinear(mapID)
	local l = linear[mapID]
	if l ~= nil then return l end
	local c0, x0, y0 = worldPos(mapID, 0, 0)
	local c1, x1, y1 = worldPos(mapID, 1, 0)
	local c2, x2, y2 = worldPos(mapID, 0, 1)
	if not (c0 and c1 and c2) or c0 ~= c1 or c0 ~= c2 then linear[mapID] = false; return false end
	l = { c0, x0, y0, x1 - x0, y1 - y0, x2 - x0, y2 - y0 }
	linear[mapID] = l
	return l
end

-- Indoors (a building or cave map) the game may give no position, or a map with no world
-- placement: then the position on the map around it is used, up to four levels out.
local parentOf = {}
local function parentMap(mapID)
	local p = parentOf[mapID]
	if p == nil then
		local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
		p = info and info.parentMapID and info.parentMapID ~= 0 and info.parentMapID or false
		parentOf[mapID] = p
	end
	return p or nil
end

local posAt, posMap, posX, posY = -1
local function playerPosition()
	local now = GetTime()
	if now == posAt then
		if not posMap then return end
		return posMap, posX, posY
	end
	posAt, posMap = now, nil
	local mapID = C_Map.GetBestMapForUnit("player")
	local guard = 0
	while mapID and guard < 5 do
		local pos = C_Map.GetPlayerMapPosition(mapID, "player")
		local px, py
		if pos then px, py = pos:GetXY() end
		if px and py and (px ~= 0 or py ~= 0) and mapLinear(mapID) then
			posMap, posX, posY = mapID, px, py
			return mapID, px, py
		end
		mapID = parentMap(mapID)
		guard = guard + 1
	end
end
NG.PlayerMapPosition = playerPosition

-- Where a map point lies from the player: yards east, yards north, straight-line yards.
-- nil when it cannot be told (no position here, or another continent). Both ends go through
-- the same world positions, so different zone maps compare fine.
function NG:Offset(mapID, x, y)
	local m, px, py = playerPosition()
	if not m or not mapID then return end
	local lp, lt, a = mapLinear(m), mapLinear(mapID), mapAxes(m)
	if not (lp and lt and a) or lp[1] ~= lt[1] then return end
	local dx = (lt[2] + x * lt[4] + y * lt[6]) - (lp[2] + px * lp[4] + py * lp[6])
	local dy = (lt[3] + x * lt[5] + y * lt[7]) - (lp[3] + px * lp[5] + py * lp[7])
	return dx * a[1] + dy * a[2], -(dx * a[3] + dy * a[4]), math.sqrt(dx * dx + dy * dy)
end

function NG:MapDistance(mapID, x, y)
	local _, _, d = self:Offset(mapID, x, y)
	return d
end

-- The points the map and minimap draw: your waypoints, or the guide's point when you
-- have none.
function NG:ActivePoints()
	if corpse then return { corpse } end
	if #manual > 0 then return manual end
	if self.guideWaypoint then return { self.guideWaypoint } end
	return manual
end

local function currentTarget()
	return corpse or manual[1] or NG.guideWaypoint
end

function NG:ActiveUserWaypoint()
	return (corpse or manual[1]) and true or nil
end

local function orbiting() return NG:Get("arrowStyle") ~= "fixed" end

-- Waypoint list ----------------------------------------------------------------
local function changed()
	NG:RefreshArrow()
	if NG.RefreshPins then NG:RefreshPins() end
end

local function nextTitle()
	local highest = 0
	for _, p in ipairs(manual) do
		local n = p.title and tonumber(p.title:match("^Waypoint (%d+)$"))
		if n and n > highest then highest = n end
	end
	return "Waypoint " .. (highest + 1)
end

-- Same place as the last one: the older is replaced by the new one.
function NG:AddWaypoint(mapID, x, y, title, chain, fromGame)
	if not (mapID and x and y) then return end
	if not chain then self:ClearWaypoints(true) end
	local last = manual[#manual]
	if last and last.mapID == mapID and math.abs(last.x - x) < 0.0005 and math.abs(last.y - y) < 0.0005 then
		table.remove(manual)
	end
	manual[#manual + 1] = { mapID = mapID, x = x, y = y, title = title or nextTitle(), manual = true, game = fromGame or nil }
	changed()
end

function NG:RemoveWaypoint(p)
	for i, q in ipairs(manual) do
		if q == p then
			table.remove(manual, i)
			if p.game and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then C_Map.ClearUserWaypoint() end
			break
		end
	end
	changed()
end

function NG:ClearWaypoints(quiet)
	local hadGame
	for i = #manual, 1, -1 do
		if manual[i].game then hadGame = true end
		manual[i] = nil
	end
	if hadGame and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then C_Map.ClearUserWaypoint() end
	if not quiet then changed() end
end

-- The game's own pin (Ctrl+click on the map, /way style links) is mirrored into the list.
local releasingPin

-- Drop the user/game map-pin override (and the game's user waypoint) so the
-- arrow follows the current guide objective again.
local function releaseOverridePin(quiet)
	if releasingPin then return end
	releasingPin = true
	for i = #manual, 1, -1 do
		if manual[i].game then table.remove(manual, i) end
	end
	ourNavPin, lastPinKey = nil, nil
	if C_Map and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then
		C_Map.ClearUserWaypoint()
	end
	releasingPin = nil
	if not quiet then
		if NG.RefreshArrow then NG:RefreshArrow() end
		if NG.RefreshPins then NG:RefreshPins() end
		if NG.RefreshTracker then NG:RefreshTracker() end
	end
end

function NG:OnGuideObjectiveChanged()
	for _, p in ipairs(manual) do
		if p.game then releaseOverridePin(); return end
	end
end

-- Settings (and anything else) re-check the target: an arrived leftover map pin
-- must not keep blocking the guide.
function NG:ReevaluateNavTarget()
	local p = manual[1]
	if p and p.game and NG.guideWaypoint then
		local near = NG:Get("arrowClearDist") or 0
		local dist = (NG.MapDistance and p.mapID and p.x) and NG:MapDistance(p.mapID, p.x, p.y)
		if p._here or (near > 0 and dist and dist <= near) then
			releaseOverridePin()
			return
		end
	end
	if NG.RefreshArrow then NG:RefreshArrow() end
	if NG.RefreshNavDisplay then NG:RefreshNavDisplay() end
end

local function syncGamePin()
	if releasingPin then return end
	if ourNavPin and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then
		local p = C_Map.GetUserWaypoint()
		if p and p.position and p.uiMapID == ourNavPin.mapID
			and math.abs(p.position.x - ourNavPin.x) < 0.0005
			and math.abs(p.position.y - ourNavPin.y) < 0.0005 then
			return
		end
	end
	if C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then
		local p = C_Map.GetUserWaypoint()
		if p and p.position then
			local first = manual[1]
			if first and first.game and first.mapID == p.uiMapID
				and math.abs(first.x - p.position.x) < 0.0005 and math.abs(first.y - p.position.y) < 0.0005 then
				return
			end
			-- A new pin replaces the list (the game already holds the new pin itself).
			for i = #manual, 1, -1 do manual[i] = nil end
			NG:AddWaypoint(p.uiMapID, p.position.x, p.position.y, "Map pin", true, true)
			return
		end
	end
	for i = #manual, 1, -1 do
		if manual[i].game then table.remove(manual, i) end
	end
	changed()
end

-- Corpse -----------------------------------------------------------------------
-- On death: drop a "My Corpse" waypoint where you died, takes it off
-- when you are alive again, and does nothing inside instances. It also asks the
-- game for the corpse position while you are a ghost. Both are used: the game's position
-- when it has one on this map, else where you died, else a search of this continent.
local function corpseFromGame(mapID)
	if not (mapID and C_DeathInfo and C_DeathInfo.GetCorpseMapPosition) then return end
	local pos = C_DeathInfo.GetCorpseMapPosition(mapID)
	if not pos then return end
	local x, y = pos:GetXY()
	if x and y and (x ~= 0 or y ~= 0) then return mapID, x, y end
end

local function findCorpse()
	local here = C_Map.GetBestMapForUnit("player")
	local m, x, y = corpseFromGame(here)
	if m then return m, x, y end
	if deathSpot then return deathSpot.mapID, deathSpot.x, deathSpot.y end
	local continent = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
	local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
	local info = here and C_Map.GetMapInfo and C_Map.GetMapInfo(here)
	local guard = 0
	while info and info.mapType and info.mapType > continent and info.parentMapID and info.parentMapID > 0 and guard < 8 do
		info = C_Map.GetMapInfo(info.parentMapID)
		guard = guard + 1
	end
	if info and info.mapType == continent and C_Map.GetMapChildrenInfo then
		for _, child in ipairs(C_Map.GetMapChildrenInfo(info.mapID, zone, true) or {}) do
			m, x, y = corpseFromGame(child.mapID)
			if m then return m, x, y end
		end
	end
end

local function isDown()
	return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") and true or false
end

local function refreshCorpse()
	local old = corpse
	local fresh
	if NG:Get("showCorpseArrow") and isDown() and not (IsInInstance and IsInInstance()) then
		local m, x, y = findCorpse()
		if m then
			if old and old.mapID == m and old.x == x and old.y == y then
				fresh = old
			else
				fresh = { mapID = m, x = x, y = y, title = "My Corpse", corpse = true }
			end
		end
	end
	corpse = fresh
	if corpse ~= old then
		NG:RefreshArrow()
		if NG.RefreshPins then NG:RefreshPins() end
	end
end

local function onDeath()
	local m, x, y = playerPosition()
	deathSpot = m and { mapID = m, x = x, y = y } or nil
	refreshCorpse()
end

local function onRevive()
	if not isDown() then deathSpot = nil end
	refreshCorpse()
end

-- Waypoint sound ---------------------------------------------------------------
-- Sound file 567455 plays when a waypoint is reached, through
-- PlaySoundFile. If the client has no such call or it declines, the map ping sound kit
-- stands in. Never an error either way.
local function ping()
	if not NG:Get("waypointSound") then return end
	local played = false
	if type(PlaySoundFile) == "function" then
		local ok, willPlay = pcall(PlaySoundFile, PING_FILE)
		played = ok and willPlay and true or false
	end
	if not played and PlaySound and SOUNDKIT and SOUNDKIT.MAP_PING then
		pcall(PlaySound, SOUNDKIT.MAP_PING)
	end
end
NG.PingSound = ping

-- Time to arrive ---------------------------------------------------------------
-- once a second, speed = distance closed / seconds, averaged
-- with the sample before; time = distance / speed shown as m:ss, h:mm:ss over an hour, and
-- "***" when you are not getting closer.
local function resetEta(forTarget)
	etaTarget, etaDist, etaAt, etaSpeed, etaText = forTarget, nil, nil, nil, nil
end

local function formatEta(seconds)
	seconds = math.floor(seconds + 0.5)
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", math.floor(seconds / 3600), math.floor((seconds % 3600) / 60), seconds % 60)
	end
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

NG.FormatEta = formatEta

local function sampleEta(dist)
	local now = GetTime()
	if not etaAt then
		etaDist, etaAt = dist, now
		return
	end
	if now - etaAt < 1 then return end
	local current = (etaDist - dist) / (now - etaAt)
	etaSpeed = etaSpeed and (etaSpeed + current) / 2 or current
	etaDist, etaAt = dist, now
	if etaSpeed > 0.05 and dist / etaSpeed < 2 ^ 42 then
		etaText = formatEta(dist / etaSpeed)
	else
		etaText = "***"
	end
end

-- Direction colour -------------------------------------------------------------
-- facing the target is 1, facing away is 0. 0 to 1/3
-- runs bad to middle, 1/3 to 0.95 middle to good, 0.95 to 1 good to exact, each eased
-- (DGV.inOutQuad). The art is turned grey first so only the tint shows.
local function inOutQuad(n, a, b)
	n = n * 2
	if n < 1 then return (b - a) / 2 * n * n + a end
	return -(b - a) / 2 * ((n - 1) * (n - 3) - 1) + a
end

local function directionColor(perc)
	local bad, mid = NG:Get("arrowColorBad"), NG:Get("arrowColorMiddle")
	local good, exact = NG:Get("arrowColorGood"), NG:Get("arrowColorExact")
	local c1, c2, f
	if perc < 0.3333 then
		c1, c2, f = bad, mid, perc / 0.3333
	elseif perc < 0.95 then
		c1, c2, f = mid, good, (perc - 0.3333) / (0.95 - 0.3333)
	else
		c1, c2, f = good, exact, math.min(1, (perc - 0.95) / 0.05)
	end
	return inOutQuad(f, c1[1], c2[1]), inOutQuad(f, c1[2], c2[2]), inOutQuad(f, c1[3], c2[3])
end

local function tint(angle)
	if not NG:Get("arrowDirColor") then return end
	local a = (angle + math.pi) % (2 * math.pi) - math.pi
	local perc = 1 - math.abs(a) / math.pi
	local key = math.floor(perc * 200)
	if key == lastTint then return end
	lastTint = key
	tex:SetDesaturated(true)
	tex:SetVertexColor(directionColor(perc))
end

function NG:ResetArrowColors()
	for _, k in ipairs({ "arrowColorBad", "arrowColorMiddle", "arrowColorGood", "arrowColorExact" }) do
		self:Set(k, self.CopyValue(self.defaults[k]))
	end
end

local function untint()
	lastTint = nil
	tex:SetDesaturated(false)
	tex:SetVertexColor(1, 1, 1)
end

-- Smooth motion ----------------------------------------------------------------
-- Every frame the drawn angle moves part of the way to the wanted one, along the shortest
-- way round; the part depends on the frame time, so it feels the same at any frame rate.
local TWO_PI = 2 * math.pi
local ANGLE_RATE, DIST_RATE = 18, 6
local shownAngle, shownDist, shownYards
local function blend(rate, dt)
	if dt <= 0 then return 0 end
	if dt > 0.25 then return 1 end
	return 1 - math.exp(-rate * dt)
end
local function easeAngle(cur, want, dt, rate)
	if not cur then return want % TWO_PI end
	local d = (want - cur + math.pi) % TWO_PI - math.pi
	if d > -0.0005 and d < 0.0005 then return want % TWO_PI end
	return (cur + d * blend(rate or ANGLE_RATE, dt)) % TWO_PI
end
NG.EaseAngle = easeAngle
local function resetMotion()
	shownAngle, shownDist, shownYards = nil, nil, nil
end

-- 3D arrow ---------------------------------------------------------------------
-- Media\ArrowSolid.tga is our own pre-rendered glossy arrow: 108 greyscale pictures of it
-- lying on the ground, seen from above and behind, from 0 to 180 degrees (9 x 12 cells of
-- 112 x 80 px). Each frame the cell nearest the angle is picked with SetTexCoord; the other
-- half of the circle is the same cell mirrored. It is tinted with SetVertexColor and a second
-- copy is added on top for the shine. If the file will not load, the arrow falls back to the
-- quest arrow turned and flattened through texture coordinates, stacked for thickness.
local SPRITE = MEDIA .. "ArrowSolid"
local SPR_W, SPR_H, SPR_COLS, SPR_CELLS, SPR_SHEET = 112, 80, 9, 108, 1024
local SPR_STEP = 180 / (SPR_CELLS - 1)
local SPR_SCALE = 1.6       -- the picture inside a cell is smaller than the cell
local SOLID_TILT   = 0.58   -- fallback: how flat the arrow lies; 1 is face on
local SOLID_LAYERS = 6      -- fallback: darker copies under the top face give it thickness
local SOLID_DEPTH  = 0.10   -- fallback: thickness, as a part of the arrow size
local solid                 -- fallback layers, plus solid.spr / solid.shine for the sheet
local spriteOK              -- the sheet loaded
local lastCell
local function solidStyle() return NG:Get("arrowIcon") == "solid" end

-- red behind you, gold to the side, green straight ahead
local function solidColor(perc)
	if perc < 0.5 then
		local f = perc / 0.5
		return 1, 0.15 + 0.7 * f, 0.1
	end
	local f = math.min(1, (perc - 0.5) / 0.42)
	return 1 - 0.72 * f, 0.85 + 0.15 * f, 0.1 + 0.12 * f
end

local function solidTint(angle)
	local r, g, b, key
	if NG:Get("arrowDirColor") then
		local a = (angle + math.pi) % TWO_PI - math.pi
		local perc = 1 - math.abs(a) / math.pi
		key = math.floor(perc * 200)
		if key == lastTint then return end
		r, g, b = solidColor(perc)
	else
		key = -1
		if key == lastTint then return end
		r, g, b = 0.28, 1, 0.22
	end
	lastTint = key
	if spriteOK then
		solid.spr:SetVertexColor(r, g, b)
		return
	end
	for i = 1, SOLID_LAYERS do
		local sh = 0.22 + 0.25 * (i - 1) / (SOLID_LAYERS - 1)
		solid[i]:SetVertexColor(r * sh, g * sh, b * sh)
	end
	solid.top:SetVertexColor(r, g, b)
	solid.gloss:SetVertexColor(r, g, b)
end

-- The sheet: nearest cell, mirrored for 180 to 360 degrees. Only changes when the cell does.
local function spriteDraw(angle)
	local deg = (angle % TWO_PI) * (180 / math.pi)
	local mirror = deg > 180
	if mirror then deg = 360 - deg end
	local i = math.floor(deg / SPR_STEP + 0.5)
	if i >= SPR_CELLS then i = SPR_CELLS - 1 end
	local cell = mirror and -i - 1 or i
	if cell ~= lastCell then
		lastCell = cell
		local col, row = i % SPR_COLS, math.floor(i / SPR_COLS)
		local l, r = col * SPR_W / SPR_SHEET, (col + 1) * SPR_W / SPR_SHEET
		local t, b = row * SPR_H / SPR_SHEET, (row + 1) * SPR_H / SPR_SHEET
		if mirror then l, r = r, l end
		solid.spr:SetTexCoord(l, r, t, b)
		solid.shine:SetTexCoord(l, r, t, b)
	end
	solidTint(angle)
end

-- Fallback: turn the art inside its square and squash it upright, all through texture
-- coordinates: each screen corner is mapped back to the point of the art that belongs there.
local function solidDraw(angle)
	if spriteOK then return spriteDraw(angle) end
	local c, s = math.cos(angle), math.sin(angle)
	local hk = 0.5 / SOLID_TILT
	local ulx, uly = 0.5 - 0.5 * c + hk * s, 0.5 - 0.5 * s - hk * c
	local llx, lly = 0.5 - 0.5 * c - hk * s, 0.5 - 0.5 * s + hk * c
	local urx, ury = 0.5 + 0.5 * c + hk * s, 0.5 + 0.5 * s - hk * c
	local lrx, lry = 0.5 + 0.5 * c - hk * s, 0.5 + 0.5 * s + hk * c
	for i = 1, SOLID_LAYERS + 2 do
		solid[i]:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
	end
	local g = 0.5 + 0.5 * math.cos(angle + 0.5)
	solid.gloss:SetAlpha(0.35 + 0.4 * g * g)
	solidTint(angle)
end

local function solidLayout(w)
	if not solid then return end
	if spriteOK then
		local sw = w * SPR_SCALE
		for _, t in ipairs({ solid.spr, solid.shine }) do
			t:SetSize(sw, sw * SPR_H / SPR_W)
			t:ClearAllPoints()
			t:SetPoint("CENTER", arrow, "CENTER", 0, 0)
		end
		return
	end
	local depth = w * SOLID_DEPTH
	for i = 1, SOLID_LAYERS + 2 do
		local t = solid[i]
		t:SetSize(w, w)
		t:ClearAllPoints()
		local off = (i <= SOLID_LAYERS) and math.floor(depth * (SOLID_LAYERS - i + 1) / SOLID_LAYERS + 0.5) or 0
		t:SetPoint("CENTER", arrow, "CENTER", 0, depth * 0.5 - off)
	end
end

local function solidShow(on)
	if not solid then return end
	for i = 1, SOLID_LAYERS + 2 do solid[i]:SetShown(on and not spriteOK) end
	solid.spr:SetShown(on and spriteOK and true or false)
	solid.shine:SetShown(on and spriteOK and true or false)
end

local function makeSolid()
	if solid then return end
	solid = {}
	for i = 1, SOLID_LAYERS + 2 do
		local t = arrow:CreateTexture(nil, "ARTWORK", nil, (i <= SOLID_LAYERS) and (i - 8) or (i - SOLID_LAYERS - 1))
		setArt(t, ICONS.solid)
		t:SetDesaturated(true)
		t:Hide()
		solid[i] = t
	end
	solid.top = solid[SOLID_LAYERS + 1]
	solid.gloss = solid[SOLID_LAYERS + 2]
	solid.gloss:SetBlendMode("ADD")
	solid.spr = arrow:CreateTexture(nil, "ARTWORK", nil, 2)
	solid.shine = arrow:CreateTexture(nil, "ARTWORK", nil, 3)
	local ok, res = pcall(solid.spr.SetTexture, solid.spr, SPRITE, "CLAMP", "CLAMP", "TRILINEAR")
	if not ok then ok, res = pcall(solid.spr.SetTexture, solid.spr, SPRITE) end
	spriteOK = false
	solid.spr:Hide()
	solid.shine:Hide()
	lastCell = nil
	if not ok or res == false then return end
	ok = pcall(solid.shine.SetTexture, solid.shine, SPRITE, "CLAMP", "CLAMP", "TRILINEAR")
	if not ok then pcall(solid.shine.SetTexture, solid.shine, SPRITE) end
	solid.shine:SetBlendMode("ADD")
	solid.shine:SetVertexColor(1, 1, 1)
	solid.shine:SetAlpha(0.3)
	-- A new file only loads after the game restarts, and a missing one cannot be told from
	-- SetTexture. A probe with one anchor and no size takes the file's own size once it has
	-- loaded; until it reports the real 1024 px the flattened arrow is drawn instead.
	if not (C_Timer and C_Timer.NewTicker) then return end
	local probe = UIParent:CreateTexture(nil, "BACKGROUND")
	probe:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
	probe:SetAlpha(0)
	if not pcall(probe.SetTexture, probe, SPRITE) then probe:Hide(); return end
	local tries = 0
	local ticker
	ticker = C_Timer.NewTicker(0.25, function()
		tries = tries + 1
		local w = probe:GetWidth() or 0
		if w >= 512 or tries >= 16 then
			ticker:Cancel()
			probe:Hide()
			if w >= 512 then
				spriteOK = true
				if NG.RefreshArrow then NG:RefreshArrow() end
			end
		end
	end)
end

-- The arrow's own look (the flat art, or the 3D arrow) at one alpha.
local function arrowAlpha(a)
	if solid and solidStyle() then
		if spriteOK then
			solid.spr:SetAlpha(a)
			solid.shine:SetAlpha(0.3 * a)
		else
			for i = 1, SOLID_LAYERS + 1 do solid[i]:SetAlpha(a) end
			if a < 1 then solid.gloss:SetAlpha(0.4 * a) end
		end
		tex:SetAlpha(0)
	else
		tex:SetAlpha(a)
	end
end

-- Arrow ------------------------------------------------------------------------
-- Place the arrow on the ellipse around the screen centre. angle 0 = straight ahead
-- (above the centre), growing counter-clockwise like GetPlayerFacing.
local function placeOrbit(angle)
	local size = NG:Get("arrowOrbit")
	local w, h = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
	local rx = w * size * 0.09 * 0.5
	local ry = h * size * 0.09 * 0.6 * 0.6
	arrow:ClearAllPoints()
	arrow:SetPoint("CENTER", UIParent, "CENTER", -rx * math.sin(angle), ry * math.cos(angle))
end

local function iconPath()
	return ICONS[NG:Get("arrowIcon")] or ICONS.quest
end

local function arrowSize()
	local s = BASE * (tonumber(NG:Get("arrowScale")) or 1)
	return s, s
end

local travelling   -- true while the arrow is pointing (not arrived, not lost)
local function arrived(text)
	travelling = false
	arrowAlpha(0.7)
	status(text)
	if orbiting() then placeOrbit(0) end
end

local AREA_ICON = { kill = true, collect = true, interact = true, use = true }
local function isAreaTarget(tgt)
	return tgt and (AREA_ICON[tgt.icon] or (tgt.radius and tgt.radius >= 20))
end

local function inArea()
	travelling = false
	arrowAlpha(1)
	status("In area")
	if orbiting() then placeOrbit(0) end
end

-- Arrival checks and text, on the "Arrow update interval" timer.
local function tick()
	local facing = GetPlayerFacing()
	if not (facing and target) then
		travelling = false
		arrowAlpha(0.5); status("No position here")
		return
	end
	local east, north, dist = NG:Offset(target.mapID, target.x, target.y)
	if not east then
		travelling = false
		arrowAlpha(0.5); status("Different continent")
		return
	end
	if target.corpse then
		-- Your corpse stays until you are alive again; arriving only dims the arrow.
		local near = NG:Get("arrowClearDist")
		-- Enter at the radius, leave only at twice that, so the text does not
		-- flip between yards and "You are here" while you stand on the edge.
		if near > 0 and (dist <= near or (target._here and dist <= near * 2)) then
			target._here = true
			arrived("You are here")
			return
		end
		if near > 0 and target._here and dist > near * 2 then target._here = nil end
	elseif target.manual then
		-- Your own waypoint: at the arrival distance it is done. One with another behind it
		-- is removed and the arrow turns to the next. The last is cleared when that setting
		-- is on, or when a guide objective is waiting (so a leftover map pin cannot stick).
		local near = NG:Get("arrowClearDist")
		if near > 0 and dist <= near then
			if #manual > 1 or NG:Get("clearFinalOnReach") or NG.guideWaypoint then
				ping()
				local pin, wasGame = target, target.game
				if wasGame or NG.guideWaypoint then
					releaseOverridePin(true)
					if not wasGame then NG:RemoveWaypoint(pin) end
				else
					NG:RemoveWaypoint(pin)
				end
				if NG.RefreshArrow then NG:RefreshArrow() end
				return
			end
			target._here = true
			arrived("You are here")
			return
		end
		if target._here and near > 0 and dist <= near * 2 then
			arrived("You are here")
			return
		end
		if near > 0 and target._here and dist > near * 2 then target._here = nil end
	else
		-- A guide point: within its own arrival distance, say so and tell the guide once.
		-- Kill/collect areas stay on the arrow as "In area" (never a blank target)
		-- while the objective is still open. Other points say "You are here".
		local radius = target.radius or NG:Get("arrowClearDist")
		if radius > 0 and (dist <= radius or (target.arrived and dist <= radius * 2)) then
			if isAreaTarget(target) then
				inArea()
			else
				arrived("You are here")
			end
			if not target.arrived then
				target.arrived = true
				ping()
				if NG.guide and NG.guide.onArrive then NG.guide.onArrive(target) end
			end
			return
		end
		if target.arrived and dist > radius * 2 then target.arrived = nil end
	end
	if not travelling then shownYards = nil end
	travelling = true
	arrowAlpha(1)
	if etaTarget ~= target then resetEta(target) end
	if solidStyle() then
		local before = etaText
		sampleEta(dist)
		if etaText ~= before then shownYards = nil end
	end
end

-- Every frame while pointing: read facing, ease the angle and the yards, draw.
local function draw(dt)
	local facing = GetPlayerFacing()
	if not facing then return end
	local east, north, dist = NG:Offset(target.mapID, target.x, target.y)
	if not east then return end
	-- Bearing counter-clockwise from north (same convention as GetPlayerFacing).
	local angle = easeAngle(shownAngle, math.atan2(-east, north) - facing, dt)
	shownAngle = angle
	if solid and solidStyle() then
		solidDraw(angle)
	else
		tex:SetRotation(angle)
		if NG:Get("arrowDirColor") then tint(angle) elseif lastTint ~= nil then untint() end
	end
	if dot:IsShown() then
		local d = tex:GetWidth() * 0.5 + 10
		dot:ClearAllPoints()
		dot:SetPoint("CENTER", arrow, "CENTER", d * math.sin(angle), -d * math.cos(angle))
	end
	if orbiting() then placeOrbit(angle) end
	if shownDist then
		shownDist = shownDist + (dist - shownDist) * blend(DIST_RATE, dt)
	else
		shownDist = dist
	end
	local yards = math.floor(shownDist + 0.5)
	if yards ~= shownYards then
		shownYards = yards
		status(yards .. " yd", solidStyle() and etaText or nil)
	end
end

local function update(_, dt)
	elapsed = elapsed + dt
	if elapsed >= NG:Get("updateInterval") / 1000 then
		elapsed = 0
		tick()
	end
	if travelling and target then draw(dt) end
end

function NG:RefreshArrow()
	if not arrow then return end
	local was = target
	target = currentTarget()
	if etaTarget ~= target then resetEta(target) end
	if target ~= was then resetMotion(); travelling = false end
	shownYards = nil
	local show = self:WantHudArrow() and target ~= nil
	local w, h = arrowSize()
	local icon = NG:Get("arrowIcon")
	-- our own high-resolution art for every style (the game's small nav atlas blurred when scaled)
	setArt(tex, iconPath())
	tex:SetSize(w, h)
	lastTint = nil
	if solidStyle() then
		makeSolid()
		solidLayout(w)
		solidShow(true)
		tex:SetAlpha(0)
		lastCell = nil
		if shownAngle then solidDraw(shownAngle) end
	else
		solidShow(false)
		tex:SetAlpha(1)
		if shownAngle then tex:SetRotation(shownAngle) end
	end
	if not NG:Get("arrowDirColor") then untint() end
	arrow:SetMovable(not self:Get("lockFrames") and not orbiting())
	local ts = self:Get("arrowTextSize")
	styleText(label, ts, 1, 1, 1)
	styleText(sub, ts, 1, 0.82, 0)
	if etaFs then
		styleText(etaFs, ts, 1, 0.82, 0)
		etaFs:SetText("")
		-- the time to arrive shows with the 3D arrow, in a brighter gold
		if solidStyle() then
			etaFs:SetTextColor(1, 0.73, 0, 1)
			etaFs:Show()
		else
			etaFs:Hide()
		end
	end
	lastEtaW = nil
	self:SetLabel(label, target and target.title or "")
	local icon, crop
	if target and target.icon and self.StepIconPath then icon, crop = self.StepIconPath(target.icon) end
	if icon then
		dot:SetTexture(icon)
		if crop then dot:SetTexCoord(0.08, 0.92, 0.08, 0.92) else dot:SetTexCoord(0, 1, 0, 1) end
		dot:Show()
	else
		dot:Hide()
	end
	if not orbiting() then NG:RestorePosition("arrow", arrow, "TOP", 0, -120) end
	if show then
		arrow:Show()
		elapsed = 1
		arrow:SetScript("OnUpdate", update)
	else
		arrow:SetScript("OnUpdate", nil)
		arrow:Hide()
	end
	if NG.RefreshWorldLabel then NG:RefreshWorldLabel() end
end

-- /ng way X Y puts a waypoint on the map you are in (0-100 values); chain adds it behind
-- the ones you already have.
function NG:SetMapWaypoint(x, y, chain)
	local mapID = C_Map.GetBestMapForUnit("player")
	if not (mapID and x and y) then return end
	self:AddWaypoint(mapID, x / 100, y / 100, nil, chain)
end

local function showMenu()
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	MenuUtil.CreateContextMenu(arrow, function(_, root)
		root:CreateTitle(target and target.title or "Waypoint arrow")
		if #manual > 0 then
			root:CreateButton("Remove waypoint", function() if manual[1] then NG:RemoveWaypoint(manual[1]) end end)
			root:CreateButton("Remove all waypoints", function() NG:ClearWaypoints() end)
		end
		local locked = NG:Get("lockFrames")
		root:CreateButton(locked and "Unlock frames" or "Lock frames", function() NG:Set("lockFrames", not locked) end)
	end)
end
NG.ShowArrowMenu = showMenu

-- In-world floating label: follows the game's navigation frame (true world-to-screen
-- for the current super-tracked user waypoint). Uses only in-game art. Hidden when the
-- setting is off, when there is no target, or when this map cannot take a user waypoint.
local worldLabel, worldLabelAcc, worldLabelNav
local syncHudVisibility
-- Droplet style (setting worldDroplet): a gold map-pin in place of the small arrow. When the
-- target is a person or creature with a visible nameplate it bobs over that nameplate; the
-- nameplate is looked up four times a second, the bob is an animation (no per-frame code).
local dropOn = false
local dropPlate, dropSeen = nil, 0
local DROP_TEX = "Interface\\AddOns\\NolvusQuests\\Media\\WorldDroplet"
local DROP_SIZE = 88
local dropUnit           -- the unit token of the creature the droplet sits on
-- The art is a neutral (white) pin; the colour is a tint. Gold is the default.
NG.DROPLET_GOLD = { 1.0, 0.80, 0.24 }
local function dropColor()
	local c = NG:Get("dropletColor")
	if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2], c[3] end
	local g = NG.DROPLET_GOLD
	return g[1], g[2], g[3]
end
local function dropSize()
	local s = tonumber(NG:Get("dropletSize")) or 1
	return math.floor(DROP_SIZE * math.max(0.4, math.min(3, s)) + 0.5)
end
NG._worldLabelBlocked = nil

local function labelArt(icon)
	if icon == "accept" then
		return "UI-QuestPoi-QuestNumber-SuperTracked", "QuestNormal"
	elseif icon == "turnin" then
		return "UI-QuestPoi-QuestNumber-SuperTracked", "UI-QuestIcon-TurnIn-Normal"
	end
	return "UI-QuestPoi-QuestNumber-SuperTracked", nil
end

local function clearOurPin()
	if not ourNavPin then return end
	local drop = ourNavPin
	ourNavPin = nil
	if C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then
		local p = C_Map.GetUserWaypoint()
		if p and p.position and p.uiMapID == drop.mapID
			and math.abs(p.position.x - drop.x) < 0.0005
			and math.abs(p.position.y - drop.y) < 0.0005 then
			C_Map.ClearUserWaypoint()
		end
	end
end

-- true while the game's map pin is still the one we set for the arrow's target
local function navPinIsOurs()
	if not ourNavPin then return false end
	if not (C_Map.HasUserWaypoint and C_Map.GetUserWaypoint) then return true end
	if not C_Map.HasUserWaypoint() then return false end
	local p = C_Map.GetUserWaypoint()
	return p and p.position and p.uiMapID == ourNavPin.mapID
		and math.abs(p.position.x - ourNavPin.x) < 0.0005
		and math.abs(p.position.y - ourNavPin.y) < 0.0005 and true or false
end

local function ensureNavPin(tgt)
	if not (tgt and tgt.mapID and tgt.x and tgt.y) then
		clearOurPin()
		lastPinKey = nil
		return false
	end
	if not (C_Map and C_Map.SetUserWaypoint and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint) then
		NG._worldLabelBlocked = "C_Map.SetUserWaypoint or C_SuperTrack.SetSuperTrackedUserWaypoint is not on this client."
		return false
	end
	if not (C_Navigation and C_Navigation.GetFrame) then
		NG._worldLabelBlocked = "C_Navigation.GetFrame is not on this client."
		return false
	end
	if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(tgt.mapID) then
		NG._worldLabelBlocked = "C_Map.CanSetUserWaypointOnMap returned false for this map."
		clearOurPin()
		lastPinKey = nil
		return false
	end
	if not (UiMapPoint and UiMapPoint.CreateFromCoordinates) then
		NG._worldLabelBlocked = "UiMapPoint.CreateFromCoordinates is not on this client."
		return false
	end
	local key = string.format("%d:%.4f:%.4f", tgt.mapID, tgt.x, tgt.y)
	if ourNavPin and lastPinKey and (key == lastPinKey
		or (ourNavPin.mapID == tgt.mapID and ourNavPin.x == tgt.x and ourNavPin.y == tgt.y)) then
		-- The marker hangs on the game's navigation frame, which follows whatever the game
		-- super-tracks. Accepting or turning in a quest can switch that to the quest's own
		-- map point, and a cleared or moved game pin moves it too: then the marker pointed
		-- somewhere other than the arrow. Keep the game on our pin, at the arrow's spot.
		if not navPinIsOurs() then
			-- the game pin is gone or moved: set it again below
		else
			if C_SuperTrack.IsSuperTrackingUserWaypoint and not C_SuperTrack.IsSuperTrackingUserWaypoint() then
				pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
			end
			return true
		end
	end
	local point = UiMapPoint.CreateFromCoordinates(tgt.mapID, tgt.x, tgt.y)
	if not point then
		NG._worldLabelBlocked = "UiMapPoint.CreateFromCoordinates failed."
		return false
	end
	ourNavPin = { mapID = tgt.mapID, x = tgt.x, y = tgt.y }
	local ok, was = pcall(C_Map.SetUserWaypoint, point)
	if not (ok and was ~= false) then
		ourNavPin = nil
		lastPinKey = nil
		NG._worldLabelBlocked = "C_Map.SetUserWaypoint failed on this map."
		return false
	end
	pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
	lastPinKey = key
	NG._worldLabelBlocked = nil
	return true
end

local superAlpha
local function hideGameTracker()
	if not SuperTrackedFrame then return end
	if superAlpha == nil and SuperTrackedFrame.GetAlpha then
		superAlpha = SuperTrackedFrame:GetAlpha()
	end
	if SuperTrackedFrame.SetAlpha then SuperTrackedFrame:SetAlpha(0) end
	if not SuperTrackedFrame.psHeld and hooksecurefunc and SuperTrackedFrame.SetAlpha then
		SuperTrackedFrame.psHeld = true
		hooksecurefunc(SuperTrackedFrame, "SetAlpha", function(self, a)
			if superAlpha ~= nil and a ~= 0 and not self.psSetting then
				self.psSetting = true
				self:SetAlpha(0)
				self.psSetting = nil
			end
		end)
	end
end

local function restoreGameTracker()
	if not SuperTrackedFrame then return end
	if SuperTrackedFrame.SetAlpha then SuperTrackedFrame:SetAlpha(superAlpha or 1) end
	superAlpha = nil
end

local function setBob(on)
	local f = worldLabel
	if not (f and f.CreateAnimationGroup) then return end
	if on then
		if not f.bob then
			local g = f:CreateAnimationGroup()
			local a = g:CreateAnimation("Translation")
			a:SetOffset(0, 8)
			a:SetDuration(0.55)
			if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
			g:SetLooping("BOUNCE")
			f.bob = g
		end
		if not f.bob:IsPlaying() then f.bob:Play() end
	elseif f.bob and f.bob:IsPlaying() then
		f.bob:Stop()
	end
end

local function hideWorldLabel()
	if worldLabel then
		setBob(false)
		worldLabel._plate = nil
		worldLabel:Hide()
		worldLabel._frozen = nil
		worldLabel._here = nil
		worldLabel._title = nil
		worldLabel._yards = nil
		worldLabel._art = nil
	end
	worldLabelNav = nil
	restoreGameTracker()
	syncHudVisibility()
end

local function yardsText(dist)
	if type(dist) ~= "number" then return "" end
	return math.floor(dist + 0.5) .. " yd"
end

-- Enter "You are here" at the arrival radius; leave only at twice that, so a
-- distance that hovers on the edge cannot flip the text or hide the marker.
local function labelIsHere(tgt)
	if not tgt then return false end
	if tgt.arrived or tgt._here or (worldLabel and worldLabel._here) then return true end
	local radius = tgt.radius or NG:Get("arrowClearDist")
	if not (radius and radius > 0) then return false end
	local dist
	if NG.Offset then
		local _, _, d = NG:Offset(tgt.mapID, tgt.x, tgt.y)
		dist = d
	end
	if type(dist) ~= "number" and C_Navigation and C_Navigation.GetDistance then
		dist = C_Navigation.GetDistance()
	end
	if type(dist) == "number" and dist <= radius then
		if worldLabel then worldLabel._here = true end
		return true
	end
	return false
end

local function stillHere(tgt)
	local flagged = tgt and (tgt.arrived or tgt._here or (worldLabel and worldLabel._here))
	if not flagged then return false end
	local radius = tgt.radius or NG:Get("arrowClearDist")
	if not (radius and radius > 0) then return true end
	local dist
	if NG.Offset then
		local _, _, d = NG:Offset(tgt.mapID, tgt.x, tgt.y)
		dist = d
	end
	if type(dist) ~= "number" and C_Navigation and C_Navigation.GetDistance then
		dist = C_Navigation.GetDistance()
	end
	if type(dist) == "number" and dist > radius * 2 then
		if worldLabel then worldLabel._here = nil end
		return false
	end
	return true
end

local function anchorWorldLabel(nav)
	if not (worldLabel and nav) then return end
	if worldLabelNav == nav and worldLabel:IsShown() then return end
	worldLabel:ClearAllPoints()
	worldLabel:SetPoint("CENTER", nav, "CENTER", 0, 0)
	worldLabelNav = nav
end

-- (3.0.60) "You are here": park the label at a fixed spot above your character on UIParent.
-- It is never measured: while it hangs on the game's navigation frame or a nameplate it is a
-- restricted region, and GetCenter/GetRect on it fail ("Can't measure restricted regions").
local HERE_POINT = { "CENTER", "CENTER", 0, 150 }
local function freezeWorldLabel()
	if not worldLabel or worldLabel._frozen then return end
	if worldLabel._plate then return end
	worldLabel:ClearAllPoints()
	worldLabel:SetPoint(HERE_POINT[1], UIParent, HERE_POINT[2], HERE_POINT[3], HERE_POINT[4])
	worldLabelNav = nil
	worldLabel._frozen = true
end

local function setLabelArt(tgt)
	-- Two looks: the game's small orange nav arrow (default; the gold SuperTracked circle
	-- is what painted as a yellow ball on a map pin) or, when asked for, the gold droplet.
	local want = dropOn and "droplet" or "nav-arrow"
	local same = worldLabel._art == want
	worldLabel._art = want
	if want == "droplet" then
		if not same then
			if worldLabel.circle then worldLabel.circle:Hide() end
			if worldLabel.mark then worldLabel.mark:Hide() end
			worldLabel.title:ClearAllPoints()
			worldLabel.arrow:ClearAllPoints()
			setArt(worldLabel.drop, DROP_TEX)
			worldLabel.drop:SetPoint("CENTER")
			worldLabel.arrow:SetPoint("BOTTOM", worldLabel.drop, "TOP", 0, 0)
			worldLabel.title:SetPoint("TOP", worldLabel.drop, "BOTTOM", 0, -2)
			worldLabel._textDirty = true
		end
		worldLabel.drop:SetSize(dropSize(), dropSize())
		-- always re-apply the tint: SetTexture can reset it, and the default gold
		-- must show even when the art was already the droplet
		local r, g, b = dropColor()
		worldLabel.drop:SetVertexColor(r, g, b, 1)
		worldLabel.drop:Show()
		worldLabel.arrow:Hide()
	elseif not same then
		if worldLabel.circle then worldLabel.circle:Hide() end
		if worldLabel.mark then worldLabel.mark:Hide() end
		worldLabel.drop:Hide()
		worldLabel.title:ClearAllPoints()
		worldLabel.arrow:ClearAllPoints()
		if worldLabel.arrow.SetAtlas then
			pcall(worldLabel.arrow.SetAtlas, worldLabel.arrow, "Navigation-Tracked-Arrow", true)
		end
		worldLabel.arrow:SetPoint("CENTER", worldLabel.circle, "CENTER", 0, 0)
		worldLabel.title:SetPoint("TOP", worldLabel.circle, "BOTTOM", 0, -2)
		worldLabel.arrow:Show()
		worldLabel._textDirty = true
	end
end

local function setLabelText(title, yards)
	if worldLabel._title ~= title then
		worldLabel._title = title
		worldLabel.title:SetText(title or "")
		worldLabel._textDirty = true
	end
	if worldLabel._yards ~= yards then
		worldLabel._yards = yards
		worldLabel.yards:SetText(yards or "")
		worldLabel._textDirty = true
	end
end

-- The nameplate of a live creature the current job is about (the mob to kill or loot, the NPC
-- to talk to), or nil. Exactly one: your target when it matches, else the nearest match (the
-- largest plate, then the lowest on screen). A pick is kept while it lives and stays in view,
-- unless another match is clearly nearer. Looked up four times a second, only while the droplet
-- is on; your own waypoints and the corpse never take it.
local function plateUnit(plate)
	return plate and (plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)) or nil
end
local function npcIdOf(unit)
	local ok, guid = pcall(UnitGUID, unit)
	if not (ok and type(guid) == "string") then return nil end
	local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
	return nil
end
local function unitMatches(want, unit)
	if not (unit and UnitExists(unit)) then return false end
	if UnitIsPlayer and UnitIsPlayer(unit) then return false end
	if UnitIsDead and UnitIsDead(unit) then return false end
	local id = npcIdOf(unit)
	if id and want.ids[id] then return true end
	local ok, name = pcall(UnitName, unit)
	return ok and type(name) == "string" and want.names[name:lower()] == true
end
-- nearer plates are drawn larger; nothing on a nameplate is measured (they can be restricted)
local function plateScore(plate)
	local f = plate.UnitFrame or plate
	local ok, s = pcall(f.GetEffectiveScale, f)
	return (ok and type(s) == "number") and s or 1
end
local function dropFindPlate(tgt)
	if not (tgt and tgt == NG.guideWaypoint and not tgt.manual) then return nil end
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then return nil end
	local now = GetTime()
	if now - dropSeen < 0.25 then
		if dropPlate and not (dropPlate:IsVisible() and plateUnit(dropPlate) == dropUnit) then dropPlate, dropUnit = nil, nil end
		return dropPlate
	end
	dropSeen = now
	local want = NG.CurrentTargets and NG:CurrentTargets()
	if not want then dropPlate, dropUnit = nil, nil; return nil end
	local best, bestUnit, bestScore
	if unitMatches(want, "target") and C_NamePlate.GetNamePlateForUnit then
		local tp = C_NamePlate.GetNamePlateForUnit("target")
		if tp and tp:IsVisible() then best, bestUnit = tp, plateUnit(tp) end
	end
	if not best then
		for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
			local unit = plateUnit(plate)
			if unit and plate:IsVisible() and unitMatches(want, unit) then
				local sc = plateScore(plate)
				if not bestScore or sc > bestScore then best, bestUnit, bestScore = plate, unit, sc end
			end
		end
		-- keep the current pick unless the new one is clearly nearer (no hopping between mobs)
		if best and dropPlate and dropPlate ~= best and dropPlate:IsVisible() and plateUnit(dropPlate) == dropUnit
			and unitMatches(want, dropUnit) and plateScore(dropPlate) > bestScore * 0.9 - 0.1 * 10000 then
			best, bestUnit = dropPlate, dropUnit
		end
	end
	dropPlate, dropUnit = best, bestUnit
	return dropPlate
end

-- Sit the label above a nameplate: the droplet on top, the title and yards under it, the
-- whole stack just above the plate, bobbing.
local function showOnPlate(tgt, plate, here)
	local f = worldLabel
	setLabelArt(tgt)
	f.arrow:Hide()
	local yards
	if here then
		yards = "You are here"
	elseif f._yards and (worldLabelAcc or 0) < 0.1 then
		yards = f._yards
	else
		worldLabelAcc = 0
		local d = NG.MapDistance and NG:MapDistance(tgt.mapID, tgt.x, tgt.y)
		if type(d) ~= "number" and C_Navigation and C_Navigation.GetDistance then d = C_Navigation.GetDistance() end
		yards = yardsText(d)
	end
	setLabelText(tgt.title or "", yards)
	if f._plate ~= plate or f._textDirty then
		f._plate, f._frozen, worldLabelNav = plate, nil, nil
		f._textDirty = nil
		-- text height from the font size, not measured (the label may hang on a restricted frame)
		local ts = tonumber(NG:Get("arrowTextSize")) or 11
		local lines = ((f._title or "") ~= "" and 1 or 0) + ((f._yards or "") ~= "" and 1 or 0)
		local textH = lines * (ts + 3) + 3
		f:ClearAllPoints()
		f:SetPoint("CENTER", plate, "TOP", 0, textH + 8)   -- the droplet's tip is the frame's centre
	end
	f:SetAlpha(1)
	hideGameTracker()
	f:Show()
	setBob(true)
	syncHudVisibility()
end

local function leavePlate()
	setBob(false)
	worldLabel._plate = nil
	worldLabel._frozen = nil
	worldLabelNav = nil
end

function NG:RefreshWorldLabel(force)
	if not worldLabel then return end
	local on = NG:Get("worldWaypointLabels")
	local tgt = currentTarget()
	-- A new current step must drop stale "You are here" text from the last point.
	-- Compared field by field: building a key string here every frame made garbage.
	local same = tgt and worldLabel._tgtRef == tgt and worldLabel._tgtKey == tgt.key and worldLabel._tgtTitle == tgt.title
		and worldLabel._tgtMap == tgt.mapID and worldLabel._tgtX == tgt.x and worldLabel._tgtY == tgt.y
	if not tgt then same = worldLabel._tgtRef == nil end
	if not same then
		worldLabel._tgtRef = tgt
		worldLabel._tgtKey, worldLabel._tgtTitle = tgt and tgt.key, tgt and tgt.title
		worldLabel._tgtMap, worldLabel._tgtX, worldLabel._tgtY = tgt and tgt.mapID, tgt and tgt.x, tgt and tgt.y
		worldLabel._angle = nil
		worldLabel._here = nil
		worldLabel._frozen = nil
		worldLabel._title = nil
		worldLabel._yards = nil
	end
	if not on or not tgt or NG:IsSuppressed() then
		clearOurPin()
		hideWorldLabel()
		if worldLabel then worldLabel:SetScript("OnUpdate", nil) end
		return
	end
	local here = stillHere(tgt) or labelIsHere(tgt)
	if dropOn then
		local plate = dropFindPlate(tgt)
		if plate then
			ensureNavPin(tgt)
			showOnPlate(tgt, plate, here)
			if not worldLabel:GetScript("OnUpdate") then
				worldLabelAcc = 0
				worldLabel:SetScript("OnUpdate", function(_, dt)
					worldLabelAcc = (worldLabelAcc or 0) + dt
					NG:RefreshWorldLabel()
				end)
			end
			return
		end
	end
	if worldLabel._plate then leavePlate() end
	-- Once arrived, freeze the marker in place and keep the text steady.
	-- Re-setting the pin or re-anchoring on a brief nav drop is what made
	-- it tick and flip between yards and "You are here".
	if here and worldLabel:IsShown() then
		if not worldLabel._frozen then freezeWorldLabel() end
		setLabelText(tgt.title or "", "You are here")
		hideGameTracker()
		if force then setLabelArt(tgt) end
		if not worldLabel:GetScript("OnUpdate") then
			worldLabel:SetScript("OnUpdate", function(_, dt)
				worldLabelAcc = (worldLabelAcc or 0) + dt
				NG:RefreshWorldLabel()
			end)
		end
		syncHudVisibility()
		return
	end
	if not ensureNavPin(tgt) then
		hideWorldLabel()
		return
	end
	if not worldLabel:GetScript("OnUpdate") then
		worldLabelAcc = 0
		worldLabel:SetScript("OnUpdate", function(_, dt)
			worldLabelAcc = (worldLabelAcc or 0) + dt
			NG:RefreshWorldLabel()
		end)
	end
	local nav = C_Navigation.GetFrame and C_Navigation.GetFrame()
	local valid = C_Navigation.HasValidScreenPosition and C_Navigation.HasValidScreenPosition()
	if not (nav and valid) then
		hideWorldLabel()
		return
	end
	if worldLabel._frozen then worldLabel._frozen = nil end
	anchorWorldLabel(nav)
	worldLabel:SetAlpha(1)
	hideGameTracker()
	setLabelArt(tgt)
	local title = tgt.title or ""
	local yards
	if here then
		yards = (isAreaTarget(tgt) and "In area" or "You are here")
	elseif not force and worldLabel._yards and (worldLabelAcc or 0) < 0.1 then
		-- Keep the last distance string; the frame is already glued to the
		-- navigation frame, so the client moves it every frame without us.
		yards = worldLabel._yards
	else
		worldLabelAcc = 0
		yards = yardsText(C_Navigation.GetDistance and C_Navigation.GetDistance())
	end
	setLabelText(title, yards)
	if here then
		worldLabel:Show()
		freezeWorldLabel()
		syncHudVisibility()
		return
	end
	local clamped = C_Navigation.WasClampedToScreen and C_Navigation.WasClampedToScreen()
	if clamped then
		-- off screen: point the small arrow by the waypoint's bearing from your facing
		-- (map maths, no measuring of the label, which hangs on a restricted frame)
		local facing = GetPlayerFacing and GetPlayerFacing()
		local east, north = NG:Offset(tgt.mapID, tgt.x, tgt.y)
		if facing and east and worldLabel.arrow.SetRotation then
			local now = GetTime()
			local dt = worldLabel._angleAt and (now - worldLabel._angleAt) or 0
			worldLabel._angleAt = now
			worldLabel._angle = easeAngle(worldLabel._angle, math.atan2(-east, north) - facing, dt)
			worldLabel.arrow:SetRotation(worldLabel._angle)
		end
	elseif worldLabel.arrow.SetRotation then
		worldLabel._angle = nil
		worldLabel.arrow:SetRotation(0)
	end
	if dropOn then worldLabel.arrow:SetShown(clamped and true or false) else worldLabel.arrow:Show() end
	worldLabel:Show()
	syncHudVisibility()
end

local function makeWorldLabel()
	local f = CreateFrame("Frame", "NolvusGuidesWorldLabel", UIParent)
	f:SetSize(80, 80)
	f:SetFrameStrata("HIGH")
	f:SetFrameLevel(50)
	f:EnableMouse(false)
	f:SetClampedToScreen(false)
	f:Hide()
	local circle = f:CreateTexture(nil, "ARTWORK")
	circle:SetPoint("CENTER", 0, 8)
	circle:SetSize(48, 48)
	f.circle = circle
	local mark = f:CreateTexture(nil, "OVERLAY")
	mark:SetPoint("CENTER", circle, "CENTER", 0, 0)
	mark:SetSize(28, 28)
	mark:Hide()
	f.mark = mark
	local arrow = f:CreateTexture(nil, "OVERLAY")
	arrow:SetPoint("CENTER", circle, "CENTER", 0, 0)
	arrow:SetSize(24, 24)
	arrow:Hide()
	f.arrow = arrow
	local drop = f:CreateTexture(nil, "ARTWORK")
	drop:SetSize(DROP_SIZE, DROP_SIZE)
	drop:SetPoint("BOTTOM", f, "CENTER", 0, 0)   -- the tip sits on the waypoint
	drop:Hide()
	f.drop = drop
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", circle, "BOTTOM", 0, -2)
	title:SetWidth(220)
	title:SetWordWrap(true)
	title:SetJustifyH("CENTER")
	if title.SetShadowColor then title:SetShadowColor(0, 0, 0, 1) end
	if title.SetShadowOffset then title:SetShadowOffset(1, -1) end
	f.title = title
	local yards = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	yards:SetPoint("TOP", title, "BOTTOM", 0, -1)
	yards:SetWidth(160)
	yards:SetJustifyH("CENTER")
	if yards.SetTextColor then yards:SetTextColor(1, 0.82, 0) end
	if yards.SetShadowColor then yards:SetShadowColor(0, 0, 0, 1) end
	if yards.SetShadowOffset then yards:SetShadowOffset(1, -1) end
	f.yards = yards
	-- Position is not updated here: the frame is point-anchored to
	-- C_Navigation.GetFrame(), so the client moves it every frame. OnUpdate
	-- only keeps the pin/text/clamp-arrow in sync.
	f:SetScript("OnUpdate", function(_, dt)
		worldLabelAcc = (worldLabelAcc or 0) + dt
		NG:RefreshWorldLabel()
	end)
	return f
end

-- Navigation display (3.0.53): the existing swinging arrow, a top GPS compass
-- strip (nearby map icons and yards), and in "All" a small ground chevron.
-- Modes: arrow (default), arrow_gps, gps (compass only, no arrows), all.
function NG:NavDisplay()
	return self:Get("navDisplay") or "arrow"
end
function NG:WantHudArrow()
	if self:IsSuppressed() or not self:Get("showArrow") then return false end
	local m = self:NavDisplay()
	return m == "arrow" or m == "arrow_gps" or m == "all"
end
function NG:WantCompass()
	if self:IsSuppressed() then return false end
	local m = self:NavDisplay()
	return m == "arrow_gps" or m == "gps" or m == "all"
end
function NG:WantGroundChevron()
	if self:IsSuppressed() then return false end
	return self:NavDisplay() == "all"
end

syncHudVisibility = function()
	if not arrow then return end
	-- the droplet carries the name and yards (including "You are here"): hide the
	-- HUD arrow's text so only one copy shows. Always apply the alpha; writing the
	-- distance every frame used to put it back after the first hide.
	local quiet = dropOn and worldLabel and worldLabel:IsShown() and worldLabel._art == "droplet" and true or false
	arrow._quiet = quiet
	local a = quiet and 0 or 1
	if label then label:SetAlpha(a) end
	if sub then sub:SetAlpha(a) end
	if etaFs then etaFs:SetAlpha(a) end
	if dot then dot:SetAlpha(a) end
	local show = NG:WantHudArrow() and currentTarget() ~= nil
	if show then
		if not arrow:IsShown() then
			arrow:Show()
			elapsed = 1
			arrow:SetScript("OnUpdate", update)
		end
	elseif arrow:IsShown() then
		arrow:Hide()
		arrow:SetScript("OnUpdate", nil)
	end
	if NG.RefreshGroundChevron then NG:RefreshGroundChevron() end
end

local function tryAtlas(tex, name)
	if not (tex and name and tex.SetAtlas and C_Texture and C_Texture.GetAtlasInfo) then return false end
	local info = C_Texture.GetAtlasInfo(name)
	if not info then return false end
	return pcall(tex.SetAtlas, tex, name, false)
end

local function tryFn(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
end

local function isSecret(v)
	return issecretvalue and v ~= nil and issecretvalue(v) or false
end

-- Compass -------------------------------------------------------------------
local compass, compassAcc, compassPool, compassLetters
local compassHere = {}
local COMPASS_PI, COMPASS_TWO = math.pi, math.pi * 2
-- Compass pins use the same game art as the minimap / world map (MapIcons).
-- No fallback ball or question-mark: if the real icon cannot be applied, skip the pin.
local COMPASS_LOOK = {
	questTurnIn = { atlas = "QuestTurnin" },
	questOffer  = { atlas = "QuestNormal" },
	taxi        = { file = "Interface\\Cursor\\Taxi" },
	vendor      = { file = "Interface\\Cursor\\Buy" },
	trainer     = { file = "Interface\\Cursor\\Trainer" },
	inn         = { file = "Interface\\Cursor\\Innkeeper" },
	rare        = { atlas = "VignetteKill" },
	dungeon     = { atlas = "Dungeon" },
	raid        = { atlas = "Raid" },
	mappin      = { atlas = "Waypoint-MapPin-Tracked" },
}
local TAXI_PLAIN = { taxinode_neutral = true, taxinode_alliance = true, taxinode_horde = true, flightpath = true }

local function compassWrap(a)
	a = (a + COMPASS_PI) % COMPASS_TWO
	if a < 0 then a = a + COMPASS_TWO end
	return a - COMPASS_PI
end

local function compassXY(p)
	if not p then return nil end
	if p.GetXY then return p:GetXY() end
	return p.x, p.y
end

local function compassNorm(x, y)
	if x == nil or y == nil then return nil end
	if x > 1 or y > 1 then return x / 100, y / 100 end
	return x, y
end

local function compassAtlas(atlas, kit)
	if not atlas or atlas == "" or isSecret(atlas) then return nil end
	if kit and kit ~= "" and not isSecret(kit) then atlas = string.format("%s-%s", kit, atlas) end
	return { atlas = atlas }
end

local function compassIndex(i)
	if type(i) ~= "number" or isSecret(i) then return nil end
	return { index = i }
end

local function compassAdd(list, kind, map, x, y, look, name, always)
	x, y = compassNorm(x, y)
	if not (map and x and y and look and (look.atlas or look.file or look.index)) then return end
	if isSecret(name) or (name ~= nil and type(name) ~= "string") then name = nil end
	list[#list + 1] = { kind = kind, map = map, x = x, y = y, look = look, name = name, always = always }
end

local function compassCollect()
	local list, map = {}, compassHere.map
	if not map then return list end
	for _, q in ipairs(tryFn(C_QuestLog.GetQuestsOnMap, map) or {}) do
		if q.x and q.y then
			local done = tryFn(C_QuestLog.IsComplete, q.questID)
			local look
			if done then
				look = COMPASS_LOOK.questTurnIn
			elseif q.isQuestStart or not q.inProgress then
				look = COMPASS_LOOK.questOffer
			end
			-- In-progress objectives have no API atlas; the old SuperTracked
			-- gold circle is what painted as plain yellow balls, so skip them.
			if look then
				compassAdd(list, "quest", map, q.x, q.y, look,
					tryFn(C_QuestLog.GetTitleForQuestID, q.questID), true)
			end
		end
	end
	if C_QuestLine then
		for _, o in ipairs(tryFn(C_QuestLine.GetAvailableQuestLines, map) or {}) do
			compassAdd(list, "offer", map, o.x, o.y, COMPASS_LOOK.questOffer, o.questName)
		end
	end
	if C_VignetteInfo then
		for _, g in ipairs(tryFn(C_VignetteInfo.GetVignettes) or {}) do
			local v = tryFn(C_VignetteInfo.GetVignetteInfo, g)
			if v then
				local p = tryFn(C_VignetteInfo.GetVignettePosition, g, map)
				local x, y = compassXY(p)
				compassAdd(list, "vignette", map, x, y, compassAtlas(v.atlasName), v.name)
			end
		end
	end
	if C_AreaPoiInfo then
		local function pois(fn)
			if type(fn) ~= "function" then return end
			for _, id in ipairs(tryFn(fn, map) or {}) do
				local info = tryFn(C_AreaPoiInfo.GetAreaPOIInfo, map, id)
				if info then
					local x, y = compassXY(info.position)
					compassAdd(list, "poi", map, x, y, compassAtlas(info.atlasName) or compassIndex(info.textureIndex), info.name)
				end
			end
		end
		pois(C_AreaPoiInfo.GetEventsForMap)
		pois(C_AreaPoiInfo.GetAreaPOIForMap)
	end
	if C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap then
		for _, d in ipairs(tryFn(C_EncounterJournal.GetDungeonEntrancesForMap, map) or {}) do
			local x, y = compassXY(d.position)
			compassAdd(list, "dungeon", map, x, y, compassAtlas(d.atlasName) or compassIndex(d.textureIndex), d.name)
		end
	end
	if C_TaxiMap and tryFn(C_TaxiMap.ShouldMapShowTaxiNodes, map) then
		for _, n in ipairs(tryFn(C_TaxiMap.GetTaxiNodesForMap, map) or {}) do
			local x, y = compassXY(n.position)
			local look
			if not isSecret(n.atlasName) and type(n.atlasName) == "string" and not TAXI_PLAIN[n.atlasName:lower()] then
				look = compassAtlas(n.atlasName, n.textureKit)
			end
			compassAdd(list, "taxi", map, x, y, look or COMPASS_LOOK.taxi, n.name)
		end
	end
	if C_Map.GetMapLinksForMap then
		for _, l in ipairs(tryFn(C_Map.GetMapLinksForMap, map) or {}) do
			local x, y = compassXY(l.position)
			compassAdd(list, "link", map, x, y, compassAtlas(l.atlasName) or compassIndex(l.textureIndex), l.name)
		end
	end
	if C_GossipInfo and C_GossipInfo.GetPoiForUiMapID then
		local id = tryFn(C_GossipInfo.GetPoiForUiMapID, map)
		local g = id and not isSecret(id) and tryFn(C_GossipInfo.GetPoiInfo, map, id)
		if g then
			local x, y = compassXY(g.position)
			compassAdd(list, "gossip", map, x, y, compassIndex(g.textureIndex), g.name)
		end
	end
	-- Inns, vendors, trainers, and flight masters: same Cursor / atlas art MapIcons uses.
	local fac = UnitFactionGroup and UnitFactionGroup("player")
	local facN = fac == "Alliance" and 1 or fac == "Horde" and 2 or nil
	local travel = NG.TravelData and NG:TravelData()
	if travel then
		for _, txi in ipairs(travel.taxi or {}) do
			if txi[5] == map and (txi[8] == 3 or txi[8] == facN) then
				compassAdd(list, "taxi", map, txi[6] / 100, txi[7] / 100, COMPASS_LOOK.taxi, txi[9])
			end
		end
	end
	local S = NG.ServicesData and NG:ServicesData()
	if S then
		local function eachService(entries, kind, look)
			for _, e in pairs(entries or {}) do
				local pos = e.pos
				if pos and pos[1] == map then
					compassAdd(list, kind, map, pos[2] / 100, pos[3] / 100, look, e.name)
				end
			end
		end
		eachService(S.vendors, "vendor", COMPASS_LOOK.vendor)
		eachService(S.trainers, "trainer", COMPASS_LOOK.trainer)
		eachService(S.innkeepers, "inn", COMPASS_LOOK.inn)
		for _, e in pairs(S.rares or {}) do
			local pos = e.pos
			if pos and pos[1] == map and e.kind == "rare" then
				compassAdd(list, "rare", map, pos[2] / 100, pos[3] / 100, COMPASS_LOOK.rare, e.name)
			end
		end
		for _, e in pairs(S.dungeonEntrances or {}) do
			for _, pos in ipairs(e.pos or {}) do
				if pos[1] == map then
					local look = (e.type == 2) and COMPASS_LOOK.raid or COMPASS_LOOK.dungeon
					compassAdd(list, e.type == 2 and "raid" or "dungeon", map, pos[2] / 100, pos[3] / 100, look, e.name)
				end
			end
		end
	end
	-- Guide / manual target as a highlighted pin. Skip a user-waypoint that is
	-- only the one we set for the in-world label, so it is not drawn twice.
	local tgt = currentTarget and currentTarget()
	if tgt and tgt.mapID and tgt.x and tgt.y then
		compassAdd(list, "waypoint", tgt.mapID, tgt.x, tgt.y, COMPASS_LOOK.mappin, tgt.title or "Waypoint", true)
	end
	return list
end

local function compassApplyAtlas(tex, atlas)
	if not (tex and tex.SetAtlas and atlas and atlas ~= "") then return false end
	if not pcall(tex.SetAtlas, tex, atlas, false) then return false end
	if tex.GetAtlas then
		local got = tex:GetAtlas()
		if got ~= nil and got ~= atlas then return false end
	end
	return true
end

local function compassSetLook(tex, look)
	if not tex then return false end
	tex:SetTexCoord(0, 1, 0, 1)
	if look and look.atlas and compassApplyAtlas(tex, look.atlas) then return true end
	if look and look.file and pcall(tex.SetTexture, tex, look.file) then return true end
	if look and look.index and C_Minimap and C_Minimap.GetPOITextureCoords then
		local x1, x2, y1, y2 = tryFn(C_Minimap.GetPOITextureCoords, look.index)
		if x1 then tex:SetTexture("Interface\\Minimap\\POIIcons"); tex:SetTexCoord(x1, x2, y1, y2); return true end
	end
	return false
end

local function compassPlace(region, rel, half, fov)
	local lim = fov / 2
	if fov >= COMPASS_TWO then lim = COMPASS_PI end
	if rel > lim or rel < -lim then return false end
	local px = rel / lim * half
	if region then
		region:ClearAllPoints()
		region:SetPoint("CENTER", compass.line, "CENTER", px, 0)
	end
	return true, px
end

local function compassPin(i)
	compassPool = compassPool or {}
	local p = compassPool[i]
	if p then return p end
	p = CreateFrame("Frame", nil, compass)
	p:SetSize(32, 32)
	p.icon = p:CreateTexture(nil, "ARTWORK")
	p.icon:SetPoint("CENTER")
	p.icon:SetSize(32, 32)
	p.dist = compass.labels:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	p.dist:SetPoint("BOTTOM", p, "TOP", 0, 1)
	p.dist:SetTextColor(1, 0.82, 0)
	if p.dist.SetShadowColor then p.dist:SetShadowColor(0, 0, 0, 1) end
	if p.dist.SetShadowOffset then p.dist:SetShadowOffset(1, -1) end
	p.count = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	p.count:SetPoint("TOP", p, "BOTTOM", 0, 0)
	p:EnableMouse(true)
	p:SetScript("OnEnter", function(self)
		if not (GameTooltip and self.members) then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		for _, m in ipairs(self.members) do
			GameTooltip:AddDoubleLine(tostring(m.it and m.it.name or "?"),
				string.format("%d yd", math.floor((m.d or 0) + 0.5)), 1, 1, 1, 1, 0.82, 0)
		end
		GameTooltip:Show()
	end)
	p:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	compassPool[i] = p
	return p
end

local function compassPaint()
	if not compass then return end
	local map, px, py = playerPosition()
	compassHere.map = map
	local facing = GetPlayerFacing and GetPlayerFacing()
	if facing ~= nil and isSecret(facing) then facing = nil end
	local half, fov = (600 - 28) / 2, COMPASS_PI
	if not facing then
		for _, l in ipairs(compassLetters) do l:Hide() end
		for _, p in ipairs(compassPool or {}) do p:Hide(); p.dist:Hide() end
		compass.none:Show()
		return
	end
	compass.none:SetShown(not map)
	for i, l in ipairs(compassLetters) do
		l:SetShown(compassPlace(l, compassWrap((i - 1) * COMPASS_PI / 2 + facing), half, fov))
	end
	if not compass.list or (GetTime() - (compass.collected or 0)) > 1 then
		compass.list = map and compassCollect() or {}
		compass.collected = GetTime()
	end
	local vis = {}
	for _, it in ipairs(compass.list) do
		local east, north, d = NG:Offset(it.map, it.x, it.y)
		if east and (it.always or d <= 1000) then
			local b = math.atan2(east, north)
			local ok, px = compassPlace(nil, compassWrap(b + facing), half, fov)
			if ok then
				local sc = 1
				if not it.always then sc = math.max(0.6, 1 - 0.4 * math.min(1, d / 1000)) end
				vis[#vis + 1] = { it = it, d = d, x = px, size = 32 * sc, base = sc, rel = math.abs(compassWrap(b + facing)), members = {} }
			end
		end
	end
	table.sort(vis, function(a, b)
		if (a.it.always and 1 or 0) ~= (b.it.always and 1 or 0) then return a.it.always and true or false end
		return a.d < b.d
	end)
	for i = #vis, 16, -1 do vis[i] = nil end
	local shown = {}
	for _, v in ipairs(vis) do
		local host
		for _, s in ipairs(shown) do
			if math.abs(s.x - v.x) < (s.size + v.size) / 2 * 0.9 then host = s; break end
		end
		if host then
			host.members[#host.members + 1] = v
		else
			v.members[1] = v
			shown[#shown + 1] = v
		end
	end
	local centre
	for _, v in ipairs(shown) do
		if not centre or v.rel < centre.rel then centre = v end
	end
	local n = 0
	for _, v in ipairs(shown) do
		n = n + 1
		local p = compassPin(n)
		p:SetSize(v.size, v.size)
		p.icon:SetSize(v.size, v.size)
		p:ClearAllPoints()
		p:SetPoint("CENTER", compass.line, "CENTER", v.x, 0)
		local look = v.it.look
		if p.look ~= look and not compassSetLook(p.icon, look) then
			look = nil
			for _, m in ipairs(v.members) do
				if m.it and m.it.look and compassSetLook(p.icon, m.it.look) then
					look = m.it.look
					break
				end
			end
			if not look then
				p.look = nil
				p:Hide()
				p.dist:Hide()
				n = n - 1
			else
				p.look = look
			end
		else
			if p.look ~= look then p.look = look end
		end
		if look then
		p.members = v.members
		p.dist:SetText(string.format("%d yd", math.floor(v.d + 0.5)))
		p.dist:ClearAllPoints()
		p.dist:SetPoint("BOTTOM", compass.line, "CENTER", v.x, v.size / 2 + 1)
		p.dist:SetShown(v.d <= 100 or v == centre)
		p.count:SetText(#v.members > 1 and ("+" .. (#v.members - 1)) or "")
		p.count:SetShown(#v.members > 1)
		p:Show()
		v.pin = p
		end
	end
	for i = n + 1, #(compassPool or {}) do compassPool[i]:Hide(); compassPool[i].dist:Hide() end
	if centre and centre.it.name and centre.it.name ~= "" and centre.rel <= math.rad(20) then
		local nm = centre.it.name
		if #centre.members > 1 then nm = nm .. "  +" .. (#centre.members - 1) end
		compass.nameLabel:SetText(nm)
		compass.nameLabel:ClearAllPoints()
		compass.nameLabel:SetPoint("BOTTOM", compass.line, "CENTER", 0, 28)
		compass.nameLabel:Show()
	else
		compass.nameLabel:Hide()
	end
end

local function makeCompass()
	if compass then return compass end
	local f = CreateFrame("Frame", "NolvusGuidesCompass", UIParent)
	f:SetFrameStrata("MEDIUM")
	f:SetSize(600, 34)
	f:SetPoint("TOP", UIParent, "TOP", 0, -30)
	f:EnableMouse(false)
	f.line = f:CreateTexture(nil, "ARTWORK")
	f.line:SetColorTexture(1, 0.82, 0, 0.9)
	f.line:SetPoint("LEFT", f, "LEFT", 14, -6)
	f.line:SetPoint("RIGHT", f, "RIGHT", -14, -6)
	f.line:SetHeight(2)
	f.arrowL = f:CreateTexture(nil, "ARTWORK")
	f.arrowR = f:CreateTexture(nil, "ARTWORK")
	for i, a in ipairs({ f.arrowL, f.arrowR }) do
		if not tryAtlas(a, "talents-arrow-head-yellow") then a:SetColorTexture(1, 0.82, 0) end
		a:SetSize(14, 14)
		if a.SetRotation then a:SetRotation(i == 1 and -COMPASS_PI / 2 or COMPASS_PI / 2) end
	end
	f.arrowL:SetPoint("RIGHT", f.line, "LEFT", 4, 0)
	f.arrowR:SetPoint("LEFT", f.line, "RIGHT", -4, 0)
	f.mark = f:CreateTexture(nil, "OVERLAY")
	f.mark:SetColorTexture(1, 1, 1, 1)
	f.mark:SetVertexColor(1, 0.82, 0, 1)
	f.mark:SetSize(3, 18)
	f.mark:SetPoint("CENTER", f.line, "CENTER", 0, 0)
	f.labels = CreateFrame("Frame", nil, f)
	f.labels:SetAllPoints()
	f.labels:SetFrameLevel((f:GetFrameLevel() or 1) + 10)
	compassLetters = {}
	for _, t in ipairs({ "N", "E", "S", "W" }) do
		local l = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		l:SetText(t)
		l:SetTextColor(1, 0.82, 0)
		if l.SetFont then
			local file = (GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()) or "Fonts\\FRIZQT__.TTF"
			l:SetFont(file, 14, "OUTLINE")
		end
		compassLetters[#compassLetters + 1] = l
	end
	f.nameLabel = f.labels:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.nameLabel:SetTextColor(1, 1, 1)
	if f.nameLabel.SetWordWrap then f.nameLabel:SetWordWrap(false) end
	f.nameLabel:SetWidth(540)
	f.nameLabel:Hide()
	f.none = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.none:SetPoint("TOP", f, "BOTTOM", 0, -2)
	f.none:SetText("No position here")
	f.none:SetTextColor(0.7, 0.7, 0.7)
	f.none:Hide()
	f:Hide()
	compass = f
	compassPool = {}
	return f
end

local function compassOnUpdate(_, dt)
	if not compass or not compass:IsShown() then return end
	compassAcc = (compassAcc or 0) + dt
	-- Position of the letters follows facing every frame so the strip stays
	-- smooth; icon collection is already once a second inside paint.
	if compassAcc < 0.03 then
		-- Still move N/E/S/W with facing even on the short ticks.
		local facing = GetPlayerFacing and GetPlayerFacing()
		if facing and not isSecret(facing) then
			local half, fov = (600 - 28) / 2, COMPASS_PI
			for i, l in ipairs(compassLetters or {}) do
				l:SetShown(compassPlace(l, compassWrap((i - 1) * COMPASS_PI / 2 + facing), half, fov))
			end
		end
		return
	end
	compassAcc = 0
	compassPaint()
end

function NG:RefreshCompass()
	if not NG:WantCompass() then
		if compass then
			compass:SetScript("OnUpdate", nil)
			compass:Hide()
		end
		return
	end
	makeCompass()
	compass:Show()
	compass:SetScript("OnUpdate", compassOnUpdate)
	compassAcc = 1
	compassPaint()
end

-- Ground chevron (All mode only): a small game-art arrow on an ellipse around
-- the centre of the 3D view, pointing at the current target.
local ground, groundAcc, groundHeavy, groundAngle, groundTgt
local GROUND_LIGHT, GROUND_HEAVY = 0, 0.1

local function makeGround()
	if ground then return ground end
	local f = CreateFrame("Frame", "NolvusGuidesGround", UIParent)
	f:SetSize(48, 80)
	f:SetFrameStrata("MEDIUM")
	f:SetFrameLevel(3)
	f:EnableMouse(false)
	f.arrow = f:CreateTexture(nil, "ARTWORK")
	f.arrow:SetSize(24, 24)
	f.arrow:SetPoint("TOP", f, "TOP", 0, 0)
	if not tryAtlas(f.arrow, "Navigation-Tracked-Arrow") then
		f.arrow:SetTexture("Interface\\Minimap\\MiniMap-DeadArrow")
	end
	f.ping = f:CreateTexture(nil, "OVERLAY")
	f.ping:SetTexture("Interface\\Minimap\\UI-Minimap-Ping-Expand")
	f.ping:SetSize(40, 40)
	f.ping:SetPoint("CENTER", f.arrow, "CENTER")
	f.ping:SetVertexColor(1, 1, 0)
	f.ping:Hide()
	f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.label:SetPoint("TOP", f.arrow, "BOTTOM", 0, -1)
	f.label:SetTextColor(1, 0.91, 0.55)
	if f.label.SetShadowColor then f.label:SetShadowColor(0, 0, 0, 1) end
	if f.label.SetShadowOffset then f.label:SetShadowOffset(1, -1) end
	f.dist = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.dist:SetPoint("TOP", f.label, "BOTTOM", 0, 0)
	f.dist:SetTextColor(1, 0.82, 0)
	if f.dist.SetShadowColor then f.dist:SetShadowColor(0, 0, 0, 1) end
	if f.dist.SetShadowOffset then f.dist:SetShadowOffset(1, -1) end
	f:Hide()
	ground = f
	return f
end

local function hideGround()
	if ground then
		ground:Hide()
		if ground.ping then ground.ping:Hide() end
	end
end

local function groundCentre()
	local world = _G.WorldFrame
	if world and world.GetCenter then
		local ok, x, y = pcall(world.GetCenter, world)
		if ok and type(x) == "number" then return x, y end
	end
	return (UIParent:GetWidth() or 1024) * 0.5, (UIParent:GetHeight() or 768) * 0.5
end

local function placeGround(angle, size)
	-- Same ellipse mapping as the orbiting HUD arrow, but a small chevron.
	local w, h = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
	local rx = w * size * 0.09 * 0.5
	local ry = h * size * 0.09 * 0.6 * 0.6
	local cx, cy = groundCentre()
	ground:ClearAllPoints()
	ground:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx - rx * math.sin(angle), cy + ry * math.cos(angle))
	if ground.arrow.SetRotation then ground.arrow:SetRotation(angle) end
end

local function groundUpdate(_, dt)
	if not NG:WantGroundChevron() then hideGround(); if ground then ground:SetScript("OnUpdate", nil) end; return end
	local tgt = currentTarget()
	if not tgt then hideGround(); return end
	groundAcc = (groundAcc or 0) + dt
	groundHeavy = (groundHeavy or 0) + dt
	local facing = GetPlayerFacing()
	if not facing then return end
	local east, north, dist = NG:Offset(tgt.mapID, tgt.x, tgt.y)
	if not east then hideGround(); return end
	makeGround()
	if groundTgt ~= tgt then groundTgt, groundAngle = tgt, nil end
	groundAngle = easeAngle(groundAngle, math.atan2(-east, north) - facing, dt)
	local angle = groundAngle
	if groundAcc >= GROUND_LIGHT then
		groundAcc = 0
		placeGround(angle, NG:Get("arrowOrbit") or 7)
	end
	if groundHeavy >= GROUND_HEAVY then
		groundHeavy = 0
		local title = tgt.title or ""
		if ground._title ~= title then ground._title = title; ground.label:SetText(title) end
		local text
		if tgt.arrived or tgt._here or (tgt.radius or NG:Get("arrowClearDist") or 0) > 0 and dist <= (tgt.radius or NG:Get("arrowClearDist")) then
			text = "You are here"
		else
			text = string.format("%d yd", math.floor(dist + 0.5))
		end
		if ground._yards ~= text then ground._yards = text; ground.dist:SetText(text) end
		if dist <= 12 then
			local pulse = 0.55 + 0.45 * math.abs(math.sin((GetTime() or 0) * 3))
			ground.ping:SetAlpha(0.7 * pulse)
			ground.ping:Show()
		else
			ground.ping:Hide()
		end
	end
	if not ground:IsShown() then ground:Show() end
end

function NG:RefreshGroundChevron()
	if not NG:WantGroundChevron() or not currentTarget() then
		hideGround()
		if ground then ground:SetScript("OnUpdate", nil) end
		return
	end
	makeGround()
	ground:SetScript("OnUpdate", groundUpdate)
	groundAcc, groundHeavy = GROUND_LIGHT, GROUND_HEAVY
	groundUpdate(ground, 0)
end

function NG:RefreshNavDisplay()
	if self.RefreshArrow then self:RefreshArrow() end
	self:RefreshCompass()
	self:RefreshGroundChevron()
end


NG:AddModule("Arrow", function()
	arrow = CreateFrame("Button", "NolvusGuidesArrow", UIParent)
	arrow:SetSize(64, 64)
	arrow:SetFrameStrata("MEDIUM")
	arrow:SetClampedToScreen(true)
	arrow:EnableMouse(true)
	arrow:RegisterForDrag("LeftButton")
	arrow:RegisterForClicks("RightButtonUp")
	arrow:SetScript("OnDragStart", function(self)
		if not NG:Get("lockFrames") and not orbiting() then self:StartMoving() end
	end)
	arrow:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if not orbiting() then NG:SavePosition("arrow", self) end
	end)
	arrow:SetScript("OnClick", showMenu)
	tex = arrow:CreateTexture(nil, "ARTWORK")
	NG.arrowTexture = tex
	setArt(tex, iconPath())
	tex:SetPoint("CENTER")
	tex:SetSize(arrowSize())
	if solidStyle() then makeSolid() end
	dot = arrow:CreateTexture(nil, "OVERLAY")
	dot:SetSize(20, 20)
	dot:SetPoint("CENTER", arrow, "CENTER", 0, -arrowSize() * 0.5 - 4)
	dot:Hide()
	label = NG:CreateText(arrow, "OVERLAY", NG:Get("arrowTextSize"))
	label:SetPoint("TOP", arrow, "BOTTOM", 0, -5)
	label:SetWidth(400)
	label:SetWordWrap(true)
	sub = NG:CreateText(arrow, "OVERLAY", NG:Get("arrowTextSize"))
	sub:SetPoint("TOP", label, "BOTTOM", 0, 0)
	etaFs = NG:CreateText(arrow, "OVERLAY", NG:Get("arrowTextSize"))
	etaFs:SetPoint("LEFT", sub, "RIGHT", 8, 0)
	styleText(label, NG:Get("arrowTextSize"), 1, 1, 1)
	styleText(sub, NG:Get("arrowTextSize"), 1, 0.82, 0)
	styleText(etaFs, NG:Get("arrowTextSize"), 1, 0.82, 0)
	NG:RestorePosition("arrow", arrow, "TOP", 0, -120)
	arrow:Hide()

	NG:On("USER_WAYPOINT_UPDATED", syncGamePin)
	NG:On("PLAYER_ENTERING_WORLD", function() syncGamePin(); onRevive() end)
	local function retargetAfterQuest()
		releaseOverridePin()
		if NG.RefreshArrow then NG:RefreshArrow() end
		if NG.RefreshNavDisplay then NG:RefreshNavDisplay() end
		if NG.RefreshPins then NG:RefreshPins() end
	end
	NG:On("QUEST_ACCEPTED", retargetAfterQuest)
	-- When the game switches what it super-tracks, put the marker back on the arrow's target
	-- at once (not only on the next refresh). Registered on its own frame, guarded, so a
	-- client without this event changes nothing.
	local superWatch = CreateFrame("Frame")
	if pcall(superWatch.RegisterEvent, superWatch, "SUPER_TRACKING_CHANGED") then
		superWatch:SetScript("OnEvent", function()
			if worldLabel and NG.RefreshWorldLabel then NG:RefreshWorldLabel(true) end
		end)
	end
	NG:On("QUEST_TURNED_IN", retargetAfterQuest)
	NG:On("QUEST_LOG_UPDATE", function()
		if NG.RefreshArrow then NG:RefreshArrow() end
		if NG.RefreshNavDisplay then NG:RefreshNavDisplay() end
		if NG.RefreshPins then NG:RefreshPins() end
	end)
	NG:On("PLAYER_DEAD", onDeath)
	NG:On("PLAYER_ALIVE", onRevive)
	NG:On("PLAYER_UNGHOST", onRevive)
	NG:On("ZONE_CHANGED_NEW_AREA", function() if isDown() then refreshCorpse() end end)
	NG:Watch({ "showCorpseArrow" }, refreshCorpse)
	NG:Watch({ "showArrow", "arrowScale", "arrowTextSize", "arrowStyle", "arrowIcon", "arrowOrbit", "lockFrames",
		"suppressed", "ui.classAccent", "theme", "customColors", "font", "arrowDirColor", "arrowColorBad", "arrowColorMiddle",
		"arrowColorGood", "arrowColorExact", "clearFinalOnReach", "autoWaypoints" }, function() NG:ReevaluateNavTarget() end)
	NG:Watch({ "position:arrow" }, function() NG:RefreshArrow() end)
	NG:Watch({ "worldWaypointLabels" }, function() NG:ReevaluateNavTarget() end)
	dropOn = NG:Get("worldDroplet") and true or false
	NG:Watch({ "worldDroplet" }, function()
		dropOn = NG:Get("worldDroplet") and true or false
		if worldLabel then
			setBob(false)
			worldLabel._plate, worldLabel._art, dropPlate, dropSeen, dropUnit = nil, nil, nil, 0, nil
			worldLabelNav = nil
		end
		NG:ReevaluateNavTarget()
	end)
	NG:Watch({ "dropletSize", "dropletColor" }, function()
		if worldLabel and worldLabel.drop then
			worldLabel.drop:SetSize(dropSize(), dropSize())
			worldLabel.drop:SetVertexColor(dropColor())
			worldLabel._textDirty = true
		end
	end)
	-- a nameplate came or went (a mob died or walked off): look again on the next refresh
	NG:On("NAME_PLATE_UNIT_REMOVED", function(_, unit)
		if not dropOn then return end
		dropSeen = 0
		if unit == dropUnit then dropPlate, dropUnit = nil, nil end
	end)
	NG:On("NAME_PLATE_UNIT_ADDED", function() if dropOn then dropSeen = 0 end end)
	NG:On("UNIT_QUEST_LOG_CHANGED", function(_, unit)
		if dropOn and unit == "player" then dropSeen = 0 end
	end)
	NG:Watch({ "navDisplay", "showArrow", "suppressed", "framesShown", "arrowOrbit" }, function() NG:ReevaluateNavTarget() end)
	worldLabel = makeWorldLabel()
	NG.arrow = arrow
	NG:RefreshArrow()
	NG:RefreshNavDisplay()
end)
