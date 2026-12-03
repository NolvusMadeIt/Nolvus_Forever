-- Nolvus Guides Collector: records what this game client already sees (quests and
-- their text, NPCs, objects, vendors, kills, loot with source, item tooltip/stats,
-- spells, rares/vignettes and zones). Data stays in memory until the game
-- writes SavedVariables, which only happens on a normal logout, a normal exit, or
-- /reload. The Nolvus Launcher then reads that file and sends new rows. There is
-- no game command that flushes the file in the middle of a session.
local ADDON = ...

local STORE_MAX = 786432
local THROTTLE = 0.5
local type, tonumber, tostring, floor = type, tonumber, tostring, math.floor
local concat, format, select = table.concat, string.format, select
local GetTime = GetTime

local db, seen, primed
local lastAt, lastKey = -1e9, ""
local vendorWaiting
local detail, complete
local lastMap
local lootAt, lootKey = -1e9, ""
local newSinceRemind, remindShown = 0, false
local recordItem, recordSpell, recordQuestText, recordZone, itemIdFromLink, itemStats, spellText, noteBlock, recordQuestItems, defer

-- Settings work with the current Nolvus Guides core (NolvusGuides / Legacy) and
-- with the older Nolvus table, if present. Missing settings mean "on".
local function core()
	return NolvusGuides or Nolvus
end

local function legacy()
	local c = core()
	return c and c.Legacy or nil
end

local function settingGet(path)
	local L = legacy()
	if L and L.Get then
		local ok, v = pcall(L.Get, path)
		if ok then return v end
	end
	local n = Nolvus
	if n and n.Get then
		local ok, v = pcall(n.Get, path)
		if ok then return v end
	end
	local c = core()
	if c and c.Get and c.db and c.db.settings then
		local ok, v = pcall(c.Get, c, path)
		if ok then return v end
	end
end

local function registerDefaults()
	local L = legacy()
	if L and L.RegisterDefaults then
		pcall(L.RegisterDefaults, "collector", { enabled = true, remindFlush = false })
		return
	end
	if Nolvus and Nolvus.RegisterDefaults then
		pcall(Nolvus.RegisterDefaults, "collector", { enabled = true, remindFlush = false })
		return
	end
	local c = core()
	if c and c.defaults then
		if c.defaults["collector.enabled"] == nil then c.defaults["collector.enabled"] = true end
		if c.defaults["collector.remindFlush"] == nil then c.defaults["collector.remindFlush"] = false end
	end
end

local function enabled()
	local v = settingGet("collector.enabled")
	if v == nil then return true end
	return v == true
end

local function remindFlushOn()
	return settingGet("collector.remindFlush") == true
end

local function usable(v)
	if v == nil then return false end
	if issecretvalue and issecretvalue(v) then return false end
	return true
end

local function num(v)
	if usable(v) and type(v) == "number" then return v end
end

local function str(v)
	if usable(v) and type(v) == "string" and v ~= "" then return v end
end

local function cleanName(v)
	v = str(v) or ""
	v = v:gsub("[\t\r\n]", " ")
	if #v > 80 then v = v:sub(1, 80) end
	return v
end

local function cleanText(v, maxLen)
	maxLen = maxLen or 400
	v = str(v) or ""
	v = v:gsub("[\t\r]", " "):gsub("\n", " / "):gsub(" +", " ")
	if #v > maxLen then v = v:sub(1, maxLen) end
	return v
end

local function coord(v)
	v = floor((v or 0) * 10 + 0.5) / 10
	if v < 0 then return 0 end
	if v > 100 then return 100 end
	return v
end

local function position()
	if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
	local okm, map = pcall(C_Map.GetBestMapForUnit, "player")
	map = (okm and num(map)) or nil
	if not map then return end
	local okp, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
	if not okp or type(pos) ~= "table" then return map end
	local x, y = pos.x, pos.y
	if type(pos.GetXY) == "function" then
		local okxy, a, b = pcall(pos.GetXY, pos)
		if okxy then x, y = a, b end
	end
	if usable(x) and usable(y) and type(x) == "number" and type(y) == "number" then
		return map, coord(x * 100), coord(y * 100)
	end
	return map
end

local function parseGUID(guid)
	if not (usable(guid) and type(guid) == "string") then return end
	local kind, id = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
	return kind, tonumber(id)
end

local ALLOWED_UNITS = { player = true, target = true, mouseover = true, npc = true, focus = true }

local function unitOk(unit)
	if type(unit) ~= "string" or unit == "" then return false end
	if issecretvalue and issecretvalue(unit) then return false end
	if ALLOWED_UNITS[unit] then return true end
	if unit:find("^nameplate%d+$") then
		if issecretvalue and issecretvalue(unit) then return false end
		return true
	end
	return false
end

local function npcRef(unit)
	unit = unit or "npc"
	if not unitOk(unit) or not UnitGUID then return end
	local ok, guid = pcall(UnitGUID, unit)
	if not ok then return end
	local kind, id = parseGUID(guid)
	if not id then return end
	if kind == "Creature" or kind == "Vehicle" then return "c", id end
	if kind == "GameObject" then return "o", id end
end

local function store()
	local d = NolvusCollectorDB
	if type(d) ~= "table" or d.v ~= 1 then
		d = { v = 1, lines = {} }
		NolvusCollectorDB = d
	end
	if type(d.lines) ~= "table" then d.lines = {} end
	if d.mode ~= 3 then
		d.mode = 3
		d.off = {
			mouseover = true, target = true, nameplate = true, gossip = true,
			chatloot = true, combat = true, zone = true,
		}
	end
	if type(d.off) ~= "table" then d.off = {} end
	if not primed or db ~= d then
		seen, primed = {}, true
		local n = 0
		for i = 1, #d.lines do
			local line = d.lines[i]
			if type(line) == "string" then
				n = n + #line + 1
				seen[line] = true
			end
		end
		d.bytes = n
	end
	db = d
	return d
end

local function dropOldest()
	local d = db
	if not d or type(d.lines) ~= "table" then return end
	local n = #d.lines
	if n < 20 then
		d.lines, d.bytes, seen = {}, 0, {}
		return
	end
	local cut = floor(n * 0.1)
	if cut < 1 then cut = 1 end
	for i = 1, cut do
		local line = d.lines[i]
		if type(line) == "string" then seen[line] = nil end
	end
	local keep = {}
	local bytes = 0
	for i = cut + 1, n do
		local line = d.lines[i]
		keep[#keep + 1] = line
		if type(line) == "string" then bytes = bytes + #line + 1 end
	end
	d.lines, d.bytes = keep, bytes
end

local function add(line)
	if not enabled() or type(line) ~= "string" or line == "" then return end
	local d = store()
	if seen[line] then return end
	if (d.bytes or 0) + #line + 1 > STORE_MAX then dropOldest() end
	if (d.bytes or 0) + #line + 1 > STORE_MAX then return end
	seen[line] = true
	d.lines[#d.lines + 1] = line
	d.bytes = (d.bytes or 0) + #line + 1
	newSinceRemind = newSinceRemind + 1
end

local function fmt(...)
	local n = select("#", ...)
	local out = {}
	for i = 1, n do
		local v = select(i, ...)
		if v == nil or not usable(v) then
			out[i] = ""
		elseif type(v) == "number" then
			if v == floor(v) then out[i] = format("%d", v) else out[i] = tostring(v) end
		elseif type(v) == "string" then
			out[i] = v
		else
			out[i] = ""
		end
	end
	return concat(out, "\t")
end

local function counts()
	local d = store()
	local c = { n = 0, o = 0, v = 0, g = 0, q = 0, k = 0, l = 0, z = 0, i = 0, s = 0, t = 0, r = 0, total = 0 }
	for i = 1, #d.lines do
		local line = d.lines[i]
		if type(line) == "string" then
			local k = line:match("^(%a)")
			if k and c[k] ~= nil then c[k] = c[k] + 1 end
			c.total = c.total + 1
		end
	end
	return c
end

local function seeUnit(unit)
	if not enabled() or not unitOk(unit) then return end
	local now = GetTime and GetTime() or 0
	if now - lastAt < THROTTLE then return end
	if UnitIsPlayer then
		local okp, isPlayer = pcall(UnitIsPlayer, unit)
		if okp and isPlayer == true then return end
	end
	local kind, id = npcRef(unit)
	if not id then return end
	local map, x, y = position()
	if not (map and x and y) then return end
	local key = kind .. ":" .. id .. ":" .. map .. ":" .. x .. ":" .. y
	if key == lastKey and now - lastAt < 2 then return end
	lastAt, lastKey = now, key
	local rawName
	if UnitName then
		local okn, n = pcall(UnitName, unit)
		if okn then rawName = n end
	end
	local name = cleanName(rawName)
	local level = 0
	if UnitLevel then
		local okl, lv = pcall(UnitLevel, unit)
		if okl then level = num(lv) or 0 end
	end
	add(fmt(kind == "o" and "o" or "n", id, name, level, map, x, y))
	if kind ~= "o" and UnitClassification then
		local ok, cls = pcall(UnitClassification, unit)
		cls = (ok and str(cls)) or ""
		if cls == "rare" or cls == "rareelite" or cls == "worldboss" then
			add(fmt("r", id, name, cls, map, x, y))
		end
	end
	if type(recordZone) == "function" then recordZone() end
end

local function vendorItems()
	if not (GetMerchantNumItems and GetMerchantItemID) then return nil, 0 end
	local okn, n = pcall(GetMerchantNumItems)
	n = (okn and num(n)) or 0
	local out = {}
	for i = 1, n do
		local ok, id = pcall(GetMerchantItemID, i)
		id = (ok and num(id)) or nil
		if id then out[#out + 1] = format("%d", id) end
	end
	return #out > 0 and concat(out, ",") or nil, n
end

local function recordVendor()
	if not enabled() then return end
	local kind, id = npcRef("npc")
	if not id or kind == "o" then
		kind, id = npcRef("target")
	end
	local items, n = vendorItems()
	if n == 0 then
		vendorWaiting = (vendorWaiting or 0) + 1
		if vendorWaiting <= 5 then
			if C_Timer and C_Timer.After then
				pcall(C_Timer.After, 0.1, function()
					pcall(recordVendor)
				end)
			end
		end
		return
	end
	vendorWaiting = nil
	local map, x, y = position()
	if not (map and x and y) then map, x, y = position() end
	if not (map and x and y and id) then return end
	add(fmt("v", id, map, x, y, items or ""))
	if GetMerchantItemLink then
		for i = 1, n do
			local ok, link = pcall(GetMerchantItemLink, i)
			if ok and str(link) and type(recordItem) == "function" then recordItem(link) end
		end
	end
end

local function questID()
	if not GetQuestID then return end
	local ok, q = pcall(GetQuestID)
	if ok then return num(q) end
end

local function questCtx()
	local kind, id = npcRef("npc")
	local map, x, y = position()
	if not (map and x and y) then map, x, y = position() end
	return { q = questID(), kind = kind, id = id, map = map, x = x, y = y, at = GetTime and GetTime() or 0 }
end

local function recordGiver(role, ctx)
	if not (ctx and ctx.q and ctx.kind and ctx.id and ctx.map and ctx.x and ctx.y) then return end
	add(fmt("g", ctx.q, role, ctx.kind, ctx.id, ctx.map, ctx.x, ctx.y))
end

local function recordQuest(flag, ctx, q)
	q = q or (ctx and ctx.q)
	if not q then return end
	local map, x, y
	if ctx then map, x, y = ctx.map, ctx.x, ctx.y end
	if not (map and x and y) then map, x, y = position() end
	if not (map and x and y) then return end
	add(fmt("q", q, flag, map, x, y))
end

local function take(ctx, q)
	if not ctx then return end
	if ctx.q and q and ctx.q ~= q then return end
	if (GetTime and GetTime() or 0) - (ctx.at or 0) > 30 then return end
	return ctx
end

local function recordKill(guid, name, levelHint)
	if not enabled() then return end
	local kind, id = parseGUID(guid)
	if not id then return end
	if kind ~= "Creature" and kind ~= "Vehicle" and kind ~= "GameObject" then return end
	local map, x, y = position()
	if not (map and x and y) then return end
	local level = num(levelHint) or 0
	add(fmt("k", id, cleanName(name), level, map, x, y))
end

local function combatSnapshot(...)
	if CombatLogGetCurrentEventInfo then
		local ok, a1, a2, a3, a4, a5, a6, a7, a8, a9 = pcall(CombatLogGetCurrentEventInfo)
		if ok then return a1, a2, a3, a4, a5, a6, a7, a8, a9 end
		return
	end
	return ...
end

local function onCombatPayload(subevent, destGUID, destName)
	if not enabled() then return end
	subevent = str(subevent)
	if subevent ~= "UNIT_DIED" and subevent ~= "PARTY_KILL" and subevent ~= "UNIT_DESTROYED" then return end
	if not destGUID then return end
	recordKill(destGUID, destName)
end

function itemIdFromLink(link)
	if not str(link) then return end
	return tonumber(link:match("item:(%d+)"))
end

local function sourceFromLootSlot(i)
	if not GetLootSourceInfo then return end
	local ok, guid = pcall(GetLootSourceInfo, i)
	if ok and guid then
		local kind, id = parseGUID(guid)
		if id then
			if kind == "GameObject" then return "o", id end
			if kind == "Creature" or kind == "Vehicle" then return "c", id end
			return "c", id
		end
	end
end

local function recordLootWindow()
	if not enabled() then return end
	if not GetNumLootItems then return end
	local n = GetNumLootItems() or 0
	if n == 0 then return end
	local map, x, y = position()
	if not (map and x and y) then return end
	local fallbackKind, fallbackId = npcRef("target")
	for i = 1, n do
		local link
		if GetLootSlotLink then
			local okl, lnk = pcall(GetLootSlotLink, i)
			if okl then link = str(lnk) end
		end
		local id = itemIdFromLink(link)
		if not id and GetLootSlotInfo then
			local ok, _, _, _, _, _, itemId = pcall(GetLootSlotInfo, i)
			if ok then id = num(itemId) end
		end
		if id then
			local qty = 1
			if GetLootSlotInfo then
				local ok, _, _, q = pcall(GetLootSlotInfo, i)
				if ok then qty = num(q) or 1 end
			end
			local sk, sid = sourceFromLootSlot(i)
			if not sid then sk, sid = fallbackKind, fallbackId end
			add(fmt("l", id, sk or "", sid or 0, map, x, y, qty))
			recordItem(link or id)
		end
	end
end

local function recordChatLoot(text)
	if not enabled() or not str(text) then return end
	local id = itemIdFromLink(text)
	if not id then return end
	local now = GetTime and GetTime() or 0
	if now - lootAt < 0.2 then return end
	local map, x, y = position()
	if not (map and x and y) then return end
	local qty = tonumber(text:match("x(%d+)") ) or 1
	local key = id .. ":" .. map .. ":" .. x .. ":" .. y .. ":" .. qty
	if key == lootKey and now - lootAt < 1 then return end
	lootAt, lootKey = now, key
	local sk, sid = npcRef("target")
	add(fmt("l", id, sk or "", sid or 0, map, x, y, qty))
	recordItem(id)
end

function recordZone()
	if not enabled() then return end
	local d = NolvusCollectorDB
	if type(d) == "table" and type(d.off) == "table" and d.off.zone == true then return end
	local map, x, y = position()
	if not map then return end
	if map == lastMap then return end
	lastMap = map
	local zone, sub = "", ""
	if GetZoneText then
		local okz, z = pcall(GetZoneText)
		if okz then zone = cleanName(z) end
	end
	if GetSubZoneText then
		local oks, z = pcall(GetSubZoneText)
		if oks then sub = cleanName(z) end
	end
	add(fmt("z", map, zone, sub, x or 0, y or 0))
end

local function say(msg)
	if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
		pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, "|cff9d8cffNolvus Collector|r: " .. tostring(msg or ""))
	end
end

local function statusText()
	local c = counts()
	return format(
		"%d records saved in this game file (NPCs %d, objects %d, vendors %d, givers %d, quests %d, kills %d, loot %d, zones %d, items %d, spells %d, quest text %d, rares %d). The game only writes this to disk when you log out or type /reload. The Nolvus Launcher then sends new rows, about every 10 minutes and right after you close the game.",
		c.total, c.n, c.o, c.v, c.g, c.q, c.k, c.l, c.z, c.i, c.s, c.t, c.r
	)
end

local function maybeRemind()
	if remindShown or not remindFlushOn() or not enabled() then return end
	if newSinceRemind < 1 then return end
	remindShown = true
	say("New world data is waiting in memory. Type /reload or log out when convenient so the launcher can send it. Type /nolc for a count, or /nolc remind off to stop this note.")
end

local function armRemind()
	if C_Timer and C_Timer.After then
		pcall(C_Timer.After, 600, function() pcall(maybeRemind) end)
		return
	end
	local f = CreateFrame("Frame")
	local t = 0
	f:SetScript("OnUpdate", function(self, elapsed)
		t = t + (elapsed or 0)
		if t >= 600 then
			self:SetScript("OnUpdate", nil)
			pcall(maybeRemind)
		end
	end)
end


function itemStats(link)
	if not (GetItemStats and str(link)) then return "" end
	local ok, stats = pcall(GetItemStats, link)
	if not ok or type(stats) ~= "table" then return "" end
	local parts = {}
	for k, v in pairs(stats) do
		if usable(k) and usable(v) and type(k) == "string" and type(v) == "number" then
			parts[#parts + 1] = k:gsub("^ITEM_MOD_", ""):gsub("_SHORT$", "") .. "=" .. tostring(floor(v))
		end
	end
	table.sort(parts)
	return cleanText(concat(parts, ","), 300)
end

function recordItem(idOrLink)
	if not enabled() then return end
	local link, id
	if type(idOrLink) == "number" then
		id = idOrLink
	else
		link = str(idOrLink)
		id = itemIdFromLink(link)
	end
	if not id then return end
	local name, quality, ilvl, classId, subId, equip = "", 0, 0, 0, 0, ""
	local infoLink = link or id
	local ok, n, lnk, q, il, _, _, _, _, eq, _, _, cId, sId
	if C_Item and C_Item.GetItemInfo then
		ok, n, lnk, q, il, _, _, _, _, eq, _, _, cId, sId = pcall(C_Item.GetItemInfo, infoLink)
	end
	if (not ok or not n) and GetItemInfo then
		ok, n, lnk, q, il, _, _, _, _, eq, _, _, cId, sId = pcall(GetItemInfo, infoLink)
	end
	if ok then
		name, link = cleanName(n), str(lnk) or link
		quality, ilvl = num(q) or 0, num(il) or 0
		classId, subId = num(cId) or 0, num(sId) or 0
		equip = cleanName(eq)
	end
	local stats = itemStats(link)
	add(fmt("i", id, name, quality, ilvl, classId, subId, equip, stats, ""))
end

function spellText(id)
	if C_Spell and C_Spell.GetSpellDescription then
		local ok, d = pcall(C_Spell.GetSpellDescription, id)
		if ok then return cleanText(d, 400) end
	end
	if GetSpellDescription then
		local ok, d = pcall(GetSpellDescription, id)
		if ok then return cleanText(d, 400) end
	end
	return ""
end

function recordSpell(id, name)
	if not enabled() then return end
	id = num(id)
	if not id then return end
	local rank = ""
	if (not str(name) or name == "") and C_Spell and C_Spell.GetSpellInfo then
		local ok, info = pcall(C_Spell.GetSpellInfo, id)
		if ok and type(info) == "table" then
			name = info.name
			if info.rank then rank = tostring(info.rank) end
		end
	end
	if (not str(name) or name == "") and GetSpellInfo then
		local ok, n, r = pcall(GetSpellInfo, id)
		if ok then name, rank = n, str(r) or "" end
	end
	add(fmt("s", id, cleanName(name), cleanName(rank), spellText(id)))
end

local function questString(fn, maxLen)
	if type(fn) ~= "function" then return "" end
	local ok, v = pcall(fn)
	if not ok then return "" end
	return cleanText(v, maxLen)
end

function recordQuestText(flag)
	if not enabled() then return end
	local q = questID()
	if not q then return end
	local title = questString(GetTitleText, 120)
	local body = ""
	if flag == "d" then
		local desc = questString(GetQuestText, 280)
		local obj = questString(GetObjectiveText, 200)
		if desc ~= "" and obj ~= "" then body = desc .. " / " .. obj else body = desc ~= "" and desc or obj end
	elseif flag == "p" then
		body = questString(GetProgressText, 400)
	else
		body = questString(GetRewardText, 400)
	end
	add(fmt("t", q, flag, title, body))
end

local lastHandler = ""

local function handlerOff(name)
	local d = store()
	return d.off and d.off[name] == true
end

local function runHandler(name, fn)
	lastHandler = name
	if handlerOff(name) then return end
	defer(fn)
end

function noteBlock(event, addon, func)
	local d = store()
	d.lastBlock = { e = tostring(event or ""), a = tostring(addon or ""), f = tostring(func or ""), h = tostring(lastHandler or ""), t = time and time() or 0 }
	say("A game action was blocked (" .. tostring(func or "?") .. "). Last collector step: " .. tostring(lastHandler or "none") .. ". This is saved in memory until you log out or type /reload. To turn that step off: /nolcol off " .. tostring(lastHandler ~= "" and lastHandler or "mouseover"))
end

function defer(fn)
	if type(fn) ~= "function" then return end
	local function wrapped()
		pcall(fn)
	end
	if C_Timer and C_Timer.After then
		pcall(C_Timer.After, 0, wrapped)
		return
	end
	local f = CreateFrame("Frame")
	f:SetScript("OnUpdate", function(self)
		self:SetScript("OnUpdate", nil)
		pcall(fn)
	end)
end

function recordQuestItems()
	if not enabled() or type(recordItem) ~= "function" then return end
	local function take(typ, nfn, lfn)
		if type(nfn) ~= "function" or type(lfn) ~= "function" then return end
		local okn, n = pcall(nfn)
		n = (okn and num(n)) or 0
		for i = 1, n do
			local ok, link = pcall(lfn, typ, i)
			if ok and str(link) then recordItem(link) end
		end
	end
	take("required", GetNumQuestItems, GetQuestItemLink)
	take("reward", GetNumQuestRewards, GetQuestItemLink)
	take("choice", GetNumQuestChoices, GetQuestItemLink)
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, a, b, ...)
	if event == "ADDON_ACTION_FORBIDDEN" or event == "ADDON_ACTION_BLOCKED" then
		pcall(noteBlock, event, a, b)
		return
	end
	if event == "ADDON_LOADED" then
		if a == ADDON then
			pcall(registerDefaults)
			pcall(store)
			pcall(armRemind)
			-- Nolvus: write a taint log so a blocked action can be diagnosed after reload
			defer(function()
				if C_CVar and C_CVar.SetCVar then
					pcall(C_CVar.SetCVar, "taintLog", "2")
				elseif SetCVar then
					pcall(SetCVar, "taintLog", "2")
				end
				pcall(frame.RegisterEvent, frame, "ADDON_ACTION_FORBIDDEN")
				pcall(frame.RegisterEvent, frame, "ADDON_ACTION_BLOCKED")
			end)
		end
		return
	end
	if not enabled() then return end
	if event == "PLAYER_TARGET_CHANGED" then
		runHandler("target", function() seeUnit("target") end)
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		runHandler("mouseover", function() seeUnit("mouseover") end)
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		local unit = a
		if usable(unit) and unitOk(unit) then
			runHandler("nameplate", function() seeUnit(unit) end)
		end
	elseif event == "GOSSIP_SHOW" then
		runHandler("gossip", function()
			seeUnit("npc")
			seeUnit("target")
		end)
	elseif event == "MERCHANT_SHOW" then
		vendorWaiting = 0
		runHandler("merchant", recordVendor)
	elseif event == "MERCHANT_CLOSED" then
		vendorWaiting = nil
	elseif event == "QUEST_DETAIL" then
		runHandler("quest", function()
			detail = questCtx()
			recordGiver("s", detail)
			recordQuest("a", detail)
			if type(recordQuestText) == "function" then recordQuestText("d") end
			if type(recordQuestItems) == "function" then recordQuestItems() end
			if type(recordZone) == "function" then recordZone() end
		end)
	elseif event == "QUEST_COMPLETE" then
		runHandler("quest", function()
			complete = questCtx()
			recordGiver("e", complete)
			recordQuest("c", complete)
			if type(recordQuestText) == "function" then recordQuestText("c") end
			if type(recordQuestItems) == "function" then recordQuestItems() end
			if type(recordZone) == "function" then recordZone() end
		end)
	elseif event == "LOOT_OPENED" then
		runHandler("loot", function()
			recordLootWindow()
			if type(recordZone) == "function" then recordZone() end
		end)
	elseif event == "CHAT_MSG_LOOT" then
		local text = a
		runHandler("chatloot", function() recordChatLoot(text) end)
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		local _, subevent, _, _, _, _, _, destGUID, destName = combatSnapshot(a, b, ...)
		runHandler("combat", function() onCombatPayload(subevent, destGUID, destName) end)
	elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
		runHandler("zone", function()
			if type(recordZone) == "function" then recordZone() end
		end)
	end
end)

local EVENT_MAP = {
	mouseover = { "UPDATE_MOUSEOVER_UNIT" },
	target = { "PLAYER_TARGET_CHANGED" },
	nameplate = { "NAME_PLATE_UNIT_ADDED" },
	gossip = { "GOSSIP_SHOW" },
	merchant = { "MERCHANT_SHOW", "MERCHANT_CLOSED" },
	quest = { "QUEST_DETAIL", "QUEST_COMPLETE" },
	loot = { "LOOT_OPENED" },
	chatloot = { "CHAT_MSG_LOOT" },
	combat = { "COMBAT_LOG_EVENT_UNFILTERED" },
	zone = { "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" },
}

local function setHandlerEvents(name, enable)
	local list = EVENT_MAP[name]
	if not list then return end
	for i = 1, #list do
		if enable then
			pcall(frame.RegisterEvent, frame, list[i])
		else
			pcall(frame.UnregisterEvent, frame, list[i])
		end
	end
end

pcall(frame.RegisterEvent, frame, "ADDON_LOADED")
setHandlerEvents("quest", true)
setHandlerEvents("merchant", true)
setHandlerEvents("loot", true)

local function setHandlerOff(name, off)
	name = str(name)
	if not name or not EVENT_MAP[name] then return false end
	local d = store()
	d.off[name] = off and true or nil
	setHandlerEvents(name, not off)
	return true
end

local function handlerStatus()
	local names = { "quest", "merchant", "loot", "mouseover", "target", "nameplate", "gossip", "chatloot", "combat", "zone" }
	local parts = {}
	for i = 1, #names do
		parts[#parts + 1] = names[i] .. (handlerOff(names[i]) and "=off" or "=on")
	end
	return concat(parts, ", ")
end

local function watchSettings()
	local L = legacy()
	if L and L.On then
		pcall(L.On, "SETTING_CHANGED", function(path)
			if path == "collector.enabled" then store() end
		end)
	end
	local c = core()
	if c and c.Watch then
		pcall(c.Watch, c, { "collector.enabled" }, function() store() end)
	end
	if Nolvus and Nolvus.On then
		pcall(Nolvus.On, "SETTING_CHANGED", function(path)
			if path == "collector.enabled" then store() end
		end)
	end
end
watchSettings()
registerDefaults()

SLASH_NOLCOLOFF1 = "/nolcol"
SlashCmdList.NOLCOLOFF = function(msg)
	local ok2, err2 = pcall(function()
		msg = type(msg) == "string" and msg:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
		local cmd, name = msg:match("^(%S+)%s+(%S+)$")
		if not cmd then cmd = msg end
		if cmd == "off" and name then
			if setHandlerOff(name, true) then
				say("Step '" .. name .. "' is off. Type /reload if a blocked-action popup just appeared, then try again.")
			else
				say("Unknown step. Try: /nolcol off mouseover")
			end
		elseif cmd == "on" and name then
			if setHandlerOff(name, false) then
				say("Step '" .. name .. "' is on.")
			else
				say("Unknown step. Try: /nolcol on mouseover")
			end
		else
			say("Collector steps: " .. handlerStatus() .. ". Type /nolcol off <step> or /nolcol on <step>.")
			local d = store()
			if d.lastBlock and d.lastBlock.f then
				say("Last blocked action: " .. tostring(d.lastBlock.f) .. " during step " .. tostring(d.lastBlock.h or "?") .. ".")
			end
		end
	end)
	if not ok2 then pcall(say, "Command failed.") end
end

SLASH_NOLCOLLECT1 = "/nolc"
SlashCmdList.NOLCOLLECT = function(msg)
	local okSlash, errSlash = pcall(function()
	msg = type(msg) == "string" and msg:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
	if msg == "remind on" then
		local L, c = legacy(), core()
		if L and L.Set then pcall(L.Set, "collector.remindFlush", true)
		elseif c and c.Set then pcall(c.Set, c, "collector.remindFlush", true) end
		remindShown = false
		newSinceRemind = newSinceRemind > 0 and newSinceRemind or 1
		say("I will remind you once, about 10 minutes after login, if new data is waiting. It still only goes to disk on logout or /reload.")
	elseif msg == "remind off" then
		local L, c = legacy(), core()
		if L and L.Set then pcall(L.Set, "collector.remindFlush", false)
		elseif c and c.Set then pcall(c.Set, c, "collector.remindFlush", false) end
		remindShown = true
		say("Reminder off. Type /nolc remind on to turn it back on.")
	elseif msg == "off" then
		local L, c = legacy(), core()
		if L and L.Set then pcall(L.Set, "collector.enabled", false)
		elseif c and c.Set then pcall(c.Set, c, "collector.enabled", false)
		elseif Nolvus and Nolvus.Set then pcall(Nolvus.Set, "collector.enabled", false) end
		say("Collector is off for this character's settings. Type /nolc on to turn it back on.")
	elseif msg == "on" then
		local L, c = legacy(), core()
		if L and L.Set then pcall(L.Set, "collector.enabled", true)
		elseif c and c.Set then pcall(c.Set, c, "collector.enabled", true)
		elseif Nolvus and Nolvus.Set then pcall(Nolvus.Set, "collector.enabled", true) end
		store()
		say("Collector is on.")
	elseif msg == "reload" or msg == "flush" then
		say("The game cannot write this file until you log out or type /reload yourself. I will not reload for you. After that, leave the Nolvus Launcher running and it will send the new rows.")
	else
		say(statusText())
		say("Commands: /nolc  /nolc on  /nolc off  /nolc reload  /nolc remind on  /nolc remind off  /nolcol")
	end
	end)
	if not okSlash and errSlash then
		pcall(say, "Command failed.")
	end
end
