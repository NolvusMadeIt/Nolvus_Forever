








local ADDON, ns = (...), NolvusQuests
local N = {}
ns.NewQuests = N

local L = ns.L

local byte, gsub, floor, format = string.byte, string.gsub, math.floor, string.format

ns.RegisterDefaults("ui", {
	newInForever = true,
})

local ids, width, count = "", 6, 0


function N.Register(w, text)
	if type(w) ~= "number" or w < 1 or type(text) ~= "string" then return end
	text = gsub(text, "%s+", "")
	if #text % w ~= 0 then return end
	ids, width, count = text, w, #text / w
end



local function at(i)
	local p, v = (i - 1) * width, 0
	for k = p + 1, p + width do v = v * 10 + byte(ids, k) - 48 end
	return v
end


function N.IsNew(id)
	id = tonumber(id)
	if not id or count == 0 then return false end
	local lo, hi = 1, count
	while lo <= hi do
		local mid = floor((lo + hi) / 2)
		local v = at(mid)
		if v == id then return true end
		if v < id then lo = mid + 1 else hi = mid - 1 end
	end
	return false
end


function N.Count() return count end

function N.Shown()
	return ns.Get("ui.newInForever") ~= false
end




local GLYPH = format("|T%s:8:16:0:0|t", "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\UI\\icon-forever")
function N.Glyph()
	return GLYPH
end



function N.Mark(id)
	if not N.Shown() or not N.IsNew(id) then return "" end
	return " " .. N.Glyph()
end


function N.TooltipText(id)
	if not N.Shown() or not N.IsNew(id) then return nil end
	return N.Glyph() .. " " .. L["New in Forever"]
end
