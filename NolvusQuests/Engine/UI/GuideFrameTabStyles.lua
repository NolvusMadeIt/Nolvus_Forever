






local _, ns = nil, NolvusQuests
local STYLES = { underline = true, switcher = true, edge = true, strip = true }

ns.UI.GuideFrame.Part(function(GF)
	local Theme = ns.Theme
	local F, strip, nav


	local own




	local PART_KEY = { switch = "tabSwitch", edge = "tabEdge", side = "tabSide" }
	local function register()
		if not GF.parts then return end
		local skinParts = GF.SkinParts and GF.SkinParts()
		for k, key in pairs(PART_KEY) do
			local f = own[k]
			if f and GF.parts[key] ~= f then
				GF.parts[key] = f
				if skinParts then skinParts[key] = f end
			end
		end
	end

	function GF.TabStyleFrames() return own end
	function GF.AdoptTabFrame(k, f)
		own[k] = f
		local chrome = GF.chrome
		chrome[#chrome + 1] = f
		f:SetAlpha(nav.Menu:GetAlpha())
		Theme.Repaint(f)
		register()
		return f
	end

	GF.Bind(function(p)
		F, strip, nav = p.F, p.strip, p.nav
		if nav and F and not own and GF.chrome then
			own = {}

			local chrome = GF.chrome
			chrome[#chrome + 1] = nav.Close
		end
		if own then register() end
	end)






	function GF.TabStyle()
		if not (strip and strip.psHasTabs) or not GF.On("tabs") then return nil end
		local s = ns.Get("guideWindow.tabStyle")
		if s == "strip" and GF.Compact() then s = "edge" end
		if not STYLES[s] or s == "underline" then return not GF.Compact() and "underline" or nil end
		return s
	end





	function GF.PlaceTabStyle()
		if not own then return end
		local style = GF.TabStyle()
		if style and style ~= "underline" and GF.TabStyleBuild then GF.TabStyleBuild(style) end
		GF.PlaceReach(style)
	end







	function GF.TopReach()
		return F and F.psTopReach or 0, F and F.psBottomReach or 0
	end
	function GF.PlaceReach(style)
		if not F then return end
		local _, out = 0, 0
		if style and GF.TabStyleReach then _, out = GF.TabStyleReach(style) end
		local bottom = GF.BarsBottom()
		local top, under = bottom and 0 or out, bottom and out or 0
		if F.psTopReach == top and F.psBottomReach == under then return end
		F.psTopReach, F.psBottomReach = top, under

		local CT = GF.live and ns.UI.ClassToast
		if CT and CT.Place then CT.Place(false) end
	end



	function GF.RenderTabStyle()
		if GF.StripShown() then GF.RenderTabs() end
		if own and GF.TabStyleDraw then GF.TabStyleDraw(GF.TabStyle()) end
	end




	function GF.TabsOutside()
		local style = GF.TabStyle()
		if GF.TabStyleReach then return GF.TabStyleReach(style) end
		return 0, 0
	end
end)
