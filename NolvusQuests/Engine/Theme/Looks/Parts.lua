







local ns = NolvusQuests
local Theme = ns and ns.Theme
local I = ns and ns.ThemeInternal
if not (Theme and I and Theme.METRICS) then return end












local GAME_ROLES = { hero = { "semibold", 24 } }
local GAME_METRICS = {
	row = 28, menuRow = 22, menuPad = 6, menuWidth = 260, servicesWidth = 290,
	buttonH = 22, buttonPad = 14, dropdownW = 170, dropdownH = 24, chevron = 10, chevronInset = 6,
	sliderW = 120, valueW = 56, checkbox = 18,
	shellW = 930, shellH = 690, shellTabs = 32, shellPad = 28, shellFooter = 56,
	pickerW = 1100, pickerH = 640, pickerDetail = 380, pickerSidebar = 230,
	guidePad = 12, guideIconGap = 9, guideTabs = 28, guideNav = 32, guideNavBtn = 20, guideNavIcon = 12,
	guideIconBtnW = 20, guideIconBtnH = 20, guideIcon = 11, guideRow = 22, guideCheck = 15,
	guideProgress = 14, guideGrip = 8, guideFoot = 28, guideUpRow = 20, guideUpToggle = 26, guideNavGap = 4,
	guideTabClosePad = 24,
}
local METRICS = Theme.METRICS
for _, k in ipairs({ "forever", "blizzard", "classic" }) do
	METRICS[k] = GAME_METRICS
	I.SKIN_ROLES[k] = GAME_ROLES
end
METRICS.forever = setmetatable({ guidePad = 18, guideLitInset = 10, guideRowPad = 4, guideCheckIn = 10, guideCheckMiddle = true, guideTabs = 30,
	guideTabInset = 5 }, { __index = GAME_METRICS })
METRICS.blizzard = setmetatable({ guideTabClosePad = 22 }, { __index = GAME_METRICS })
METRICS.classic = setmetatable({ guideTabCloseRest = 1 }, { __index = GAME_METRICS })



















local PARTS = {
	forever = { dart = "atlas:Minimap-QuestArrow", dartArt = true, dartScale = 1.3,
		medallion = "atlas:UI-QuestPoiCampaign-QuestNumber", medallionScale = 1.35 },
	blizzard = { dart = Theme.Media("dart"), dartEdgeTint = { 0.08, 0.08, 0.08 }, medallion = "atlas:UI-QuestPoi-QuestNumber", medallionScale = 1.55 },
	classic = { dart = "atlas:UI-WorldMapArrow", dartArt = true, dartScale = 1.1, medallion = "Interface\\Minimap\\UI-Minimap-Background" },
}
for id, media in pairs(PARTS) do
	local s = I.SKINS[id]
	if s then s.media = media end
end
