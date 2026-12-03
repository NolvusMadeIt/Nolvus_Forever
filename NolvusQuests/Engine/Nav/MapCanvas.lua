












































































local ADDON, ns = (...), NolvusQuests
local MapCanvas = {}
ns.MapCanvas = MapCanvas

local views = {}

local View = {}
View.__index = View




local function fire(view, what, elapsed)
	local list, muted = view.listeners, view.muted
	if what == "show" then wipe(muted) end
	for i = 1, #list do
		local fn = list[i]
		if not muted[fn] then
			local ok, err = pcall(fn, view, what, elapsed)
			if not ok then
				muted[fn] = true
				ns.NoteError(err)
				geterrorhandler()(err)
			end
		end
	end
end


local function read(view)
	local map, canvas = view.map, view.canvas
	local id = map:GetMapID()
	local w, h = canvas:GetWidth() or 0, canvas:GetHeight() or 0
	local s = map.GetCanvasScale and map:GetCanvasScale() or 1
	if not s or s <= 0 then s = 1 end
	local z = 0
	if map.GetCanvasZoomPercent and (not map.HasZoomLevels or map:HasZoomLevels()) then
		z = map:GetCanvasZoomPercent() or 0
		if z < 0 then z = 0 elseif z > 1 then z = 1 end
	end
	local ps = map.GetGlobalPinScale and map:GetGlobalPinScale() or 1
	local a = map.GetGlobalAlpha and map:GetGlobalAlpha() or 1
	return id, w, h, s, z, ps, a
end

local function update(view, elapsed)
	local id, w, h, s, z, ps, a = read(view)
	local first = not view.shown
	local mapChanged = id ~= view.mapID
	local sized = w ~= view.width or h ~= view.height
	local scaled = s ~= view.scale or z ~= view.zoom or ps ~= view.pinScale
	local faded = a ~= view.alpha
	view.mapID, view.width, view.height, view.scale, view.zoom, view.pinScale, view.alpha = id, w, h, s, z, ps, a
	if first then
		view.shown = true
		fire(view, "show")
	elseif mapChanged then
		fire(view, "map")
	else
		if sized then fire(view, "size") end
		if scaled then fire(view, "scale") end
		if faded then fire(view, "alpha") end
	end
	if elapsed then fire(view, "tick", elapsed) end
end

function View:Level(levelType)
	local map = self.map
	local levels = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
	local level = levels and levels.GetValidFrameLevel and levels:GetValidFrameLevel(levelType)
	return level or self.canvas:GetFrameLevel() + 1
end

function View:PinScale(startScale, endScale)
	return (startScale + (endScale - startScale) * (self.zoom or 0)) * (self.pinScale or 1) / (self.scale or 1)
end

function MapCanvas.Watch(map, fn)
	local view = views[map]
	if not view then
		if not (type(map) == "table" and map.GetMapID and map.GetCanvas) then return nil end
		local canvas = map:GetCanvas()
		if not canvas then return nil end
		view = setmetatable({ map = map, canvas = canvas, shown = false, listeners = {}, muted = {} }, View)
		local f = ns.CreateFrameUnder("Frame", nil, canvas)
		f:SetScript("OnUpdate", ns.Safe(function(_, elapsed) update(view, elapsed or 0) end))
		f:SetScript("OnHide", function()
			if not view.shown then return end
			view.shown = false
			fire(view, "hide")
		end)
		f:SetShown(not ns.Hidden())
		view.frame = f
		views[map] = view
	end
	if fn then view.listeners[#view.listeners + 1] = fn end
	return view
end


ns.On("NOLVUSQUESTS_HIDDEN", function(hidden)
	for _, view in pairs(views) do view.frame:SetShown(not hidden) end
end)

local added, onAdd = {}, {}

function MapCanvas.Add(map, covers)
	if not (type(map) == "table" and map.GetMapID and map.GetCanvas) or map == WorldMapFrame then return end
	for i = 1, #added do if added[i].map == map then return end end
	covers = covers and true or false
	added[#added + 1] = { map = map, covers = covers }
	for i = 1, #onAdd do
		local h = onAdd[i]
		if h.covers or not covers then ns.SafeCall(h.fn, map) end
	end
end

function MapCanvas.OnAdd(fn, covers)
	local h = { fn = fn, covers = covers and true or false }
	onAdd[#onAdd + 1] = h
	for i = 1, #added do
		local a = added[i]
		if h.covers or not a.covers then ns.SafeCall(fn, a.map) end
	end
end


function MapCanvas.Get(map)
	return views[map]
end





























local WORLD = 947
local ART_LEVELS = 82
local FILL = 0.5
local ZOOM_SPAN = math.log(4)
local OM_PIN_LEVELS = { PIN_FRAME_LEVEL_QUEST_BLOB = 1 }

local om = { zoom = 0 }
local host
local worldView



local cover = {}
local coverLevels = {}
function coverLevels:GetValidFrameLevel(levelType) return host:GetFrameLevel() + (OM_PIN_LEVELS[levelType] or 2) end
function cover:GetMapID() return om.map end
function cover:GetCanvas() return host end
function cover:GetCanvasScale() return om.canvas and om.canvas:GetScale() or 1 end
function cover:HasZoomLevels() return true end
function cover:GetCanvasZoomPercent() return om.zoom end
function cover:GetGlobalPinScale() return WorldMapFrame.GetGlobalPinScale and WorldMapFrame:GetGlobalPinScale() or 1 end
function cover:GetGlobalAlpha() return 1 end
function cover:GetPinFrameLevelsManager() return coverLevels end

local function api()
	local O = _G.OpenMapAPI
	if type(O) == "table" and O.major == 1 and type(O.IsStitched) == "function" and type(O.WorldFromMap) == "function" then return O end
end




local function findView(parent, sc, canvas, relPoint, sameSize)
	local kids = { parent:GetChildren() }
	for i = 1, #kids do
		local f = kids[i]
		if f ~= sc and f ~= canvas and f:IsShown() and f:GetNumPoints() > 0 and select(2, f:GetPoint(1)) == sc then
			local c = f:GetChildren()
			if c and c:GetNumPoints() == 1 then
				local point, rel, relPoint2 = c:GetPoint(1)
				if point == "TOPLEFT" and rel == f and relPoint2 == relPoint
					and (not sameSize or (c:GetWidth() == canvas:GetWidth() and c:GetHeight() == canvas:GetHeight())) then
					return f, c
				end
			end
		end
	end
end


local function worldRect(O, mapID)
	if not mapID then return nil end
	local ok, l, t = pcall(O.WorldFromMap, mapID, 0, 0)
	local ok2, r, b = pcall(O.WorldFromMap, mapID, 1, 1)
	if ok and ok2 and type(l) == "number" and type(t) == "number" and type(r) == "number" and type(b) == "number"
		and r > l and b > t then
		return l, t, r, b
	end
end



local function padMap(O, f, c, W, H, px)
	if type(O.MapAt) ~= "function" then return om.map end
	local _, _, _, x, y = c:GetPoint(1)
	if type(x) ~= "number" or type(y) ~= "number" then return om.map end
	local ok, m = pcall(O.MapAt, -x / W, y / H)
	if not (ok and type(m) == "number") then return om.map end
	local spanU, spanV = FILL * f:GetWidth() / (W * px), FILL * f:GetHeight() / (H * px)
	local pick
	for _ = 1, 8 do
		local l, t, r, b = worldRect(O, m)
		if l then
			pick = m
			if r - l >= spanU or b - t >= spanV then break end
		end
		local info = C_Map.GetMapInfo(m)
		local parent = info and info.parentMapID
		if not parent or parent == 0 or parent == WORLD then break end
		m = parent
	end
	return pick or om.map
end

local function drop()
	if not om.frame then return end
	om.frame, om.canvas, om.kind = nil, nil, nil
	if worldView then worldView.covered = false end
	if host then host:Hide() end
end



local function followOpenMap(view, what)
	if what == "hide" then return drop() end
	if what ~= "tick" then return end
	local O, canvas = api(), view.canvas
	if not O or canvas:GetAlpha() > 0 then return drop() end
	local okS, stitched = pcall(O.IsStitched)
	local kind = okS and stitched and "fight" or "pad"
	local f, c = om.frame, om.canvas
	if not (f and om.kind == kind and f:IsShown()) then
		local sc = canvas:GetParent()
		if kind == "pad" then
			f, c = findView(view.map, sc, canvas, "CENTER")
		else

			f, c = findView(sc, sc, canvas, "TOPLEFT", true)
		end
		if not f then return drop() end
	end
	local W, H, px = c:GetWidth(), c:GetHeight(), c:GetScale()
	if not (W and H and px and W > 0 and H > 0 and px > 0) then return drop() end
	local mapID, l, t, r, b
	if kind == "pad" then
		mapID = padMap(O, f, c, W, H, px) or view.mapID
		l, t, r, b = worldRect(O, mapID)
		if not l then return drop() end
	else
		mapID, l, t, r, b = view.mapID, 0, 0, 1, 1
	end
	if not host then
		host = ns.CreateFrameUnder("Frame", nil, c)
		host:SetSize(1, 1)
		MapCanvas.Add(cover, true)
	end
	if om.placed ~= c or om.map ~= mapID or om.l ~= l or om.t ~= t or om.r ~= r or om.b ~= b or om.w ~= W or om.h ~= H then
		if host:GetParent() ~= c then host:SetParent(c) end
		host:ClearAllPoints()
		host:SetPoint("TOPLEFT", c, "TOPLEFT", l * W, -t * H)
		host:SetSize((r - l) * W, (b - t) * H)
		local level = c:GetFrameLevel() + ART_LEVELS
		if type(O.ArtTopLevel) == "function" then
			local ok, top = pcall(O.ArtTopLevel)
			if ok and type(top) == "number" and top + 1 > level then level = top + 1 end
		end
		host:SetFrameLevel(level)
		om.placed, om.l, om.t, om.r, om.b, om.w, om.h = c, l, t, r, b, W, H
	end
	local fit = math.min(f:GetWidth() / ((r - l) * W), f:GetHeight() / ((b - t) * H))
	local zoom = fit > 0 and math.log(px / fit) / ZOOM_SPAN or 0
	om.zoom = zoom < 0 and 0 or zoom > 1 and 1 or zoom
	om.frame, om.canvas, om.kind, om.map = f, c, kind, mapID
	view.covered = true
	if not host:IsShown() then host:Show() end
	local v = views[cover]
	if v then v.clip = f end
end


ns.OnLogin(function()
	if not api() then return end
	local function install()
		if worldView or not WorldMapFrame then return worldView ~= nil end
		worldView = MapCanvas.Watch(WorldMapFrame, followOpenMap)
		return worldView ~= nil
	end
	if install() then return end
	local function onLoaded(_, name)
		if name == "Blizzard_WorldMap" and install() then ns.UnregisterEvent("ADDON_LOADED", onLoaded) end
	end
	ns.RegisterEvent("ADDON_LOADED", onLoaded)
end)
