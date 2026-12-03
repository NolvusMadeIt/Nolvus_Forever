




















local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local format, concat = string.format, table.concat

function QoL.Kept(itemID)
	local E = ns.Engine
	local items = itemID and E and E.KeptItems and E.KeptItems()
	return items and items[itemID] or nil
end

function QoL.KeptToSell()
	local out, seen = {}, {}
	for bag = 0, Client.NumBags() do
		for slot = 1, Client.NumSlots(bag) do
			local info = Client.SlotInfo(bag, slot)
			local id = info and info.itemID
			if id and not seen[id] and not info.hasNoValue and QoL.Kept(id) and (Client.SellPrice(id) or 0) > 0 then
				seen[id] = true
				out[#out + 1] = { item = id, link = info.hyperlink }
			end
		end
	end
	return out
end

local atMerchant = false


local function color(name, r, g, b)
	local T = ns.Theme
	local cr, cg, cb
	if name == "accent" and T and T.Accent then cr, cg, cb = T.Accent()
	elseif T and T.Color then cr, cg, cb = T.Color(name) end
	if cr then return cr, cg, cb end
	return r, g, b
end




local TITLE_MAX = 32
local function shortTitle(t)
	local n = 0
	for pos in t:gmatch("()[%z\1-\127\194-\244][\128-\191]*") do
		n = n + 1
		if n > TITLE_MAX then
			local head = t:sub(1, pos - 1)
			if not t:sub(pos, pos):match("%s") then head = head:match("^(.*%S)%s") or head end
			return (head:gsub("[%s%p]+$", "")) .. "\226\128\166"
		end
	end
	return t
end

local function levelsText(g)
	local G = ns.Guides
	local lo, hi
	if G and G.Levels then lo, hi = G.Levels(g) else lo, hi = g.minLevel, g.maxLevel end
	if not (lo or hi) then return nil end
	lo, hi = lo or hi, hi or lo
	if lo == hi then return format("%d", lo) end
	return format("%d-%d", lo, hi)
end







function QoL.MaterialCounts(itemID)
	local E, M = ns.Engine, ns.Materials
	if not (itemID and E and E.MaterialRows and M and M.Tracked and M.Tracked()[itemID]) then return nil end
	local out
	for _, sec in ipairs(E.MaterialRows()) do
		for _, row in ipairs(sec.items) do
			if row.item == itemID then
				out = out or {}
				out[#out + 1] = { row.held, row.need, sec.title }
			end
		end
	end
	return out
end







function QoL.KeptLines(itemID)
	local E = ns.Engine
	local list = itemID and E and E.ItemGuides and E.ItemGuides(itemID)
	local counts = QoL.MaterialCounts(itemID)
	local running = counts and E.GetGuide and E.GetGuide()

	if running and not (list and list[1].guide == running) then
		list = list or {}
		table.insert(list, 1, { guide = running })
	end
	if not list then return nil end
	local lines = {}
	for i, e in ipairs(list) do
		local g = e.guide
		local text = g.title or g.id or "?"
		local levels = levelsText(g)
		if levels then text = levels .. " " .. text end
		local s = e.step
		if s then


			local step = g.steps and g.steps[s]
			local title = step and type(step.title) == "string" and step.title ~= "" and step.title or nil
			if title then title = shortTitle(title) end
			if E.StepNumberOf then s = E.StepNumberOf(g, s) end
			text = title and format(L["%s: step %d (%s)"], text, s, title) or format(L["%s: step %d"], text, s)
		end
		local r, gr, b = color("textDim", 0.8, 0.8, 0.8)
		lines[#lines + 1] = { text, r, gr, b }
		if i == 1 and running then
			r, gr, b = color("text", 1, 1, 1)
			for _, c in ipairs(counts) do
				lines[#lines + 1] = { "  " .. format(L["%s / %s for %s"], ns.Thousands(c[1]), ns.Thousands(c[2]), c[3]), r, gr, b }
			end
		end
	end
	local header
	if atMerchant then
		header = { L["Don't sell, used in guides:"], color("warning", 1, 0.6, 0.25) }
	else
		header = { L["Used in guides:"], color("accent", 1, 0.82, 0) }
	end
	return { header = header, lines = lines }
end


local H = ns.Hooks
if H and H.ItemLines then
	H.ItemLines("keep", function(tooltip, _, itemID)
		local block = QoL.KeptLines(itemID)
		if not block then return end
		local h = block.header
		H.AddLine(tooltip, h[1], nil, h[2], h[3], h[4])
		for _, l in ipairs(block.lines) do H.AddLine(tooltip, "  " .. l[1], nil, l[2], l[3], l[4]) end
	end)
end


local function itemText(e)
	if type(e.link) == "string" and e.link ~= "" then return e.link end
	local N = ns.Names
	local name = N and N.Item and N.Item(e.item)
	if not name and C_Item and C_Item.GetItemInfo then name = C_Item.GetItemInfo(e.item) end
	return name or ("item:" .. e.item)
end

ns.RegisterEvent("MERCHANT_SHOW", function()
	atMerchant = true
	local list = QoL.KeptToSell()
	if #list == 0 then return end
	local names = {}
	for i, e in ipairs(list) do names[i] = itemText(e) end
	ns.Print(format(#list == 1 and L["Keep %s: a later step of the guide needs it."] or L["Keep %s: later steps of the guide need them."], concat(names, ", ")))
end)
ns.RegisterEvent("MERCHANT_CLOSED", function() atMerchant = false end)
