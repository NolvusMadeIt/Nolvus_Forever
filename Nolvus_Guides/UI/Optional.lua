local ADDON, ns = ...
local UI = ns.UI
local L = ns.L
local concat = table.concat

local Optional = {}
ns.Optional = Optional

local COLLECTIONS, WRITER = "Nolvus_Collections", "Nolvus_StudioWriter"
Optional.COLLECTIONS, Optional.WRITER = COLLECTIONS, WRITER

local function readable(v)
	local C = ns.Compat
	if C and C.Readable then return C.Readable(v) end
	return v
end

function Optional.Loaded(name)
	local A = C_AddOns
	if not (A and A.IsAddOnLoaded) then return false end
	local ok, on = pcall(A.IsAddOnLoaded, name)
	return ok and readable(on) == true
end

function Optional.Installed(name)
	if type(name) ~= "string" or name == "" then return false end
	if Optional.Loaded(name) then return true end
	local A = C_AddOns
	if not (A and A.GetAddOnInfo) then return false end
	local ok, _, _, _, loadable, reason = pcall(A.GetAddOnInfo, name)
	if not ok then return false end
	loadable, reason = readable(loadable), readable(reason)
	if reason == "MISSING" or reason == "DISABLED" then return false end
	return loadable == true or loadable == 1 or reason == "DEMAND_LOADED"
end

function Optional.Load(name)
	if Optional.Loaded(name) then return true end
	if not Optional.Installed(name) then return false end
	local ok, reason = ns.Data.Pack(name)
	if not ok and reason == "combat" then ns.Print(L["That opens after combat."]) end
	return ok and true or false
end

function Optional.Studio(load)
	if UI.Studio then return UI.Studio end
	if load and Optional.Load(WRITER) then return UI.Studio end
	return nil
end

function Optional.HasStudio()
	return UI.Studio ~= nil or Optional.Installed(WRITER)
end

local STUBS = {
	{ addon = COLLECTIONS, key = "PetsMounts", label = L["Pets & Mounts"], icon = "icon-mount", order = 24,
		show = function() local PM = UI.PetsMounts; if PM and PM.Show then PM.Show() end end },
	{ addon = COLLECTIONS, key = "ArmourSets", label = L["Armour Sets"], icon = "icon-collect", order = 25,
		show = function() local AS = UI.ArmourSets; if AS and AS.Show then AS.Show() end end },
	{ addon = WRITER, key = "Studio", label = L["Studio Writer"], icon = "icon-note", order = 85, foot = true,
		show = function() local SV = UI.Studio; if SV and SV.Show then SV.Show() end end },
}

local COMMANDS = {
	{ addon = COLLECTIONS, name = "sets", help = L["Armour Sets: where each piece of a transmog set comes from"],
		run = function() local AS = UI.ArmourSets; if AS then AS.Show() end end },
	{ addon = COLLECTIONS, name = "mount", help = L["Look up your target's mount"],
		run = function() local PM = UI.PetsMounts; if PM then PM.ShowMount() end end },
	{ addon = COLLECTIONS, name = "pets", help = L["Pets & Mounts: every pet, where it comes from"],
		run = function() local PM = UI.PetsMounts; if PM then PM.Show({ kind = "pet" }) end end },
	{ addon = COLLECTIONS, name = "mounts", help = L["Pets & Mounts: every mount, where it comes from"],
		run = function() local PM = UI.PetsMounts; if PM then PM.Show({ kind = "mount" }) end end },
	{ addon = WRITER, name = "studio", help = L["Open the Studio Writer: write and play your own guides"],
		run = function() local SV = UI.Studio; if SV then SV.Toggle() end end },
}

local function stubs()
	for _, s in ipairs(STUBS) do
		if not Optional.Loaded(s.addon) and Optional.Installed(s.addon) and UI.RegisterSection then
			UI.RegisterSection({ key = s.key, label = s.label, icon = s.icon, order = s.order, foot = s.foot, stub = s.addon,
				open = function() if Optional.Load(s.addon) then s.show() end end })
		end
	end
	for _, c in ipairs(COMMANDS) do
		if not Optional.Loaded(c.addon) and Optional.Installed(c.addon) then
			ns.RegisterCommand(c.name, function(...) if Optional.Load(c.addon) then c.run(...) end end, c.help)
		end
	end
end
stubs()

ns.On("SHOW_STUDIO", function()
	if UI.Studio or not Optional.Load(WRITER) then return end
	if UI.Studio and UI.Studio.Show then UI.Studio.Show() end
end)

if ns.RegisterOptions then
	local ROUTE = {
		{ 389, "Ragefire Chasm" }, { 43, "Wailing Caverns" }, { 36, "The Deadmines" }, { 33, "Shadowfang Keep" },
		{ 48, "Blackfathom Deeps" }, { 34, "The Stockade" }, { 90, "Gnomeregan" }, { 47, "Razorfen Kraul" },
		{ 189, "Scarlet Monastery" }, { 129, "Razorfen Downs" }, { 70, "Uldaman" }, { 209, "Zul'Farrak" },
		{ 349, "Maraudon" }, { 109, "Sunken Temple" }, { 230, "Blackrock Depths" }, { 229, "Blackrock Spire" },
		{ 429, "Dire Maul" }, { 289, "Scholomance" }, { 329, "Stratholme" },
	}
	ns.DungeonRoute = ROUTE
	ns.OnLogin(function()
		local controls = {}
		for _, d in ipairs(ROUTE) do
			local map, name = d[1], d[2]
			controls[#controls + 1] = { kind = "toggle",
				label = function() return ns.Names and ns.Names.Instance and ns.Names.Instance(map) or name end,
				help = L["Leveling guides take you through this dungeon where they have steps for it. Off: they keep to the solo route."],
				get = function() local E = ns.Engine; return E and E.DungeonChosen and E.DungeonChosen(map) or false end,
				set = function(on) local E = ns.Engine; if E and E.ChooseDungeon then E.ChooseDungeon(map, on) end end }
		end
		local ok, err = ns.RegisterOptions({ page = L["Discovery"], tab = L["Dungeons"], section = L["Dungeons in leveling guides"], controls = controls })
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end)

	ns.OnLogin(function()
		local E = ns.Engine
		local list = E and E.GroupQuests and E.GroupQuests() or {}
		if #list == 0 then return end
		local quests = {}
		for _, gq in ipairs(list) do
			local q = gq.quest
			quests[#quests + 1] = { kind = "toggle",
				label = function() return ns.Names and ns.Names.Quest and ns.Names.Quest(q) or gq.title or ("#" .. q) end,
				help = L["Off: the guide skips this group quest and keeps to the solo route. Until you choose, it asks when it gets there."],
				get = function() return E.GroupAnswer(q) == "do" end,
				set = function(on) E.AnswerGroup(q, on and "do" or "skip") end }
		end
		local done, why = ns.RegisterOptions({ page = L["Discovery"], tab = L["Group quests"], section = L["Group quests in leveling guides"], controls = quests })
		if not done and geterrorhandler then geterrorhandler()(why) end
	end)
end

if UI.GoalDetail and not UI.psIconTips then
	UI.psIconTips = true
	local base = UI.GoalDetail
	UI.GoalDetail = function(goal)
		local d = base(goal)
		local tips = ns.Studio and ns.Studio.IconTips
		if goal.unavailable or not (tips and next(tips)) then return d end
		local parts
		for _, s in ipairs({ goal.text or "", goal.note or "", goal.subject or "" }) do
			if type(s) == "string" then
				for tex in s:gmatch("|T[^|]*|t") do
					local t = tips[tex]
					if t then
						parts = parts or {}
						parts[#parts + 1] = tex .. " " .. t
					end
				end
			end
		end
		if not parts then return d end
		local extra = concat(parts, "\n")
		return d and (d .. "\n" .. extra) or extra
	end
end
