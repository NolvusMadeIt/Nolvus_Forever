





local ADDON, ns = (...), NolvusQuests
local T = ns.Talents

if not T then return end

ns.On("SETTING_CHANGED", function(path)
	if type(path) == "string" and path:find("^talents%.") then T.Refresh() end
end)
