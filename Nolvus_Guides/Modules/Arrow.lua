-- Nolvus Guides: waypoint arrow and waypoint list.
-- The arrow points at the active target: your own waypoints first (the game's Ctrl+click
-- map pin, Ctrl or Shift + right-click on the world map, or /ng way), else the guide's
-- next point (Engine.lua). Your waypoints work as a short list: reaching one that has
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
-- It redraws on a timer only while shown; with nothing to point at, OnUpdate is removed.
--
-- Under the distance it shows the time to arrive (Dugi's "tta": distance change over the
-- last seconds, "***" while you are not getting closer). The arrow is tinted by how well
-- you face the target: bad (facing away) through middle and good to exact (facing it), the
-- colours and ranges of Dugi's arrow. While you are dead or a ghost it points at your
-- corpse ("My Corpse"), ahead of every other target, and never clears it on arrival; it
-- goes when you are alive again. A short ping plays when one of your waypoints or a guide
-- point is reached.
local _, NG = ...

local MEDIA = "Interface\\AddOns\\Nolvus_Guides\\Media\\"
local ICONS = {
	nav      = MEDIA .. "ArrowNav",
	super    = MEDIA .. "ArrowSuper",
	quest    = MEDIA .. "ArrowQuest",
	vignette = MEDIA .. "ArrowVignette",
}
local NATIVE = 128
local BASE   = 64                -- size at arrowScale 1; scale 2.0 = native 128 px

local arrow, tex, dot, label, sub, etaFs

-- Text the way Dugi's arrow shows it (arrow.lua 447-457, 1923-1988): the name in white, the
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
local PING_FILE = 567455   -- sound/interface/magicclick.ogg, the file Dugi's waypoint ping plays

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

local function playerPosition()
	local mapID = C_Map.GetBestMapForUnit("player")
	if not mapID then return end
	local pos = C_Map.GetPlayerMapPosition(mapID, "player")
	if not pos then return end
	local px, py = pos:GetXY()
	return mapID, px, py
end

-- Where a map point lies from the player: yards east, yards north, straight-line yards.
-- nil when it cannot be told (no position here, or another continent). World positions
-- come from C_Map.GetWorldPosFromMapPos for both ends, so different zone maps compare fine.
function NG:Offset(mapID, x, y)
	local m, px, py = playerPosition()
	if not m then return end
	local cp, wx, wy = worldPos(m, px, py)
	local ct, tx, ty = worldPos(mapID, x, y)
	local a = mapAxes(m)
	if not (cp and ct and a) or cp ~= ct then return end
	local dx, dy = tx - wx, ty - wy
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
local function syncGamePin()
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
-- Dugi (Corpse.lua): on death it drops a "My Corpse" waypoint where you died, takes it off
-- when you are alive again, and does nothing inside instances. The other guide addon asks the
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
-- Dugi plays sound file 567455 when a waypoint is reached (arrow.lua 2645, 2653), through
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
-- Dugi (arrow.lua 1923-1983): once a second, speed = distance closed / seconds, averaged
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
-- Dugi (arrow.lua 399-433, 2060-2075): facing the target is 1, facing away is 0. 0 to 1/3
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
	local s = math.min(NATIVE, BASE * NG:Get("arrowScale"))
	return s, s
end

local function arrived(text)
	tex:SetAlpha(0.35)
	status(text)
	if orbiting() then placeOrbit(0) end
end

local function update(_, dt)
	elapsed = elapsed + dt
	if elapsed < NG:Get("updateInterval") / 1000 then return end
	elapsed = 0
	local facing = GetPlayerFacing()
	if not (facing and target) then
		tex:SetAlpha(0.25); status("No position here")
		return
	end
	local east, north, dist = NG:Offset(target.mapID, target.x, target.y)
	if not east then
		tex:SetAlpha(0.25); status("Different continent")
		return
	end
	if target.corpse then
		-- Your corpse stays until you are alive again; arriving only dims the arrow.
		local near = NG:Get("arrowClearDist")
		if near > 0 and dist <= near then
			arrived("You are here")
			return
		end
	elseif target.manual then
		-- Your own waypoint: at the arrival distance it is done. One with another behind it
		-- is removed and the arrow turns to the next; the last is cleared if that is on.
		local near = NG:Get("arrowClearDist")
		if near > 0 and dist <= near then
			if #manual > 1 or NG:Get("clearFinalOnReach") then
				ping()
				NG:RemoveWaypoint(target)
				return
			end
			arrived("You are here")
			return
		end
	else
		-- A guide point: within its own arrival distance, say so and tell the guide once.
		local radius = target.radius or NG:Get("arrowClearDist")
		if radius > 0 and dist <= radius then
			arrived("You are here")
			if not target.arrived then
				target.arrived = true
				ping()
				if NG.guide and NG.guide.onArrive then NG.guide.onArrive(target) end
			end
			return
		end
		if target.arrived and dist > radius * 2 then target.arrived = nil end
	end
	-- Bearing counter-clockwise from north (same convention as GetPlayerFacing).
	local angle = math.atan2(-east, north) - facing
	tex:SetRotation(angle)
	tex:SetAlpha(1)
	tint(angle)
	if dot:IsShown() then
		local d = tex:GetWidth() * 0.5 + 10
		dot:ClearAllPoints()
		dot:SetPoint("CENTER", arrow, "CENTER", d * math.sin(angle), -d * math.cos(angle))
	end
	if orbiting() then placeOrbit(angle) end
	if etaTarget ~= target then resetEta(target) end
	sampleEta(dist)
	status(string.format("%d yd", dist + 0.5), etaText)
end

function NG:RefreshArrow()
	if not arrow then return end
	target = currentTarget()
	if etaTarget ~= target then resetEta(target) end
	local show = self:Get("showArrow") and not self:IsSuppressed() and target ~= nil
	local w, h = arrowSize()
	tex:SetTexture(iconPath())
	tex:SetSize(w, h)
	if self:Get("arrowDirColor") then lastTint = nil else untint() end
	arrow:SetMovable(not self:Get("lockFrames") and not orbiting())
	local ts = self:Get("arrowTextSize")
	styleText(label, ts, 1, 1, 1)
	styleText(sub, ts, 1, 0.82, 0)
	styleText(etaFs, ts, 1, 0.82, 0)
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
	tex:SetTexture(iconPath())
	tex:SetPoint("CENTER")
	tex:SetSize(arrowSize())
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
	NG:On("PLAYER_DEAD", onDeath)
	NG:On("PLAYER_ALIVE", onRevive)
	NG:On("PLAYER_UNGHOST", onRevive)
	NG:On("ZONE_CHANGED_NEW_AREA", function() if isDown() then refreshCorpse() end end)
	NG:Watch({ "showCorpseArrow" }, refreshCorpse)
	NG:Watch({ "showArrow", "arrowScale", "arrowTextSize", "arrowStyle", "arrowIcon", "arrowOrbit", "lockFrames",
		"suppressed", "theme", "customColors", "font", "arrowDirColor", "arrowColorBad", "arrowColorMiddle",
		"arrowColorGood", "arrowColorExact" }, function() NG:RefreshArrow() end)
	NG:Watch({ "position:arrow" }, function() NG:RefreshArrow() end)
	NG.arrow = arrow
	NG:RefreshArrow()
end)
