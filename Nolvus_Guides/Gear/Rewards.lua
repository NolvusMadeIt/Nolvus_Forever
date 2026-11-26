-- From Nolvus 2.x (Gear). Runs on the small 2.x adapter in Legacy\Shim.lua.
local ADDON, NG = ...
local ns = NG.Legacy

local Gear = ns.Gear
local ipairs = ipairs

local function better(a, b)
	if a.upgrade ~= b.upgrade then return a.upgrade end
	local da, db = a.upgrade and a.delta or a.score or 0, b.upgrade and b.delta or b.score or 0
	if da ~= db then return da > db end
	if (a.score or 0) ~= (b.score or 0) then return (a.score or 0) > (b.score or 0) end
	if (a.id or 0) ~= (b.id or 0) then return (a.id or 0) < (b.id or 0) end
	return a.index < b.index
end

function Gear.RankChoices(links)
	local list, pick = {}, nil
	for i, link in ipairs(links) do
		local e = { index = i, link = link, id = link and Gear.ItemID(link), usable = false, upgrade = false }
		local r = link and Gear.CompareToEquipped(link)
		if r and r.usable then
			e.usable, e.score, e.minLevel = true, r.score, r.minLevel
			e.upgrade, e.delta, e.pct = Gear.IsUpgrade(link)
		end
		list[i] = e
		if e.usable and e.score and (not pick or better(e, list[pick])) then pick = i end
	end
	return list, pick, (pick and list[pick].upgrade) and pick or nil
end
