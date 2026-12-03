






































local ADDON, ns = (...), NolvusQuests
ns.UI.GuideFrame.Part(function(GF)
	local max = math.max

	GF.REGIONS = {
		profession = { "meter", "stretch", "get", "areas", "disenchant", "choice", "step", "shopping" },
		reputation = { "meter", "turnin", "step", "more" },
		dungeon = { "brief", "ready", "skipped", "step" },
		handin = { "step", "nextrun" },
	}
	GF.REGIONS_TOP = { profession = { meter = true } }

	function GF.RegionsFor(view, kind)
		return (GF.RegionOverride and GF.RegionOverride(view, kind)) or GF.REGIONS[kind]
	end

	local defs = {}
	function GF.RegisterRegion(id, def)
		if type(id) ~= "string" or type(def) ~= "table" or type(def.build) ~= "function" or type(def.model) ~= "function"
			or type(def.layout) ~= "function" then
			error("GF.RegisterRegion: id and { build, model, layout } expected", 2)
		end
		defs[id] = def
	end

	local card
	GF.Bind(function(p) card = p.card end)



	local frames, active = {}, { n = 0 }
	local covered, coveredView = {}, nil

	local function frameOf(id, def)
		local f = frames[id]
		if f then return f end
		f = def.build(card)
		f.psRegion = id
		frames[id] = f
		local parts = GF.SkinParts and GF.SkinParts()
		if parts and parts[id] == nil then parts[id] = f end
		return f
	end

	local function mode() return GF.Compact() and "compact" or "standard" end

	local function cover(model)
		local c = type(model) == "table" and model.covers
		if type(c) ~= "table" then return end
		for k, v in pairs(c) do
			if type(k) == "number" and v == true then covered[k] = true end
			if type(v) == "number" then covered[v] = true end
		end
	end




	local EMPTY = {}
	function GF.FillRegions(view)
		local E = GF.Engine()
		local kind = E and E.GuideKind and E.GuideKind() or "leveling"
		local list = view and GF.RegionsFor(view, kind) or EMPTY
		if next(covered) then wipe(covered) end
		coveredView = view
		local hadRow = GF.SkillInRow()
		active.n = 0
		local n, m = 0, mode()
		local after = false
		local tops = GF.REGIONS_TOP[kind] or EMPTY
		for _, id in ipairs(list) do
			if id == "step" then after = true end
			local def = defs[id]
			local model = def and def.model(view, kind)
			if model ~= nil then
				local f = frameOf(id, def)
				n = n + 1
				local a = active[n] or {}
				active[n] = a
				a.id, a.def, a.frame, a.model, a.after, a.top = id, def, f, model, after, tops[id] or nil

				active.n = n
				cover(model)
				if def.paint then def.paint(f, model, m) end
			end
		end
		for i = n + 1, #active do active[i] = nil end
		active.n = n

		if hadRow ~= GF.SkillInRow() and GF.UpdateXP then GF.UpdateXP() end
		for id, f in pairs(frames) do
			if not GF.RegionShown(id) then f:Hide() end
		end
		return n > 0
	end


	function GF.RegionCovers(view, index)
		return view ~= nil and view == coveredView and covered[index] == true
	end

	function GF.RegionsCoverAny() return next(covered) ~= nil end

	function GF.RegionsKeepHeader()
		for i = 1, active.n do
			local m = active[i].model
			if type(m) == "table" and m.header == true then return true end
		end
		return false
	end


	function GF.RegionShown(id)
		for i = 1, active.n do
			if active[i].id == id then return true end
		end
		return false
	end
	function GF.RegionModel(id)
		for i = 1, active.n do
			if active[i].id == id then return active[i].model end
		end
		return nil
	end



	function GF.SkillInRow()
		return GF.RegionModel("meter") == nil
	end

	function GF.RegionFrame(id) return frames[id] end
	function GF.RegionsActive() return active.n > 0 end



	local function measure(a, width, m)
		local f = a.frame
		local h = a.def.layout(f, a.model, width, m) or 0
		if h <= 0 then
			f:Hide()
			return 0
		end
		f:SetHeight(h)
		f:Show()
		local hosted = GF.Claimed(a.id, f, width, h) or nil

		if f.psHosted ~= hosted then
			f.psHosted = hosted
			local own = rawget(f, "Card")
			if own then
				own.psBare = (hosted or GF.Transparent()) and true or nil
				ns.Theme.Repaint(own)
			end
		end
		if hosted then return 0 end
		f:ClearAllPoints()
		return h
	end



	function GF.LayoutRegions(width, y, top)
		local m = mode()
		top = top and true or nil
		for i = 1, active.n do
			local a = active[i]
			if not a.after and a.top == top then
				local h = measure(a, width, m)
				if h > 0 then
					a.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
					a.frame:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, -y)
					y = y + h
				end
			end
		end
		return max(0, y)
	end




	function GF.LayoutRegionsAfter(width, y, below)
		local m = mode()
		local off = 0
		for i = 1, active.n do
			local a = active[i]
			if a.after then
				local h = measure(a, width, m)
				if h > 0 then
					a.frame:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -off)
					a.frame:SetPoint("TOPRIGHT", below, "BOTTOMRIGHT", 0, -off)
					off = off + h
				end
			end
		end
		return y + off
	end



	function GF.PlacedRegions()
		local out = {}
		for i = 1, active.n do
			local f = active[i].frame
			if f:IsShown() and f:GetParent() == card then out[#out + 1] = { active[i].id, f, active[i].after, active[i].top or false } end
		end
		return out
	end



	function GF.TitleRow()
		for i = 1, active.n do
			local a = active[i]
			if not a.top and not a.after then
				local f = a.frame
				if not (f:IsShown() and f:GetParent() == card) then return nil end
				local r = rawget(f, "Row") or (rawget(f, "List") and f.List[1])
				local info = r and r.psRowInfo
				if r and r:IsShown() and info and info.title then return r end
				return nil
			end
		end
		local r = GF.rows[1]
		local info = r and r.psRowInfo
		if r and r:IsShown() and info and info.title then return r end
		return nil
	end
end)
