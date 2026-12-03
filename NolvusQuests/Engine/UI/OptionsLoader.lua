




















local _, ns = nil, NolvusQuests
local UI, W = ns.UI, ns.Widgets
local L = ns.L

local PACK = "NolvusQuests_Options"

ns.RegisterDefaults("ui", { optionsSize = false })





ns.OnInit(function()
	local db = ns.DB()
	if db.optionsSeen == nil and ns.IsNewAccount() then db.optionsSeen = { ["*"] = true } end
end)

local stub

function UI.LoadOptions()
	if UI.Options then return true end
	local Data = ns.Data
	if not (Data and Data.Pack) then return false, "unavailable" end
	local ok, why = Data.Pack(PACK)
	if not ok then return false, why end
	return UI.Options ~= nil, UI.Options == nil and "error" or nil
end



local waiting, waitingAsk, waitingKey = false, nil, nil
local afterCombat

function afterCombat()
	ns.UnregisterEvent("PLAYER_REGEN_ENABLED", afterCombat)
	local section, ask, key = waiting, waitingAsk, waitingKey
	waiting, waitingAsk, waitingKey = false, nil, nil
	UI.ShowOptions(section ~= true and section or nil, ask)
	if key and UI.Options and UI.Options.JumpTo then UI.Options.JumpTo(key) end
end

stub = function(section, ask)
	local ok, why = UI.LoadOptions()
	if ok and UI.ShowOptions ~= stub then return UI.ShowOptions(section, ask) end
	if why == "combat" then
		if not waiting then
			ns.Print(L["Nolvus's settings open when combat ends."])
			ns.RegisterEvent("PLAYER_REGEN_ENABLED", afterCombat)
		end
		waiting, waitingAsk = section or true, ask
		return
	end
	ns.Print(string.format(L["Nolvus's settings could not be loaded (%s): is the NolvusQuests_Options folder installed and enabled?"], tostring(why or "error")))
	if UI.Packs and UI.Packs.AskNeeded then UI.Packs.AskNeeded() end
end
UI.ShowOptions = stub

function UI.ShowSetting(key)
	if UI.LoadOptions() and UI.Options.JumpTo then return UI.Options.JumpTo(key) end
	waitingKey = key
	UI.ShowOptions()
end





local function registerSettingsCategory()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
	local canvas = CreateFrame("Frame")
	canvas:Hide()


	local emblem = W.Tex(canvas, "ARTWORK", "emblem", "accent")
	emblem:SetSize(48, 48)
	emblem:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16 - 7, -16)
	local word = W.Tex(canvas, "ARTWORK", "wordmark", "text")
	word:SetSize(256, 32)
	word:SetPoint("TOPLEFT", canvas, "TOPLEFT", 66 - 3, -14)
	local tag = W.Text(canvas, "note", "textDim")
	tag:SetText(L["A community project"])
	tag:SetPoint("TOPLEFT", canvas, "TOPLEFT", 66, -48)
	local stage = W.Chip(canvas)
	stage:SetPoint("LEFT", tag, "RIGHT", 8, 0)
	W.SetStageChip(stage)
	local sub = W.Text(canvas, "note", "textDim")
	sub:SetText(L["Leveling guides for WoW Forever."])
	sub:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16, -80)
	local open = W.Button(canvas, L["Open Nolvus settings"], function()




		local panel = SettingsPanel
		if panel and panel.IsShown and panel:IsShown() and HideUIPanel then
			if ns.GamepadUI() then
				ns.Print(L["Close the game menu to see Nolvus's settings."])
			elseif InCombatLockdown and InCombatLockdown() then
				ns.Print(L["Close the game menu to see Nolvus's settings (it cannot be closed for you in combat)."])
			else
				HideUIPanel(panel)
			end
		end
		UI.ShowOptions()
	end, { primary = true })
	open:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -16)
	local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, canvas, "Nolvus")
	if ok and category then
		pcall(Settings.RegisterAddOnCategory, category)
		UI.settingsCategory = category
	end
end

ns.OnInit(registerSettingsCategory)
