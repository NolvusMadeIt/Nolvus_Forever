local ADDON, ns = ...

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
		views[map] = view
	end
	if fn then view.listeners[#view.listeners + 1] = fn end
	return view
end

function MapCanvas.Get(map)
	return views[map]
end
