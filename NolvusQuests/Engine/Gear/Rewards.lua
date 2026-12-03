





















local ADDON, ns = (...), NolvusQuests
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


local function dearer(a, b)
	if a.value ~= b.value then return a.value > b.value end
	if a.usable ~= b.usable then return a.usable end
	return better(a, b)
end

function Gear.RankChoices(links)
	local list, pick, pending = {}, nil, false
	for i, link in ipairs(links) do
		local e = { index = i, link = link, id = link and Gear.ItemID(link), usable = false, upgrade = false }
		local r = link and Gear.CompareToEquipped(link)
		if r and r.pending then
			e.pending, pending = true, true
		elseif r and r.usable then
			e.usable, e.score, e.minLevel, e.flbis, e.empty = true, r.score, r.minLevel, r.flbis, r.empty
			e.upgrade, e.delta, e.pct = Gear.IsUpgrade(link)
		end
		list[i] = e

		if e.usable and (e.score or e.delta) and (not pick or better(e, list[pick])) then pick = i end
	end
	if pending then return list, nil, nil, true, false end
	if pick and list[pick].upgrade then return list, pick, pick, false, false end

	local dear
	for i, e in ipairs(list) do
		e.value = e.link and Gear.SellPrice(e.link)
		if e.value == nil then
			if e.link then pending = true end
		elseif e.value > 0 and (not dear or dearer(e, list[dear])) then
			dear = i
		end
	end
	if pending then return list, nil, nil, true, false end
	if dear then return list, dear, nil, false, true end
	return list, pick, nil, false, false
end
