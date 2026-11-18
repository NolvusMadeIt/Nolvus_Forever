local ADDON, ns = ...
local Nav = ns.Nav
local L = ns.L

local type, tonumber, pairs = type, tonumber, pairs

local Prompts = {}
Nav.prompts = Prompts

ns.RegisterDefaults("nav", { castPrompt = true })

local HEARTHSTONE = 6948
local SIZE = 36
local GAP = 6
local DEFAULT_Y = -262
local NAME = "NolvusTravelButton"

local queued = {}

local function inLockdown()
	return InCombatLockdown and InCombatLockdown() and true or false
end

local function secure(key, fn)
	if inLockdown() then
		queued[key] = fn
		return false
	end
	queued[key] = nil
	fn()
	return true
end

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	for key, fn in pairs(queued) do
		queued[key] = nil
		ns.SafeCall(fn)
	end
end)

function Prompts.Pending() return queued.travel ~= nil end

---------------------------------------------------------------------------
-- What the current leg asks you to use
---------------------------------------------------------------------------

local function itemCount(id)
	local C = ns.Compat
	if C and C.GetItemCount then return C.GetItemCount(id) or 0 end
	if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
	if GetItemCount then return GetItemCount(id) or 0 end
	return 0
end

local function spellKnown(id)
	local C = ns.Compat
	if C and C.IsSpellKnown then return C.IsSpellKnown(id) and true or false end
	if IsPlayerSpell then return IsPlayerSpell(id) and true or false end
	return true
end

local function spellName(id)
	if C_Spell and C_Spell.GetSpellName then
		local name = C_Spell.GetSpellName(id)
		if name then return name end
	end
	if GetSpellInfo then
		local name = GetSpellInfo(id)
		if name then return name end
	end
	return id
end

function Prompts.ActionOf(leg)
	if type(leg) ~= "table" then return nil end
	local spell = tonumber(leg.spell)
	if spell then
		if spellKnown(spell) then return "spell", spell end
		return nil
	end
	local item = tonumber(leg.item) or (leg.kind == "hearth" and HEARTHSTONE or nil)
	if item and itemCount(item) > 0 then return "item", item end
	return nil
end

local function currentLeg()
	local legs, ci = nil, nil
	if Nav.GetRoute then legs, ci = Nav.GetRoute() end
	if type(legs) ~= "table" or not ci then return nil end
	return legs[ci], ci, #legs
end

local function stepButtonHas(kind, id)
	local Q = ns.QoL
	local b = kind == "item" and Q and Q.Buttons and Q.Buttons.hearth
	return b and b.itemID == id and b:IsShown() and true or false
end

function Prompts.Wanted()
	if not ns.Get("nav.castPrompt") or not ns.GuideShown() then return nil end
	local kind, id = Prompts.ActionOf((currentLeg()))
	if not kind or stepButtonHas(kind, id) then return nil end
	return kind, id
end

---------------------------------------------------------------------------
-- The button
---------------------------------------------------------------------------

local button
local want = {}
local applied = {}

local function themeColor(region, name, alpha)
	local r, g, b = Nav.RGB(name)
	local T = ns.Theme
	if T and T.Color then
		local ok, tr, tg, tb = pcall(T.Color, name)
		if ok and type(tr) == "number" then r, g, b = tr, tg, tb end
	end
	if region.SetVertexColor and region:GetObjectType() == "Texture" then
		region:SetVertexColor(r, g, b, alpha or 1)
	elseif region.SetTextColor then
		region:SetTextColor(r, g, b, alpha or 1)
	end
end

local function paintBorder(b, hover)
	local T = ns.Theme
	if not (T and T.Border) then return end
	if hover then
		local r, g, bl = T.Accent()
		T.Border(b, r, g, bl, 1)
	else
		local r, g, bl, a = T.Color("border")
		T.Border(b, r, g, bl, (a or 0.08) * 2.5)
	end
end

local function iconOf(kind, id)
	if kind == "item" then
		if C_Item and C_Item.GetItemIconByID then
			local icon = C_Item.GetItemIconByID(id)
			if icon then return icon end
		end
		if GetItemIcon then return GetItemIcon(id) end
	elseif kind == "spell" then
		if C_Spell and C_Spell.GetSpellTexture then
			local icon = C_Spell.GetSpellTexture(id)
			if icon then return icon end
		end
		if GetSpellTexture then return GetSpellTexture(id) end
	end
	return 134400
end

local function cooldownOf(kind, id)
	if kind == "item" then
		if C_Container and C_Container.GetItemCooldown then return C_Container.GetItemCooldown(id) end
		if GetItemCooldown then return GetItemCooldown(id) end
	elseif kind == "spell" then
		local C = ns.Compat
		if C and C.GetSpellCooldown then return C.GetSpellCooldown(id) end
	end
end

local function paint()
	if not button or not applied.kind then return end
	button.Icon:SetTexture(iconOf(applied.kind, applied.id))
	local start, duration = cooldownOf(applied.kind, applied.id)
	if duration and duration > 1.5 then button.Cooldown:SetCooldown(start, duration) else button.Cooldown:Clear() end
end

local function openMenu(anchor)
	local items = Prompts.MenuItems()
	if not items then return end
	local W = ns.Widgets
	if W and W.ShowMenu then
		W.ShowMenu(anchor, items, { point = "TOP", relPoint = "BOTTOM", x = 0, y = -4 })
	else
		items[1].onClick(items[1])
	end
end
Prompts.OpenMenu = openMenu

local function create()
	local b = CreateFrame("Button", NAME, UIParent, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:SetFrameStrata("MEDIUM")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:Hide()

	local T = ns.Theme
	local media = T and T.Media and T.Media("white") or "Interface\\Buttons\\WHITE8X8"
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(media)
	bg:SetAllPoints(b)
	themeColor(bg, "panel")
	b.Bg = bg

	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
	icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.Icon = icon

	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture(media)
	hl:SetAllPoints(icon)
	if T and T.Wash then hl:SetVertexColor(T.Wash("hover")) else hl:SetVertexColor(1, 1, 1, 0.07) end

	b.Cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.Cooldown:SetAllPoints(icon)

	paintBorder(b, false)
	if T and T.OnChanged then
		T.OnChanged(function()
			themeColor(bg, "panel")
			paintBorder(b, false)
		end)
	end

	b:HookScript("PostClick", function(self, mouse, down)
		if mouse == "RightButton" and not down then openMenu(self) end
	end)
	b:SetScript("OnEnter", function(self)
		paintBorder(self, true)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if applied.kind == "item" and GameTooltip.SetItemByID then
			GameTooltip:SetItemByID(applied.id)
		elseif applied.kind == "spell" and GameTooltip.SetSpellByID then
			GameTooltip:SetSpellByID(applied.id)
		end
		GameTooltip:AddLine(L["Right-click to skip this leg."], Nav.RGB("textDim"))
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self)
		paintBorder(self, false)
		if GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
	end)
	button = b
	Prompts.button = b
end

local function place()
	local a = Nav.arrow and Nav.arrow.frame
	local x, bottom
	if a and a:IsShown() then
		x, bottom = a:GetCenter(), a:GetBottom()
	end
	button:ClearAllPoints()
	if x and bottom then
		local s = a:GetEffectiveScale() / UIParent:GetEffectiveScale()
		button:SetPoint("TOP", UIParent, "BOTTOMLEFT", x * s, bottom * s - GAP)
	else
		button:SetPoint("TOP", UIParent, "TOP", 0, DEFAULT_Y)
	end
end

local function sync()
	local kind, id = want.kind, want.id
	if not kind then
		if button then
			button:SetAttribute("type1", nil)
			button:SetAttribute("item", nil)
			button:SetAttribute("spell", nil)
			button:Hide()
		end
		applied.kind, applied.id = nil, nil
		return
	end
	if not button then create() end
	place()
	button:SetAttribute("type1", kind)
	button:SetAttribute("item", kind == "item" and ("item:" .. id) or nil)
	button:SetAttribute("spell", kind == "spell" and spellName(id) or nil)
	applied.kind, applied.id = kind, id
	paint()
	button:Show()
end

local function update()
	local kind, id = Prompts.Wanted()
	want.kind, want.id = kind, id
	if kind == applied.kind and id == applied.id and (button == nil or button:IsShown() == (kind ~= nil)) then
		if not queued.travel then
			paint()
			return
		end
	end
	secure("travel", sync)
end

local function replace()
	if applied.kind then secure("travel", sync) end
end

---------------------------------------------------------------------------
-- Skipping a leg
---------------------------------------------------------------------------

local function skippable()
	local T = Nav.travel
	if not (T and T.Active and T.Active()) then return nil end
	local leg, ci, n = currentLeg()
	if not leg or ci >= n then return nil end
	return leg
end

function Prompts.SkipLeg()
	local T = Nav.travel
	local leg = skippable()
	if not leg or not (T and T.SkipLeg) then
		ns.Print(L["No travel leg to skip."])
		return false
	end
	local ok = T.SkipLeg()
	if ok == false then
		ns.Print(L["No travel leg to skip."])
		return false
	end
	update()
	return true
end

local function skip() Prompts.SkipLeg() end

function Prompts.MenuItems()
	local leg = skippable()
	if not leg then return nil end
	local T = Nav.travel
	if T.SkipReplans and T.SkipReplans(leg) then
		return { { text = L["Skip this leg"], tip = L["Plans the rest of this trip without it."], onClick = skip } }
	end
	return { { text = L["Mark this leg done"], tip = L["The arrow moves on to the next leg."], onClick = skip } }
end

ns.RegisterCommand("skipleg", function()
	if Nav.SayHandedOff() then return end
	skip()
end, L["Skip the travel route's current leg (a Hearthstone, teleport, flight, ride or portal: plan the rest without it; a walk or lift: mark it done)"])

---------------------------------------------------------------------------
-- Wiring
---------------------------------------------------------------------------

local function hookArrow()
	local a = Nav.arrow and Nav.arrow.frame
	if not a or Prompts.hooked then return end
	Prompts.hooked = true
	a:HookScript("OnMouseUp", function(self, mouse)
		if mouse == "RightButton" then openMenu(self) end
	end)
	a:HookScript("OnEnter", function()
		local leg = GameTooltip and skippable()
		if leg then
			local T = Nav.travel
			local replans = T.SkipReplans and T.SkipReplans(leg)
			GameTooltip:AddLine(replans and L["Right-click to skip this leg."] or L["Right-click to mark this leg done."], Nav.RGB("textDim"))
			GameTooltip:Show()
		end
	end)
	a:HookScript("OnDragStop", replace)
	a:HookScript("OnShow", replace)
end

Prompts.Update = update
function Prompts:Refresh() update() end
function Prompts:OnSettings()
	update()
	replace()
end
Nav.RegisterModule(Prompts)

ns.On("ROUTE_CHANGED", update)
ns.On("ROUTE_ADVANCED", update)
ns.On("WAYPOINT_CHANGED", update)
ns.On("STEP_CHANGED", update)
ns.RegisterEvent("BAG_UPDATE_DELAYED", update)
ns.RegisterEvent("SPELLS_CHANGED", update)
ns.RegisterEvent("BAG_UPDATE_COOLDOWN", paint)
ns.RegisterEvent("SPELL_UPDATE_COOLDOWN", paint)
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", paint)

ns.OnLogin(function()
	hookArrow()
	update()
end)

if ns.RegisterOptions then
	local function castPrompt()
		return Nav.HandoffOption({ kind = "toggle", key = "nav.castPrompt", label = L["Travel button"],
			search = "hearth, hearthstone, teleport, portal, cast button, travel spell",
			help = L["When the route says to hearth or teleport, a button under the arrow casts it. Right-click the arrow to skip a leg."] })
	end
	for _, spec in ipairs({
		{ page = L["Guide"], tab = L["Arrow & routes"], section = L["Along the route"], controls = { castPrompt() } },
		{ page = L["Quality of Life"], tab = L["Travel"], section = L["Along the route"], controls = { castPrompt() } },
	}) do
		local ok, err = ns.RegisterOptions(spec)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end
