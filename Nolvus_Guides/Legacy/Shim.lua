-- Nolvus Guides: a small adapter so the Nolvus 2.x gear advisor files (Gear\*.lua) run unchanged
-- on the 3.0 core. Settings go through NG:Get/NG:Set (saved account-wide like every other setting),
-- events through our own frame, and nothing is ever printed to chat.
local ADDON, NG = ...

local L = {}
NG.Legacy = L
local bus = {}
local events = CreateFrame("Frame")
local handlers = {}

L.L = setmetatable({}, { __index = function(_, k) return k end })

-- Settings: "gear.tooltip" style keys become flat NG settings with the same name.
function L.RegisterDefaults(group, defaults)
	local function walk(prefix, t)
		for k, v in pairs(t) do
			local key = prefix .. "." .. k
			if type(v) == "table" then walk(key, v) else NG.defaults[key] = v end
		end
	end
	walk(group, defaults)
end
function L.Get(path) return NG:Get(path) end
function L.Set(path, value)
	-- the 2.x "show the guide" switch is our guide window
	if path == "ui.shown" then NG:Set("showWindow", value and true or false) return end
	-- nil means "back to default": store the default so every watcher gets a real value.
	if value == nil then value = NG.defaults[path] end
	NG:Set(path, value)
end
function L.GetDefault(path) return NG.defaults[path] end
function L.DB() return NG.db end
L.version = NG.version
L.stage = nil
L.NEW = {}
L.UI = { Report = { SidebarLink = function() end }, Thanks = { HeaderLink = function() end } }
function L.GamepadUI() return false end
function L.IsAddOnLoaded(name) return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name) or false end
function L.CloseOnEscape(name)
	if UISpecialFrames and name then tinsert(UISpecialFrames, name) end
end
function L.Safe(fn)
	if fn == nil then return nil end
	return function(...)
		local ok, err = pcall(fn, ...)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end
local initQueue, initDone = {}, false
function L.OnInit(fn)
	if initDone then pcall(fn) else initQueue[#initQueue + 1] = fn end
end
NG:AddModule("Legacy", function()
	initDone = true
	for _, fn in ipairs(initQueue) do pcall(fn) end
	initQueue = {}
end)


-- Event bus between the 2.x files.
function L.On(name, fn)
	bus[name] = bus[name] or {}
	table.insert(bus[name], fn)
end
function L.Fire(name, ...)
	for _, fn in ipairs(bus[name] or {}) do pcall(fn, ...) end
end

-- Game events.
events:SetScript("OnEvent", function(_, ev, ...)
	for _, fn in ipairs(handlers[ev] or {}) do pcall(fn, ev, ...) end
end)
function L.RegisterEvent(ev, fn)
	if not handlers[ev] then
		handlers[ev] = {}
		pcall(events.RegisterEvent, events, ev)
	end
	table.insert(handlers[ev], fn)
end
function L.UnregisterEvent(ev, fn)
	local list = handlers[ev]
	if not list then return end
	for i = #list, 1, -1 do if list[i] == fn then table.remove(list, i) end end
end

local loginQueue = {}
function L.OnLogin(fn)
	if IsLoggedIn and IsLoggedIn() then C_Timer.After(0, fn) else loginQueue[#loginQueue + 1] = fn end
end
L.RegisterEvent("PLAYER_LOGIN", function()
	for _, fn in ipairs(loginQueue) do pcall(fn) end
	loginQueue = {}
end)

function L.After(t, fn) C_Timer.After(t, fn) end
function L.NewTicker(t, fn) return C_Timer.NewTicker(t, fn) end
function L.SafeCall(fn, ...) return pcall(fn, ...) end
function L.Print() end            -- no chat messages
function L.RegisterCommand() end  -- slash commands are /ng only

-- Client helpers the gear files use.
local Compat = {}
L.Compat = Compat
function Compat.Readable(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end
function Compat.GetSkillRank(id)
	if type(id) ~= "number" or not (C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID) then return nil end
	local ok, info = pcall(C_SkillInfo.GetSkillLineInfoByID, id)
	if not (ok and type(info) == "table") or info.isHeader then return nil end
	local rank, maxRank = tonumber(info.rank) or 0, tonumber(info.maxRank) or 0
	if rank == 0 and maxRank == 0 then return nil end
	return rank, maxRank
end
function Compat.IsSpellKnown(id)
	if not (C_SpellBook and C_SpellBook.IsSpellKnown) then return false end
	local ok, v = pcall(C_SpellBook.IsSpellKnown, id)
	return ok and v and true or false
end
function Compat.SpellLink(id)
	if C_Spell and C_Spell.GetSpellLink then return C_Spell.GetSpellLink(id) end
	return GetSpellLink and GetSpellLink(id) or nil
end
function Compat.RequestSpell(id)
	if C_Spell and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, id) end
end
function Compat.RequestItem(id)
	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end
function Compat.AddOnPresent(name)
	local A = C_AddOns
	if not A then return false end
	if A.IsAddOnLoaded and A.IsAddOnLoaded(name) then return true end
	if not (A.DoesAddOnExist and A.GetAddOnInfo) or not A.DoesAddOnExist(name) then return false end
	return select(4, A.GetAddOnInfo(name)) and true or false
end

-- Names: the game's own item names when it has them; the data's names otherwise.
L.Names = {
	Item = function(id) return id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or nil end,
	Npc = function() return nil end, Quest = function() return nil end, Area = function() return nil end,
	Object = function() return nil end,
}

-- Item tooltip lines through the game's TooltipDataProcessor.
local itemLines = {}
L.Hooks = {
	OnItemClick = function() end,
	ItemLines = function(name, fn) itemLines[#itemLines + 1] = fn end,
	AddLine = function(tt, left, right, lr, lg, lb, rr, rg, rb)
		if right then tt:AddDoubleLine(left, right, lr, lg, lb, rr, rg, rb) else tt:AddLine(left, lr, lg, lb) end
	end,
}
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
		if #itemLines == 0 or (tt ~= GameTooltip and tt ~= ItemRefTooltip) or not tt.GetItem then return end
		local _, link = tt:GetItem()
		local before = tt:NumLines()
		for _, fn in ipairs(itemLines) do pcall(fn, tt, link, data and data.id) end
		if tt:NumLines() ~= before then tt:Show() end
	end)
end

NG:Watch(nil, function(key)
	if type(key) == "string" then L.Fire("SETTING_CHANGED", key) end
end)

NG.Legacy = L
