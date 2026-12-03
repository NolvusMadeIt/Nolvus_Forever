





local ns = NolvusQuests
local L = ns.L

if not (ns.Alts and ns.RegisterOptions) then return end


local ok, err = ns.RegisterOptions({
	page = L["Discovery"], tab = L["Lookup"], section = L["Characters"],
	toggle = { kind = "toggle", key = "alts.enabled", label = L["Your other characters"], search = "alts, alt characters, other characters, toons, roster",
		help = L["Keep a note of each character you play, for the Characters page (/nolcore alts)."] },
})
if not ok and geterrorhandler then geterrorhandler()(err) end
