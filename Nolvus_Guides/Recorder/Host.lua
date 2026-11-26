-- Nolvus Guides: what the Recorder (from Nolvus 2.x) may ask of the guide addon around it.
-- In 2.x this was the global Nolvus table; here it is a small private table over NG.
local _, NG = ...
NG.Recorder = NG.Recorder or {}
local ns = NG.Recorder

local function startField(id)
	local chunks = NG.QuestDBChunks and NG.QuestDBChunks.quests
	for _, ch in ipairs(chunks or {}) do
		if id >= ch.lo and id <= ch.hi then
			local key = "\n" .. id .. "\t"
			local s = ch.text:find(key, 1, true)
			if not s then return nil end
			local e = ch.text:find("\n", s + 1, true)
			local line = ch.text:sub(s + #key, (e or 0) - 1)
			local n, f = 0, nil
			for part in (line .. ";"):gmatch("([^;]*);") do
				n = n + 1
				if n == 7 then f = part break end
			end
			if not f or f == "" then return nil end
			if f:sub(1, 1) == "{" then
				local out = {}
				for v in (f:sub(2) .. ","):gmatch("([^,]*),") do out[#out + 1] = tonumber(v) end
				return out
			end
			return tonumber(f)
		end
	end
	return nil
end

local ids
local QuestDB = {
	F = { START = 7 },
	IsLoaded = function() return NG.QuestDBChunks ~= nil end,
	QuestIds = function()
		if not ids then
			ids = {}
			for _, ch in ipairs((NG.QuestDBChunks and NG.QuestDBChunks.quests) or {}) do
				for sid in ch.text:gmatch("\n(%d+)\t") do ids[#ids + 1] = tonumber(sid) end
			end
		end
		return ids
	end,
	-- only the start field: the Recorder's quest-giver index needs nothing else (no decoded cache)
	QuestRecord = function(id) return { [7] = startField(id) } end,
	Each = function(v)
		if type(v) == "table" then return ipairs(v) end
		local done = false
		return function()
			if done or v == nil then return nil end
			done = true
			return 1, v
		end
	end,
}

local Engine = {
	GetGuide = function()
		for _, g in ipairs(NG.GuideList and NG:GuideList() or {}) do
			if g.current then return { id = g.id } end
		end
		return nil
	end,
}

ns.Host = { QuestDB = QuestDB, Engine = Engine, On = function() end }
