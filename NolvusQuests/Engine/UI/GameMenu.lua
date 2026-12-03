













































local ADDON, ns = (...), NolvusQuests
local UI = ns.UI

ns.RegisterDefaults("ui", {
	gameMenuButton = true,
})

local GameMenu = {}
UI.GameMenu = GameMenu

local SECTION = 20
local GAP = 4

local button, spacer, ref
local look




function GameMenu.Open(event)
	local menu = _G.GameMenuFrame
	if menu and menu:IsShown() and not ns.GamepadUI() then
		if HideUIPanel then HideUIPanel(menu) else menu:Hide() end
	end
	ns.SetHidden(false)
	ns.Fire(event or "SHOW_PICKER")
end

local function wanted() return ns.Get("ui.gameMenuButton") and not ns.GamepadUI() end

local function build(menu, template)
	if button then return button end
	button = CreateFrame("Button", "NolvusQuestsGameMenuButton", UIParent, template)
	button:SetParent(menu)
	button:SetSize(144, 21)
	button:SetText("Nolvus")

	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", function(_, which)
		ns.SetHidden(false)
		if SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION then ns.PlaySound(SOUNDKIT.IG_MAINMENU_OPTION) end
		GameMenu.Open(which == "RightButton" and "SHOW_OPTIONS" or nil)
	end)
	button:Hide()
	return button
end




local function anchorButton(menu, text)
	local pool = menu.buttonPool
	if not (pool and pool.EnumerateActive) then return nil end
	local byText, indexes = {}, {}
	for b in pool:EnumerateActive() do
		local t = b.GetText and b:GetText()
		if t ~= nil then byText[t] = b end
		if type(b.layoutIndex) == "number" then indexes[#indexes + 1] = b.layoutIndex end
	end
	local after
	if text ~= nil then after = byText[text]
	else after = (_G.BLIZZARD_STORE ~= nil and byText[_G.BLIZZARD_STORE]) or (_G.GAMEMENU_OPTIONS ~= nil and byText[_G.GAMEMENU_OPTIONS]) end
	if not (after and type(after.layoutIndex) == "number") then return nil end
	local nextIndex = after.layoutIndex + 1
	for _, i in ipairs(indexes) do
		if i > after.layoutIndex and i < nextIndex then nextIndex = i end
	end
	return after, after.layoutIndex, nextIndex
end



local function ellesmereLast()
	local main, unlock = _G.EllesmereUI_GameMenuButton, _G.EllesmereUI_UnlockMenuButton
	if not main or (InCombatLockdown and InCombatLockdown()) then return nil end
	local db = _G.EllesmereUIDB
	local showMain = not (type(db) == "table" and db.hideGameMenuButton)
	local showUnlock = unlock ~= nil and type(db) == "table" and db.hideUnlockMenuButton == false
	if showUnlock then return unlock end
	if showMain then return main end
	return nil
end


local function elvuiButton()
	local b = _G.ElvUI_GameMenuButton
	if b and b.IsShown and b:IsShown() then return b end
	return nil
end


local function elvuiSkins()
	local engine = _G.ElvUI
	local E = type(engine) == "table" and engine[1]
	if type(E) ~= "table" or type(E.GetModule) ~= "function" then return nil end
	local ok, S = pcall(E.GetModule, E, "Skins", true)
	return ok and type(S) == "table" and type(S.HandleButton) == "function" and S or nil
end



local SLICES = { "Left", "Middle", "Center", "Right" }



local function skinned(r)
	local parts = 0
	for _, k in ipairs(SLICES) do
		local t = r[k]
		if type(t) == "table" and t.GetAlpha then
			if (t:GetAlpha() or 1) > 0 and not (t.IsShown and not t:IsShown()) then return false end
			parts = parts + 1
		end
	end
	return parts > 0
end

local function textures(f)
	local out = {}
	for _, r in ipairs({ f:GetRegions() }) do
		if r.IsObjectType and r:IsObjectType("Texture") then out[#out + 1] = r end
	end
	return out
end



local function flatLook(b)
	if look then return look end
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetParent(b)
	f:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
	f:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	f:SetFrameLevel(b:GetFrameLevel())
	local bg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
	bg:SetAllPoints(f)
	local edges = {}
	for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local e = f:CreateTexture(nil, "OVERLAY", nil, 7)
		e:SetPoint(side[1], f, side[1], 0, 0)
		e:SetPoint(side[2], f, side[2], 0, 0)
		if i <= 2 then e:SetHeight(1) else e:SetWidth(1) end
		edges[i] = e
	end
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(f)
	hl:SetColorTexture(1, 1, 1, 0.1)
	look = { frame = f, bg = bg, edges = edges, hl = hl }
	return look
end



local STATES = { "Normal", "Pushed", "Highlight", "Disabled" }
local function skinArt(r)
	local n = type(r.GetNormalTexture) == "function" and r:GetNormalTexture()
	return n and type(n.GetTexture) == "function" and n:GetTexture() ~= nil or false
end


local function copyArt(b, r)
	for _, s in ipairs(STATES) do
		local get, set, mineOf = r["Get" .. s .. "Texture"], b["Set" .. s .. "Texture"], b["Get" .. s .. "Texture"]
		local t = type(get) == "function" and get(r)
		local file = t and type(t.GetTexture) == "function" and t:GetTexture()
		if file and type(set) == "function" then
			set(b, file)
			local mine = type(mineOf) == "function" and mineOf(b)
			if mine then
				local c = type(t.GetTexCoord) == "function" and { t:GetTexCoord() } or {}
				if #c == 8 then mine:SetTexCoord(unpack(c)) end
				local blend = type(t.GetBlendMode) == "function" and t:GetBlendMode()
				if blend then mine:SetBlendMode(blend) end
			end
		end
	end
end

local function copyFont(b, r)
	local mine, other = b:GetFontString(), r.GetFontString and r:GetFontString()
	if mine and other then
		local path, size, flags = other:GetFont()
		if path then mine:SetFont(path, size, flags or "") end
		local cr, cg, cb, ca = other:GetTextColor()
		if cr then mine:SetTextColor(cr, cg, cb, ca or 1) end
	end
end


function GameMenu.Mirror(b, r)
	b, r = b or button, r or ref
	if not (b and r) then return end


	local w, h = r:GetWidth(), r:GetHeight()
	if w and w > 0 and h and h > 0 and (w ~= b:GetWidth() or h ~= b:GetHeight()) then b:SetSize(w, h) end
	local skin = skinned(r)


	local S = skin and type(r.backdrop) == "table" and elvuiSkins()
	if S and pcall(S.HandleButton, S, b, nil, nil, nil, true) then
		if type(b.backdrop) == "table" and type(b.backdrop.SetInside) == "function" then pcall(b.backdrop.SetInside, b.backdrop, nil, 1, 1) end
		copyFont(b, r)
		if look then look.frame:Hide(); look.hl:Hide() end
		return
	end
	if skin and skinArt(r) then
		for _, k in ipairs(SLICES) do
			local t = b[k]
			if type(t) == "table" and t.SetAlpha then t:SetAlpha(0) end
		end
		copyArt(b, r)
		copyFont(b, r)
		if look then look.frame:Hide(); look.hl:Hide() end
		return
	end
	local theirs, n = textures(r), 0
	for _, t in ipairs(textures(b)) do
		if not (look and (t == look.hl)) then
			n = n + 1
			local other = theirs[n]
			t:SetAlpha(skin and other and (other:GetAlpha() or 1) or 1)
		end
	end
	copyFont(b, r)
	if not skin then
		if look then look.frame:Hide(); look.hl:Hide() end
		return
	end
	local l = flatLook(b)
	local db, eui = _G.EllesmereUIDB, _G.EllesmereUI
	local c = type(db) == "table" and type(db.popupMenuButtonBackgroundColor) == "table" and db.popupMenuButtonBackgroundColor or nil
	l.bg:SetColorTexture(c and c.r or 0.1, c and c.g or 0.1, c and c.b or 0.1, c and c.a or 0.8)
	local themed = type(eui) == "table" and type(eui._applyBlizzardConfiguredBorder) == "function"
		and pcall(eui._applyBlizzardConfiguredBorder, l.frame, "popupMenuButton", 1)
	for _, e in ipairs(l.edges) do
		if themed then e:Hide() else e:SetColorTexture(1, 1, 1, 0.08); e:Show() end
	end
	l.frame:Show()
	l.hl:Show()
end


local function place(menu)
	local b = button
	if not wanted() then
		if b then b:Hide() end
		if spacer then spacer:Hide() end
		return
	end
	local after, index, nextIndex = anchorButton(menu)
	if not after then
		if b then b:Hide() end
		if spacer then spacer:Hide() end
		return
	end
	b = build(menu, type(menu.buttonTemplate) == "string" and menu.buttonTemplate or "MainMenuFrameButtonTemplate")
	ref = after
	local w, h = after:GetWidth(), after:GetHeight()
	if w and w > 0 and h and h > 0 then b:SetSize(w, h) end
	local eui, gap = ellesmereLast(), GAP
	if not eui and elvuiButton() and _G.MACROS ~= nil then


		local macros, i, n = anchorButton(menu, _G.MACROS)
		if macros then eui, gap, index, nextIndex = elvuiButton(), 0, i, n end
	end
	local mid = index + (nextIndex - index) / 2
	b:ClearAllPoints()
	if eui then


		if not spacer then
			spacer = CreateFrame("Frame", nil, UIParent)
			spacer:SetParent(menu)
		end
		spacer:SetSize(1, b:GetHeight() + gap)
		spacer.layoutIndex, spacer.topPadding = mid, nil
		spacer:Show()
		b.layoutIndex, b.topPadding = nil, nil
		b:SetPoint("TOP", eui, "BOTTOM", 0, -gap)
	else
		if spacer then spacer:Hide() end
		b.layoutIndex, b.topPadding = mid, SECTION
	end
	GameMenu.Mirror(b, after)
	b:Show()
end


function GameMenu.Refresh()
	local menu = _G.GameMenuFrame
	if not menu or GameMenu.managed then return end
	if wanted() then
		build(menu, "UIPanelButtonTemplate")
		local ref = _G.GameMenuButtonContinue
		local w, h = ref and ref:GetWidth() or 0, ref and ref:GetHeight() or 0
		button:SetSize(w > 0 and w or 144, h > 0 and h or 21)
		button:ClearAllPoints()
		button:SetPoint("TOP", menu, "BOTTOM", 0, -4)
		button:Show()
	elseif button then
		button:Hide()
	end
end


function GameMenu.Button() return button end
function GameMenu.Spacer() return spacer end

local function hook()
	local menu = _G.GameMenuFrame
	if not menu or GameMenu.hooked then return end
	GameMenu.hooked = true

	if type(rawget(menu, "InitButtons")) == "function" then
		GameMenu.managed = true
		hooksecurefunc(menu, "InitButtons", place)
		menu:HookScript("OnShow", function() if button and button:IsShown() then GameMenu.Mirror() end end)


		if type(menu.Layout) == "function" then
			hooksecurefunc(menu, "Layout", function() if button and button:IsShown() then GameMenu.Mirror() end end)
		end
		return
	end
	menu:HookScript("OnShow", GameMenu.Refresh)
end



ns.On("SETTING_CHANGED", function(path)
	if path ~= "ui.gameMenuButton" and path ~= "ui" and path ~= "" then return end
	if not GameMenu.managed then return GameMenu.Refresh() end
	if not wanted() then
		if button then button:Hide() end
		if spacer then spacer:Hide() end
	end
end)

ns.OnLogin(hook)
