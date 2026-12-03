-- Nolvus Guides: plugin interface. The built-in engine (Modules\Engine.lua) uses it too.
-- A content plugin hands the window its steps and (optionally) a waypoint:
--
--   NolvusGuides:LoadGuide({
--       title = "My guide",
--       steps = { { text = "Do something" }, { text = "Do the next thing" } },
--       -- a step may also carry: title = "short name", hidden = true (not listed),
--       -- lines = { { icon = "accept", text = "Accept ...", done = false, dim = false } }
--       -- (icons: accept turnin complete kill collect interact use talk goto level train
--       --  buy fly getfp sethome die note), or detail = "longer text" for the card
--       current = 1,
--       onSelect = function(index) end,          -- a step row was clicked
--       onCheck  = function(index, done) end,    -- the current step's box was ticked
--       onArrive = function(waypoint) end,       -- arrow reached the step waypoint
--   })
--   NolvusGuides:SetStepWaypoint(mapID, x, y, title, radius, key, icon)   -- x, y are 0..1; radius in yards
--   NolvusGuides:ClearStepWaypoint()
--   NolvusGuides:Refresh()
local _, NG = ...

function NG:LoadGuide(guide)
	self.guide = guide
	self:Refresh()
end

function NG:UnloadGuide()
	self.guide = nil
	self.guideWaypoint = nil
	self:Refresh()
end

-- radius: arrival distance in yards for this point (optional); key: the plugin's own id,
-- handed back in onArrive(waypoint); icon: optional line icon name shown beside the arrow.
function NG:SetStepWaypoint(mapID, x, y, title, radius, key, icon)
	local prev = self.guideWaypoint
	self.guideWaypoint = { mapID = mapID, x = x, y = y, title = title, radius = radius, key = key, icon = icon }
	local moved = not prev or prev.key ~= key or prev.mapID ~= mapID
		or math.abs((prev.x or 0) - (x or 0)) > 0.0005 or math.abs((prev.y or 0) - (y or 0)) > 0.0005
	if moved and self.OnGuideObjectiveChanged then self:OnGuideObjectiveChanged() end
	if self.RefreshArrow then self:RefreshArrow() end
	if self.RefreshPins then self:RefreshPins() end
	if self.RefreshZoneMap then self:RefreshZoneMap() end
	if self.RefreshTracker then self:RefreshTracker() end
	if self.RefreshButtons then self:RefreshButtons() end
	if self.StartMapPreview then self:StartMapPreview() end
end

function NG:ClearStepWaypoint()
	self.guideWaypoint = nil
	if self.OnGuideObjectiveChanged then self:OnGuideObjectiveChanged() end
	if self.RefreshArrow then self:RefreshArrow() end
	if self.RefreshPins then self:RefreshPins() end
	if self.RefreshZoneMap then self:RefreshZoneMap() end
	if self.RefreshTracker then self:RefreshTracker() end
	if self.RefreshButtons then self:RefreshButtons() end
end

function NG:Refresh()
	if not self.ready then return end
	if self.RefreshWindow then self:RefreshWindow() end
	if self.RefreshArrow then self:RefreshArrow() end
	if self.RefreshPins then self:RefreshPins() end
	if self.RefreshZoneMap then self:RefreshZoneMap() end
	if self.RefreshTracker then self:RefreshTracker() end
	if self.RefreshButtons then self:RefreshButtons() end
	if self.RefreshParty then self:RefreshParty() end
	if self.RefreshNpcTips then self:RefreshNpcTips() end
end
