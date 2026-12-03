








































































































































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local type, pairs, ipairs, tostring = type, pairs, ipairs, tostring
local concat, wipe = table.concat, wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

local SIZE = 36
local RANGE_INTERVAL = 0.2
local MAX_NAMES = 5
local MACRO_LIMIT = 255



local MINI = 14
local MINI_GAP = 3
local PORTRAIT_CAP = 16










local TL = { MAX = 8, W = 208, H = 30, GAP = 2, FACE = 26, ANCHOR = 22, NEAR = 0.3, FLASH = 0.7,
	rows = {}, info = {}, cap = MAX_NAMES }






TL.STYLES = {
	full = { W = TL.W, H = TL.H, FACE = TL.FACE },
	slim = { W = 150, H = 20, FACE = 18, slim = true },
	column = { W = 32, H = 32, FACE = 30, tile = true },
	strip = { W = 32, H = 32, FACE = 30, tile = true, across = true },


	names = { W = 150, H = 20, FACE = 18, slim = true, noFace = true },
}
function TL.style() return TL.STYLES[ns.Get("qol.targetListStyle")] or TL.STYLES.full end


function TL.tileDone(r)
	local st = r.psStyle
	local p = st and st.tile and r.info and r.info.progress
	local cur, max = p and tonumber(p.cur), p and tonumber(p.max)
	return cur and max and max > 0 and cur >= max or false
end

local Buttons = {}
QoL.Buttons = Buttons







local DEFAULT_POS = { "CENTER", "CENTER", 260, -140 }
local SLOT = { bag = 2, hearth = 1, item = 0, target = -1, rare = -2 }
local BAG_LIFT = 2 * (SIZE + 8)
local BAG_DEFAULT_POS = { DEFAULT_POS[1], DEFAULT_POS[2], DEFAULT_POS[3], DEFAULT_POS[4] + BAG_LIFT }




ns.RegisterDefaults("buttons", {
	itemSize = SIZE, hearthSize = SIZE, targetSize = SIZE, rareSize = SIZE, bagSize = SIZE,
	spacing = 8,
	layout = "column",
	listUp = false,
	padding = 2,
	backing = "panel",
	backingColor = false,
	border = true,
	borderColor = false,
	borderSize = 1,
	hoverColor = false,
	labelScale = 1,
	labelOutline = "auto",
	miniSize = MINI,
	hotkey = true,
	hotkeyScale = 1,
	count = true,
	cooldownText = true,
	idleAlpha = 1,
	alpha = 1,
	glow = false,
	glowColor = false,
})

local SIZE_KEY = { item = "buttons.itemSize", hearth = "buttons.hearthSize", target = "buttons.targetSize", rare = "buttons.rareSize", bag = "buttons.bagSize" }


local function num(path, lo, hi, def)
	local v = tonumber(ns.Get(path))
	if not v then return def end
	return v < lo and lo or v > hi and hi or v
end

local function isColor(c)
	return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number"
end


function Buttons.Size(kind)
	return num(SIZE_KEY[kind] or SIZE_KEY.item, 16, 96, SIZE)
end

function Buttons.Column()
	local l = ns.Get("buttons.layout")
	return l ~= "row" and l ~= "rowReverse"
end









local offsets = { bag = {}, hearth = {}, item = { 0, 0 }, target = {}, rare = {} }
function Buttons.Offsets(rows)
	local gap = num("buttons.spacing", 0, 40, 8)
	local layout = ns.Get("buttons.layout")
	local sx, sy = 0, 1
	if layout == "row" then sx, sy = -1, 0 elseif layout == "rowReverse" then sx, sy = 1, 0 end
	local function walk(kinds, sign)
		local d, prev = 0, Buttons.Size("item")
		for i = 1, #kinds do
			local s = Buttons.Size(kinds[i])
			d = d + prev / 2 + gap + s / 2
			prev = s
			local o = offsets[kinds[i]]

			o[1], o[2] = sx == 0 and 0 or sign * sx * d, sy == 0 and 0 or sign * sy * d
		end
	end
	walk({ "hearth", "bag" }, 1)
	walk({ "target", "rare" }, -1)
	local x0, x1, y0 = Buttons.ListRect(rows)
	if x0 and not TL.up() then
		local t, r, h = offsets.target, offsets.rare, Buttons.Size("rare") / 2
		if layout == "row" then
			r[1] = math.max(r[1], t[1] + x1 + gap + h)
		elseif layout == "rowReverse" then
			r[1] = math.min(r[1], t[1] + x0 - gap - h)
		else
			r[2] = math.min(r[2], t[2] + y0 - gap - h)
		end
	end
	return offsets
end

local function Theme() return ns.Theme end

local function color(region, name, alpha)
	local T = Theme()
	local r, g, b, a = 1, 1, 1, 1
	if T and T.Color then r, g, b, a = T.Color(name) end
	a = (a or 1) * (alpha or 1)
	if region.SetVertexColor and region:GetObjectType() == "Texture" then
		region:SetVertexColor(r, g, b, a)
	elseif region.SetTextColor then
		region:SetTextColor(r, g, b, a)
	end
end

local function media(name)
	local T = Theme()
	return T and T.Media and T.Media(name) or ("Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\UI\\" .. name)
end

local function font(fs, role)
	local T = Theme()
	if T and T.Font then T.Font(fs, role) end
end




local function paintBorder(b, hover)
	local T = Theme()
	if not (T and T.Border) then return end
	local size = num("buttons.borderSize", 1, 4, 1)
	if hover then
		local c = ns.Get("buttons.hoverColor")
		if isColor(c) then
			T.Border(b, c[1], c[2], c[3], c[4] or 1, nil, size)
		else
			local r, g, bl = T.Accent()
			T.Border(b, r, g, bl, 1, nil, size)
		end
		return
	end
	if (b.closeUnit or b.psNear) and not TL.tileDone(b) then



		local r, g, bl = T.Color("success")
		T.Border(b, r, g, bl, 1, nil, math.max(2, size))
		return
	end
	local own = ns.Get("buttons.borderColor")
	if not ns.Get("buttons.border") then
		T.Border(b, 0, 0, 0, 0, nil, size)
	elseif isColor(own) then
		T.Border(b, own[1], own[2], own[3], own[4] or 1, nil, size)
	else
		local r, g, bl, a = T.Color("border")
		T.Border(b, r, g, bl, (a or 0.08) * 2.5, nil, size)
	end
end







local holder, set, bag, relabel
local placeLabel

function TL.count()
	local n = 0
	for i = 1, #TL.rows do
		if TL.rows[i].applied then n = n + 1 end
	end
	return n
end





function TL.side()
	local l = ns.Get("buttons.layout")
	if l == "row" then return "below" elseif l == "rowReverse" then return "belowLeft" end
	return ns.Get("qol.buttonTextSide") == "left" and "left" or "right"
end




function TL.up() return ns.Get("buttons.listUp") == true end




function Buttons.ListRect(n, side)
	n = tonumber(n) or 0
	if n < 1 then return nil end
	side = side or TL.side()
	local st = TL.style()
	local h, w, g = Buttons.Size("target") / 2, st.W, num("buttons.spacing", 0, 40, 8)
	local tall = n * st.H + (n - 1) * TL.GAP
	if st.across then w, tall = n * st.W + (n - 1) * TL.GAP, st.H end
	local up = TL.up()
	local y0, y1
	if side == "right" or side == "left" then
		if up then y0, y1 = -h, tall - h else y0, y1 = h - tall, h end
		if side == "right" then return h + g, h + g + w, y0, y1 end
		return -h - g - w, -h - g, y0, y1
	end
	if up then y0, y1 = h + g, h + g + tall else y0, y1 = -h - g - tall, -h - g end
	if side == "below" then return -h, w - h, y0, y1 end
	return h - w, h, y0, y1
end





function Buttons.PlaceList(t, mark, rows, scale, side)
	if not t then return end
	side = side or TL.side()
	local g = num("buttons.spacing", 0, 40, 8)
	local right = side == "right" or side == "belowLeft"
	if mark then
		if scale then mark:SetScale(scale) end
		local m = math.min(TL.ANCHOR, Buttons.Size("target"))
		mark:SetSize(m, m)
		mark:ClearAllPoints()
		mark:SetPoint(right and "TOPRIGHT" or "TOPLEFT", t, right and "TOPRIGHT" or "TOPLEFT", 0, 0)

		local l = mark.Label
		if l then
			l:ClearAllPoints()
			if side == "right" then l:SetPoint("RIGHT", mark, "LEFT", -8, 0)
			elseif side == "left" then l:SetPoint("LEFT", mark, "RIGHT", 8, 0)
			elseif TL.up() then l:SetPoint("TOP", mark, "BOTTOM", 0, -4)
			else l:SetPoint("BOTTOM", mark, "TOP", 0, 4) end
		end
	end

	local up = TL.up()
	local edge, far = up and "BOTTOM" or "TOP", up and "TOP" or "BOTTOM"
	local dy = up and 1 or -1



	local st = TL.style()
	local back = side == "left" or side == "belowLeft"
	for i = 1, #rows do
		local r = rows[i]
		if scale then r:SetScale(scale) end
		r.psStyle, r.psSide, r.psUp = st, side, up
		r:SetSize(st.W, st.H)
		TL.layout(r)
		r:ClearAllPoints()
		if i > 1 and st.across then
			if back then
				r:SetPoint("RIGHT", rows[i - 1], "LEFT", -TL.GAP, 0)
			else
				r:SetPoint("LEFT", rows[i - 1], "RIGHT", TL.GAP, 0)
			end
		elseif i > 1 then
			r:SetPoint(edge, rows[i - 1], far, 0, dy * TL.GAP)
		elseif side == "right" then
			r:SetPoint(edge .. "LEFT", t, edge .. "RIGHT", g, 0)
		elseif side == "left" then
			r:SetPoint(edge .. "RIGHT", t, edge .. "LEFT", -g, 0)
		elseif side == "below" then
			r:SetPoint(edge .. "LEFT", t, far .. "LEFT", 0, dy * g)
		else
			r:SetPoint(edge .. "RIGHT", t, far .. "RIGHT", 0, dy * g)
		end
	end
end







function Buttons.Covers()
	local out = {}
	local function add(f)
		if not (f and f:IsVisible()) then return end
		local l, b, r, t = f:GetLeft(), f:GetBottom(), f:GetRight(), f:GetTop()
		if not (l and b and r and t) then return end
		local e = f:GetEffectiveScale() or 1
		out[#out + 1] = { l * e, b * e, r * e, t * e }
	end
	for i = 1, set and #set or 0 do add(set[i]) end
	for i = 1, #TL.rows do add(TL.rows[i]) end
	add(TL.anchor)
	return out
end

local function savedPos()
	local p = QoL.State().buttonPos
	return type(p) == "table" and p or DEFAULT_POS
end

local function savedBagPos()
	local p = QoL.State().bagButtonPos
	return type(p) == "table" and p or BAG_DEFAULT_POS
end





local function adoptBagPos()
	local s = QoL.State()
	if s.bagButtonOwn then return end
	s.bagButtonOwn = true
	local p = s.buttonPos
	if type(p) == "table" and s.bagButtonPos == nil then
		s.bagButtonPos = { p[1], p[2], p[3], p[4] + BAG_LIFT }
	end
end






local placedSoon = QoL.Coalesce(function() ns.Fire("QUEST_BUTTONS_PLACED") end)








local function placeNow()
	local p, s = savedPos(), ns.Get("qol.buttonScale") or 1
	local n = TL.count()
	local at, item = Buttons.Offsets(n), Buttons.Size("item")
	local half = item / 2
	local left, right, top, bottom = 0, 0, 0, 0

	local function cover(x0, x1, y0, y1)
		left, right = math.min(left, x0 + half), math.max(right, x1 - half)
		top, bottom = math.max(top, y1 - half), math.min(bottom, y0 + half)
	end
	for kind, o in pairs(at) do
		if kind ~= "bag" then
			local h = Buttons.Size(kind) / 2
			cover(o[1] - h, o[1] + h, o[2] - h, o[2] + h)
		end
	end

	local x0, x1, y0, y1 = Buttons.ListRect(n)
	if x0 then
		local t = at.target
		cover(t[1] + x0, t[1] + x1, t[2] + y0, t[2] + y1)
	end
	holder:SetScale(s)
	holder:SetSize(item, item)
	holder:SetClampRectInsets(left, right, top, bottom)
	holder.psDragInsets = { left, right, top, bottom }
	holder:ClearAllPoints()
	holder:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	for i = 1, #set do
		local b = set[i]
		if b ~= bag then
			local o, size = at[b.psKind], Buttons.Size(b.psKind)
			b:SetScale(s)
			b:SetSize(size, size)
			b:ClearAllPoints()
			b:SetPoint("CENTER", holder, "CENTER", o[1], o[2])
		end
	end
	local bp, size = savedBagPos(), Buttons.Size("bag")
	bag:SetScale(s)
	bag:SetSize(size, size)
	bag:ClearAllPoints()
	bag:SetPoint(bp[1], UIParent, bp[2], bp[3], bp[4])
	for i = 1, #set do placeLabel(set[i]) end
	Buttons.PlaceList(Buttons.target, TL.anchor, TL.rows, s)
	placedSoon()
end

local function place()
	QoL.Secure("place", placeNow)

	if relabel then relabel() end
end




local moving
local function stopMoving(keepPosition)
	local f = moving
	if not f then return end
	moving = nil
	ns.StopDrag(keepPosition)
	if f == TL.dragPreview then return end
	local point, _, relPoint, x, y = f:GetPoint(1)
	if point then QoL.State()[f == bag and "bagButtonPos" or "buttonPos"] = { point, relPoint, x, y } end
	if relabel then relabel() end
end

ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() stopMoving(true) end)



function TL.startCombatDrag(mark)
	local left, top = holder:GetLeft(), holder:GetTop()
	local insets = holder.psDragInsets
	if not (left and top and insets) then return end
	local leftInset, rightInset, topInset, bottomInset = unpack(insets)
	local f = TL.dragPreview
	if not f then
		f = CreateFrame("Frame", nil, ns.UIParent)
		f:SetFrameStrata("DIALOG")
		f:SetMovable(true)
		f:SetClampedToScreen(true)
		f:Hide()
		TL.dragPreview = f
	end
	f:SetScale(holder:GetScale())
	f:SetSize(holder:GetWidth() + rightInset - leftInset, holder:GetHeight() + topInset - bottomInset)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + leftInset, top + topInset)
	local T = Theme()
	local red, green, blue = T.Accent()
	T.Border(f, red, green, blue, 0.85, nil, 2)
	if ns.StartDrag(mark, f, {
		onStart = function() f:Show() end,
		onStop = function()
			moving = nil
			f:Hide()
			local _, _, _, x, y = f:GetPoint(1)
			QoL.State().buttonPos = { "TOPLEFT", "BOTTOMLEFT", x - leftInset, y - topInset }
			QoL.Secure("place", placeNow)
		end,
	}, mark.psPressX, mark.psPressY) then
		moving = f
	end
end











local function useOnKeyDown(b, v)
	QoL.Secure("press:" .. b:GetName(), function() b:SetAttribute("useOnKeyDown", v) end)
end

local function hoverStart(b)
	if not QoL.InLockdown() then useOnKeyDown(b, false) end
end

local function hoverEnd(b)
	if not b.dragging then useOnKeyDown(b, nil) end
end


local function onPress(b, button)
	if button == "LeftButton" then b.psPressX, b.psPressY = GetCursorPosition() end
end




local function onDragStart(b)
	local inCombat = QoL.InLockdown()
	if inCombat and b ~= TL.anchor then return end
	b.dragging = true
	if not inCombat then useOnKeyDown(b, true) end

	if ns.DragLocked() then return end
	if inCombat then TL.startCombatDrag(b); return end
	local f = b == bag and bag or holder
	if ns.StartDrag(b, f, nil, b.psPressX, b.psPressY) then moving = f end
end

local function onDragStop(b)
	stopMoving()
	ns.After(0, function()
		b.dragging = nil
		local over = b:IsMouseOver() and not QoL.InLockdown()
		if over then useOnKeyDown(b, false) else useOnKeyDown(b, nil) end
	end)
end








local MOD_SHORT = { ALT = "a", CTRL = "c", SHIFT = "s", META = "m" }
function Buttons.KeyText(key)
	if type(key) ~= "string" or key == "" then return nil end
	local mods, base = "", key
	while true do
		local mod, rest = base:match("^(%u+)%-(.+)$")
		if not (mod and MOD_SHORT[mod]) then break end
		mods, base = mods .. MOD_SHORT[mod], rest
	end
	local n = base:match("^BUTTON(%d+)$")
	local text
	if n then
		text = "M" .. n
	elseif base == "MOUSEWHEELUP" then
		text = "MwU"
	elseif base == "MOUSEWHEELDOWN" then
		text = "MwD"
	else
		text = GetBindingText and GetBindingText(base, true) or base
		if type(text) ~= "string" or text == "" then text = base end
	end
	return mods .. text
end



function Buttons.BindingKey(action)
	local G = ns.Gamepad
	if G and G.BindingKeys then
		for _, key in ipairs(G.BindingKeys(action)) do
			if not G.IsChord(key) then return key end
		end
		return nil
	end
	return GetBindingKey and GetBindingKey(action) or nil
end

local function bindingText(b)
	return Buttons.KeyText(Buttons.BindingKey("CLICK " .. b:GetName() .. ":LeftButton"))
end

local function refreshHotkey(b)
	local t = bindingText(b)
	b.Hotkey:SetText(t or "")
end


local LABEL_SIDE = {
	right = { "LEFT", "RIGHT", 8, 0 },
	left = { "RIGHT", "LEFT", -8, 0 },
	above = { "BOTTOM", "TOP", 0, 4 },
	below = { "TOP", "BOTTOM", 0, -4 },
}







local function bagOverSet()
	local p, bp = savedPos(), savedBagPos()
	return bp[1] == p[1] and bp[2] == p[2] and bp[3] == p[3] and bp[4] == p[4] + BAG_LIFT
end

function placeLabel(b)
	local a = LABEL_SIDE[ns.Get("qol.buttonTextSide")] or LABEL_SIDE.right
	local column = Buttons.Column()


	if a == LABEL_SIDE.above and b.psKind == "rare" and column then a = LABEL_SIDE.below end
	local to, stack = b, b.psStack
	if a == LABEL_SIDE.above and stack and column then
		local slot, moved = SLOT[b.psKind], true
		while moved do
			moved = false
			for i = 1, #stack do
				local o = stack[i]

				local oSlot = SLOT[o.psKind]
				if o == bag and not bagOverSet() then oSlot = nil end
				if oSlot == slot + 1 and o:IsShown() then
					to, slot, moved = o, slot + 1, true
					break
				end
			end
		end
	end



	local mine = b.psKind == "target"
	local rows = mine and (b.miniCount or 0) > 0
	local side = a == LABEL_SIDE.left and "left" or a == LABEL_SIDE.right and "right" or nil
	b.Label:ClearAllPoints()
	b.Label:SetPoint(a[1], to, a[2], a[3], (rows and side) and math.floor(num("buttons.miniSize", 8, 32, MINI) / 2) or a[4])
	if not mine then return end
	local minis = b.Minis
	for k = 1, #minis do
		local m = minis[k]
		m:ClearAllPoints()
		if side == "left" then
			if k == 1 then m:SetPoint("TOPRIGHT", b.Label, "BOTTOMRIGHT", 0, -3) else m:SetPoint("RIGHT", minis[k - 1], "LEFT", -MINI_GAP, 0) end
		elseif side == "right" then
			if k == 1 then m:SetPoint("TOPLEFT", b.Label, "BOTTOMLEFT", 0, -3) else m:SetPoint("LEFT", minis[k - 1], "RIGHT", MINI_GAP, 0) end
		else
			if k == 1 then m:SetPoint("LEFT", b.Label, "RIGHT", 6, 0) else m:SetPoint("LEFT", minis[k - 1], "RIGHT", MINI_GAP, 0) end
		end
	end
end






local function buildFace(b, kind)
	b.psKind = kind
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(media("white"))
	bg:SetAllPoints(b)
	b.Bg = bg

	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.Icon = icon

	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture(media("white"))
	hl:SetAllPoints(icon)
	b.Hl = hl

	local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	cd:SetAllPoints(icon)
	b.Cooldown = cd

	local count = b:CreateFontString(nil, "OVERLAY")
	font(count, "number")
	count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
	b.Count = count

	local hotkey = b:CreateFontString(nil, "OVERLAY")
	font(hotkey, "small")

	hotkey:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
	hotkey:SetPoint("TOPRIGHT", b, "TOPRIGHT", -3, -3)
	hotkey:SetJustifyH("LEFT")
	hotkey:SetWordWrap(false)
	b.Hotkey = hotkey

	local label = b:CreateFontString(nil, "OVERLAY")
	font(label, "small")
	b.Label = label

	if kind == "target" or kind == "rare" then
		icon:SetTexture(media("qol-target"))
		icon:SetTexCoord(0, 1, 0, 1)
	end
	if kind == "target" then

		local badge = b:CreateTexture(nil, "OVERLAY")
		badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
		badge:Hide()
		b.Badge = badge

		b.Minis = {}
		for k = 1, MAX_NAMES - 1 do
			local m = b:CreateTexture(nil, "OVERLAY")
			m:Hide()
			b.Minis[k] = m
		end
	end
end


local fighting = false



function Buttons.Alpha(inCombat, hover)
	if hover then return 1 end
	if inCombat == nil then inCombat = fighting end
	return num(inCombat and "buttons.alpha" or "buttons.idleAlpha", 0, 1, 1)
end

local function applyAlpha(b)
	b:SetAlpha(Buttons.Alpha(nil, b.psHover))
end



local function ready(b)
	local id = b.itemID
	if not id or b.tint == "far" or Client.ItemCount(id) == 0 or not Client.ItemUsable(id) then return false end
	local start, duration = Client.ItemCooldown(id)
	return not (duration and duration > 1.5 and start and GetTime and start + duration > GetTime())
end




local function paintGlow(b)
	local kind = b.psKind
	local on = ns.Get("buttons.glow") and (b.psReady or kind == "rare" or ((kind == "item" or kind == "hearth") and ready(b))) or false
	b.psGlowOn = ns.Get("buttons.glow") and true or false
	local g = b.psGlow
	if not on then
		if g then g:Hide() end
		return
	end
	if not g then
		g = b:CreateTexture(nil, "BACKGROUND", nil, -8)
		g:SetTexture(media("glow"))
		g:SetPoint("TOPLEFT", b, "TOPLEFT", -12, 12)
		g:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 12, -12)
		g:SetBlendMode("ADD")
		local pulse = g:CreateAnimationGroup()
		pulse:SetLooping("BOUNCE")
		local fade = pulse:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0.35)
		fade:SetDuration(0.8)
		g.psPulse = pulse
		b.psGlow = g
	end
	local T = Theme()
	local own, r, gr, bl, a = ns.Get("buttons.glowColor"), 1, 0.82, 0, 0.9
	if isColor(own) then
		r, gr, bl, a = own[1], own[2], own[3], own[4] or 0.9
	elseif T and T.Accent then
		r, gr, bl = T.Accent()
	end
	g:SetVertexColor(r, gr, bl, a)
	g:Show()
	if ns.Get("ui.reduceMotion") then
		g.psPulse:Stop()
	elseif not g.psPulse:IsPlaying() then
		g.psPulse:Play()
	end
end



local OUTLINE = { outline = true, thick = "thick" }
local function outlineLabel(b, auto)
	local T = Theme()
	if not (T and T.SetOutline) then return end
	local v = ns.Get("buttons.labelOutline")
	if v == "theme" then
		T.SetOutline(b.Label, false)
	elseif OUTLINE[v] then
		T.SetOutline(b.Label, OUTLINE[v])
	else
		T.SetOutline(b.Label, auto)
	end
end




local function skinParts(b)
	local p = b.psSkinParts
	if not p then
		p = { ground = b.Bg, icon = b.Icon, highlight = b.Hl, cooldown = b.Cooldown, count = b.Count, hotkey = b.Hotkey,
			label = b.Label, badge = b.Badge }
		b.psSkinParts = p
	end
	p.glow = b.psGlow
	return p
end


local function skinHook(b)
	local T = Theme()
	if T and T.SkinHooks and T.SkinHooks("actionButton") then
		T.SkinHook("actionButton", b, b.psKind, skinParts(b), b.psHover and true or false)
	end
end





local paintTarget
local function paintFace(b)
	local T = Theme()
	local bg = b.Bg
	local backing, own = ns.Get("buttons.backing"), ns.Get("buttons.backingColor")
	if backing == "none" then
		bg:Hide()
	else
		bg:Show()
		if isColor(own) then bg:SetVertexColor(own[1], own[2], own[3], own[4] or 1) else color(bg, backing == "dark" and "scrim" or "panel") end
	end
	if T and T.Wash then b.Hl:SetVertexColor(T.Wash("hover")) else b.Hl:SetVertexColor(1, 1, 1, 0.07) end
	local pad = num("buttons.padding", 0, 8, 2)
	b.Icon:ClearAllPoints()
	b.Icon:SetPoint("TOPLEFT", b, "TOPLEFT", pad, -pad)
	b.Icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -pad, pad)
	color(b.Count, "text")
	color(b.Hotkey, "textDim")
	b.Count:SetShown(ns.Get("buttons.count") and true or false)
	b.Hotkey:SetShown(ns.Get("buttons.hotkey") and true or false)

	local numbers = ns.Get("buttons.cooldownText") and true or false
	if b.Cooldown.SetHideCountdownNumbers then b.Cooldown:SetHideCountdownNumbers(not numbers) end
	b.Cooldown.noCooldownCount = (not numbers) or nil
	if T and T.SetFontScale then
		T.SetFontScale(b.Label, num("buttons.labelScale", 0.6, 2, 1))
		T.SetFontScale(b.Hotkey, num("buttons.hotkeyScale", 0.6, 2, 1))
	end
	if b.psKind == "target" then
		local m = num("buttons.miniSize", 8, 32, MINI)
		b.Badge:SetSize(m, m)
		for k = 1, #b.Minis do b.Minis[k]:SetSize(m, m) end
	end
	paintBorder(b, b.psHover)
	paintGlow(b)
	if b.psKind == "target" then
		paintTarget(b)
	else



		local ember = b.psKind == "rare" and T and T.House("rareEmber")
		if b.psKind == "rare" then color(b.Icon, ember and "rare" or "quest") end
		color(b.Label, ember and "rare" or "textDim")
		outlineLabel(b, ember and true or false)
		placeLabel(b)
	end
	skinHook(b)
end
Buttons.Paint = paintFace





function Buttons.NewFace(parent, kind)
	local b = CreateFrame("Button", nil, parent)
	buildFace(b, kind)
	local size = Buttons.Size(kind)
	b:SetSize(size, size)
	paintFace(b)
	return b
end



local function wire(b, onEnter)
	b:SetScript("OnEnter", function(self)
		self.psHover = true

		if QoL.QuickBind.Hover(self) then return end
		paintBorder(self, true)
		if self.psKind then skinHook(self) end
		applyAlpha(self)
		hoverStart(self)
		if GameTooltip and onEnter then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			onEnter(self, GameTooltip)
			if ns.Theme then ns.Theme.TipDots(GameTooltip) end
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self)
		self.psHover = nil
		paintBorder(self, false)
		if self.psKind then skinHook(self) end
		applyAlpha(self)
		hoverEnd(self)
		if GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
	end)
	b:HookScript("OnMouseDown", onPress)
	b:SetScript("OnDragStart", onDragStart)
	b:SetScript("OnDragStop", onDragStop)

	b:SetScript("OnHide", function(self) if self.dragging then onDragStop(self) end end)
end

local function newButton(name, kind, onEnter)
	local b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	b.psLive = true
	local size = Buttons.Size(kind)
	b:SetSize(size, size)
	b:SetFrameStrata("MEDIUM")



	b:RegisterForClicks("LeftButtonUp", "LeftButtonDown", "RightButtonUp", "RightButtonDown")
	b:RegisterForDrag("LeftButton")

	QoL.Secure("init:" .. name, function() if not b.itemID and not b.spellID and not b.psDisenchant and not b.applied then b:Hide() end end)
	buildFace(b, kind)
	paintFace(b)
	local T = Theme()
	if T and T.OnChanged then T.OnChanged(function() if not (T.LiveHidden and T.LiveHidden(b)) then paintFace(b) end end) end

	wire(b, onEnter)

	refreshHotkey(b)
	applyAlpha(b)
	return b
end







local function coolingLeft(start, duration)
	if type(start) ~= "number" or type(duration) ~= "number" or start <= 0 or duration <= 1.5 then return nil end
	local left = start + duration - GetTime()
	return left > 0 and left or nil
end

local function paintItem(b)
	local id = b.itemID
	if not id then
		if b.psDisenchant then Buttons.PaintDisenchant(b) end
		return
	end
	b.Icon:SetTexture(Client.ItemIcon(id) or media("icon-use"))
	local n = Client.ItemCount(id)
	b.Count:SetText(n > 1 and tostring(n) or "")
	local start, duration = Client.ItemCooldown(id)
	if duration and duration > 0 then b.Cooldown:SetCooldown(start, duration) else b.Cooldown:Clear() end

	b.Icon:SetDesaturated(n == 0 or not Client.ItemUsable(id) or (b.psKind == "hearth" and coolingLeft(start, duration) ~= nil))
	if b.psGlowOn then paintGlow(b) end
end



local function paintSpell(b)
	local id = b.spellID
	if not id then return end
	local C = ns.Compat
	b.Icon:SetTexture(C.SpellIcon(id) or media("icon-use"))
	b.Icon:SetVertexColor(1, 1, 1, 1)
	b.Count:SetText("")
	local start, duration = C.GetSpellCooldown(id)
	local left = coolingLeft(start, duration)
	if left then b.Cooldown:SetCooldown(start, duration) else b.Cooldown:Clear() end
	b.Icon:SetDesaturated(left ~= nil)
end


function Buttons.PaintDisenchant(b)
	local e = b.psDisenchant
	if not e then return end
	b.Icon:SetTexture(e.icon or Client.ItemIcon(e.item) or media("icon-use"))
	b.Icon:SetVertexColor(1, 1, 1, 1)
	b.Icon:SetDesaturated(false)
	b.Count:SetText("")
	b.Cooldown:Clear()
end




function Buttons.CheckDisenchant(b)
	local e, DB = b.psDisenchant, QoL.DisenchantBag
	if not (e and DB) or QoL.InLockdown() or DB.Holds(e) then return end
	DB.Invalidate()
	local fresh = DB.Offer((QoL.CurrentStep()))
	b.psDisenchant = fresh
	if b.wantDE then b.wantDE = fresh end
	b:SetAttribute("type", fresh and "macro" or nil)
	b:SetAttribute("macrotext", fresh and DB.Macro(fresh) or nil)
	if fresh and b.psKind == "item" then Buttons.PaintDisenchant(b) end
end



local function rangeUpdate(b, elapsed)
	b.rangeElapsed = (b.rangeElapsed or 0) + elapsed
	if b.rangeElapsed < RANGE_INTERVAL then return end
	b.rangeElapsed = 0
	local id = b.itemID
	if not id then return end
	local inRange = Client.ItemInRange(id)
	if inRange == false then
		if b.tint ~= "far" then
			b.tint = "far"
			color(b.Icon, "danger")
		end
	elseif b.tint ~= "near" then
		b.tint = "near"
		b.Icon:SetVertexColor(1, 1, 1, 1)
	end
	if b.psGlowOn then
		local now = ready(b)
		if now ~= b.psWasReady then
			b.psWasReady = now
			paintGlow(b)
		end
	end
end

local function itemTooltip(b, tip)
	if b.itemID and tip.SetItemByID then tip:SetItemByID(b.itemID) end

	if b.spellID then
		if tip.SetSpellByID then
			tip:SetSpellByID(b.spellID)
		else
			local P = ns.Nav and ns.Nav.prompts
			tip:AddLine(tostring(P and P.SpellName and P.SpellName(b.spellID) or b.spellID), 1, 1, 1)
		end
	end
	local de = not b.itemID and b.psDisenchant
	if de then
		if tip.SetBagItem then tip:SetBagItem(de.bag, de.slot) else tip:AddLine(tostring(de.name), 1, 1, 1) end
		tip:AddLine(L["Click to disenchant it."], 1, 1, 1, true)
	end
	if b.itemID and b.itemID == b.glowID then tip:AddLine(L["You can take the quest this item starts. Click to read it."], 1, 1, 1, true) end
	tip:AddLine(ns.Get("ui.lockHud") and L["Shift-drag to move."] or L["Drag to move."], 0.6, 0.6, 0.6)
end

local function newItemButton(name, kind)
	local b = newButton(name, kind, itemTooltip)
	b:SetScript("OnUpdate", ns.Safe(rangeUpdate))
	return b
end





local GLOW_SCALE = 1.8
local function paintGlow(b)
	local on = b.itemID ~= nil and b.itemID == b.glowID
	local g = b.questGlow
	if not on then
		if g then
			if g.Pulse then g.Pulse:Stop() end
			g:Hide()
		end
		return
	end
	if not g then
		g = b:CreateTexture(nil, "BACKGROUND", nil, -1)
		g:SetPoint("CENTER", b, "CENTER", 0, 0)
		g:SetTexture(media("glow"))
		if g.SetBlendMode then g:SetBlendMode("ADD") end
		if g.CreateAnimationGroup then
			local ag = g:CreateAnimationGroup()
			ag:SetLooping("BOUNCE")
			local a = ag:CreateAnimation("Alpha")
			a:SetFromAlpha(1)
			a:SetToAlpha(0.35)
			a:SetDuration(0.7)
			g.Pulse = ag
		end
		b.questGlow = g
	end

	local glow = Buttons.Size(b.psKind or "item") * GLOW_SCALE
	g:SetSize(glow, glow)
	color(g, "accent")
	g:Show()
	if g.Pulse then
		if ns.Get("ui.reduceMotion") then g.Pulse:Stop() elseif not g.Pulse:IsPlaying() then g.Pulse:Play() end
	end
end





local function applyItem(b, itemID, glowID, spellID, de)
	b.wantID = itemID
	b.wantSpell = not itemID and spellID or nil
	b.wantDE = not itemID and not spellID and de or nil
	b.glowID = glowID
	QoL.Secure("item:" .. b:GetName(), function()
		local id, spell, want = b.wantID, b.wantSpell, b.wantDE
		local P = spell and ns.Nav and ns.Nav.prompts
		local text = want and QoL.DisenchantBag.Macro(want) or nil
		b:SetAttribute("type", id and "item" or spell and "spell" or text and "macro" or nil)
		b:SetAttribute("item", id and ("item:" .. id) or nil)
		b:SetAttribute("spell", spell and (P and P.SpellName and P.SpellName(spell) or spell) or nil)
		b:SetAttribute("macrotext", text)
		b.itemID, b.spellID, b.psDisenchant = id, spell, want
		b.tint = nil
		if id or want then
			paintItem(b)
			b:Show()
		elseif spell then
			paintSpell(b)
			b:Show()
		else
			b:Hide()
		end
		paintGlow(b)

		if b.psKind == "hearth" then
			local prompts = ns.Nav and ns.Nav.prompts
			if prompts and prompts.Refresh then prompts:Refresh() end
		end
	end)
	if b.itemID or b.psDisenchant then paintItem(b) elseif b.spellID then paintSpell(b) end
	paintGlow(b)
end


local function logItem(questID)
	local Q = C_QuestLog
	if not (Q and Q.GetLogIndexForQuestID and GetQuestLogSpecialItemInfo) then return nil end
	local index = Q.GetLogIndexForQuestID(questID)
	if not index then return nil end
	return Client.ItemIDFromLink((GetQuestLogSpecialItemInfo(index)))
end






local function offerable(questID, id)
	if not (id and Client.ItemCount(id) > 0 and Client.ItemSpell(id)) then return false end
	local QDB = ns.QuestDB
	if questID and QDB and QDB.IsLoaded and QDB.IsLoaded() and QDB.Asks and QDB.Asks(questID, id) then return false end
	return true
end


local openQuests, openCount = {}, 0







local function bagQuestItem()
	local QDB = ns.QuestDB
	if openCount == 0 or not (QDB and QDB.IsLoaded and QDB.IsLoaded() and QDB.HandsOver) then return nil end
	for bag = 0, Client.NumBags() do
		for slot = 1, Client.NumSlots(bag) do
			local info = Client.SlotInfo(bag, slot)
			local id = info and info.itemID
			if id and Client.ItemSpell(id) then
				for i = 1, openCount do
					if QDB.HandsOver(openQuests[i], id) and offerable(openQuests[i], id) then return id end
				end
			end
		end
	end
	return nil
end




function Buttons.ChooseQuestItem(view, raw)
	if not view then view, raw = QoL.CurrentStep() end
	if not view then return nil end
	local goals = view.goals or {}
	for g = 1, #goals do
		local gv = goals[g]
		if gv.t == "use" and QoL.Open(gv) then
			local item = gv.item or (raw and raw[g] and raw[g].item)
			if item and Client.ItemCount(item) > 0 then return item end
		end
	end
	openCount = 0
	for g = 1, #goals do
		local gv = goals[g]
		if gv.quest and QoL.Open(gv) and gv.t ~= "accept" then
			openCount = openCount + 1
			openQuests[openCount] = gv.quest
			local item = logItem(gv.quest)
			if offerable(gv.quest, item) then return item end
		end
	end
	local bag = bagQuestItem()
	if bag then return bag end
	local E = ns.Engine
	local here = E and E.GetWhileHere and E.GetWhileHere()
	if not (here and here.quest) then return nil end
	local rg = E.AlongGoal and E.AlongGoal(here.step, here.index)
	local item = here.t == "use" and (here.item or (rg and rg.item)) or nil
	if item and Client.ItemCount(item) > 0 then return item end
	item = logItem(here.quest)
	if offerable(here.quest, item) then return item end
	return nil
end





local function onTaxi()
	return ns.Compat.IsOnTaxi()
end


local function canHearth()
	return Client.ItemCount(Client.HEARTHSTONE) > 0 and not onTaxi()
end

function Buttons.WantsHearth(view)
	if not view then view = QoL.CurrentStep() end
	if not view then return false end
	local goals = view.goals or {}
	for g = 1, #goals do
		if goals[g].t == "hearth" and QoL.Open(goals[g]) then return canHearth() end
	end
	return false
end




function Buttons.TeleportReady(spell)
	local X = ns.Transit
	if not (X and X.Teleports) then return false end
	for _, t in ipairs(X.Teleports()) do
		if t.spell == spell then return true end
	end
	return false
end






function Buttons.RouteCast()
	if onTaxi() then return nil end
	local Nav = ns.Nav
	local legs, ci
	if Nav and Nav.GetRoute then legs, ci = Nav.GetRoute() end
	local leg = type(legs) == "table" and ci and legs[ci] or nil
	if type(leg) ~= "table" then return nil end
	local kind, id, left
	if leg.kind == "teleport" and leg.spell then
		if not Buttons.TeleportReady(leg.spell) then return nil end
		kind, id, left = "spell", leg.spell, coolingLeft(ns.Compat.GetSpellCooldown(leg.spell))
	elseif leg.kind == "hearth" then
		if Client.ItemCount(Client.HEARTHSTONE) < 1 then return nil end
		kind, id, left = "item", Client.HEARTHSTONE, coolingLeft(Client.ItemCooldown(Client.HEARTHSTONE))
	else
		return nil
	end
	return kind, id, left == nil, left
end







local NPC_VERBS = { accept = true, turnin = true, talk = true, train = true, vendor = true, buy = true, auction = true, sethome = true, getfp = true, learn = true }



local VERB_ICON = {
	kill = "icon-kill", collect = "icon-collect", use = "icon-use", accept = "icon-accept", turnin = "icon-turnin", talk = "icon-talk",
	train = "icon-train", vendor = "icon-vendor", buy = "icon-buy", auction = "icon-buy", sethome = "icon-sethome", getfp = "icon-getfp", learn = "icon-learn",
}



local names, nameVerb, nameNpc, nameSpecial, nameSeen = {}, {}, {}, {}, {}


local goalNames, goalIds, goalMarks, goalVerb, goalStep, goalIndex, goalPos, goalCount = {}, {}, {}, {}, {}, {}, {}, 0








function Buttons.MacroSafeName(n)
	return type(n) == "string" and n ~= "" and not n:find("%c")
end






local function newGoal(verb, s, g)
	TL.progress, TL.item = nil, nil
	goalCount = goalCount + 1
	goalNames[goalCount] = wipe(goalNames[goalCount] or {})
	goalIds[goalCount] = wipe(goalIds[goalCount] or {})
	goalMarks[goalCount] = wipe(goalMarks[goalCount] or {})
	goalVerb[goalCount], goalStep[goalCount], goalIndex[goalCount], goalPos[goalCount] = verb, s, g, 1
end

local function addName(n, id, special, chance)
	if not Buttons.MacroSafeName(n) then return end
	local list = goalNames[goalCount]
	local k = #list + 1
	list[k] = n
	goalIds[goalCount][k] = id or false
	goalMarks[goalCount][k] = special and true or false
	if not TL.keep then return end
	local info = TL.info[n]
	if not info then
		TL.info[n] = { npc = id, item = TL.item, chance = chance, progress = TL.progress }
		return
	end


	if not info.npc then info.npc = id end
	if not info.progress then info.progress = TL.progress end
	if not info.item and TL.item then info.item, info.chance = TL.item, chance
	elseif not info.chance and info.item == TL.item then info.chance = chance end
end



local function rankedSource(rg, id)
	return id ~= nil and (tonumber(rg.fromRank) or 0) > 0 and rg.fromId == id
end



local function addDroppers(list, rg, meta)
	if type(list) ~= "table" then return end
	for i = 1, #list do
		local e = list[i]
		if type(e) == "table" then
			addName(e.name, e.id, rankedSource(rg, e.id), e.chance)
		else
			local m = type(meta) == "table" and meta[i] or nil
			addName(e, m and m.id, rankedSource(rg, m and m.id), m and m.chance)
		end
	end
end


local function addSource(e, rg)
	if type(e) ~= "table" then return end
	local N = ns.Names
	addName((N and N.Npc(e.npc)) or e.npcName, e.npc, rankedSource(rg, e.npc))
end




local spotAt = {}
local function spotSources(rg)
	local packed = type(rg) == "table" and rg.fromNpcsAt
	if type(packed) ~= "string" then return nil end
	local E = ns.Engine
	local at = E and E.SpotIndexOf and E.SpotIndexOf(rg)
	if not at then return nil end
	local k = 0
	for group in (packed .. ";"):gmatch("([^;]*);") do
		k = k + 1
		if k == at then
			wipe(spotAt)
			for n in group:gmatch("%d+") do spotAt[#spotAt + 1] = tonumber(n) end
			return spotAt[1] and spotAt or nil
		end
	end
	return nil
end



local function mobGoal(gv, rg)
	return gv.t == "kill" or gv.t == "collect" or (gv.t == "use" and type((rg or gv).fromNpcs) == "table")
end




local function arrowFirst(from)
	local E = ns.Engine
	local wp = E and E.GetWaypoint and E.GetWaypoint()
	if type(wp) ~= "table" or wp.goalIndex == nil then return end
	for i = from + 1, goalCount do
		if goalStep[i] == wp.stepIndex and goalIndex[i] == wp.goalIndex then
			local n, ids, marks, verb, s, g = goalNames[i], goalIds[i], goalMarks[i], goalVerb[i], goalStep[i], goalIndex[i]
			for j = i, from + 1, -1 do
				goalNames[j], goalIds[j], goalMarks[j] = goalNames[j - 1], goalIds[j - 1], goalMarks[j - 1]
				goalVerb[j], goalStep[j], goalIndex[j] = goalVerb[j - 1], goalStep[j - 1], goalIndex[j - 1]
			end
			goalNames[from], goalIds[from], goalMarks[from], goalVerb[from], goalStep[from], goalIndex[from] = n, ids, marks, verb, s, g
			return
		end
	end
end



local function addGoalNames(gv, rg, qdb)
	local N = ns.Names
	local src = rg.fromNpcs or gv.fromNpcs
	local p = gv.progress
	TL.progress = type(p) == "table" and (p.kind == "count" or p.kind == "shared") and p or nil
	if gv.t == "kill" then


		local id = rg.npc or gv.npc
		local group = rg.group or gv.party

		if id or not rg.logLine then
			addName((N and N.Npc(id)) or rg.target or gv.subject, id, type(group) == "table" and group.kind == "elite")
		end

		for i = 1, type(src) == "table" and #src or 0 do addSource(src[i], rg) end
		return
	end
	if gv.t == "use" then


		for i = 1, type(src) == "table" and #src or 0 do addSource(src[i], rg) end
		return
	end

	TL.item = (N and N.Item and N.Item(gv.item or rg.item)) or gv.itemName or rg.itemName











	local npc = gv.npc or rg.npc
	if npc then addName((N and N.Npc(npc)) or gv.npcName or rg.npcName, npc, rankedSource(rg, npc)) end




	local here = type(src) == "table" and spotSources(rg)
	if here then
		local before = #goalNames[goalCount]
		for i = 1, #here do addSource(src[here[i]], rg) end
		if #goalNames[goalCount] > before then return end
	end
	for i = 1, type(src) == "table" and #src or 0 do addSource(src[i], rg) end
	local way = rg.gather or gv.gather
	if qdb and not (type(way) == "table" and way.skill) then
		if gv.quest and rg.oi and qdb.GetObjectiveMobs then
			local mobs, meta = qdb.GetObjectiveMobs(gv.quest, rg.oi)
			addDroppers(mobs, rg, meta)
		elseif (gv.item or rg.item) and qdb.GetItemDroppers then
			addDroppers(qdb.GetItemDroppers(gv.item or rg.item), rg)
		end
	end
end

local function loadedQuestDB()
	local QDB = ns.QuestDB
	return QDB and QDB.IsLoaded and QDB.IsLoaded() and QDB or nil
end




local function interleave(from, out, verbs, ids, marks, seen)
	local more = true
	while more and #out < TL.cap do
		more = false
		for i = from, goalCount do
			local list, p = goalNames[i], goalPos[i]
			while list[p] and seen[list[p]] do p = p + 1 end
			if list[p] and #out < TL.cap then
				seen[list[p]] = true
				local k = #out + 1
				out[k], verbs[k], ids[k], marks[k] = list[p], goalVerb[i], goalIds[i][p] or nil, goalMarks[i][p]
				p = p + 1
				more = true
			end
			goalPos[i] = p
		end
	end
end





local function addHereGoals(qdb, skip)
	local E = ns.Engine
	if not (E and E.GetWhileHereList and E.AlongGoal) then return end
	for _, v in ipairs(E.GetWhileHereList()) do
		if v ~= skip and (v.t == "kill" or v.t == "collect") and QoL.Open(v) then
			newGoal(v.t, v.step, v.index)
			addGoalNames(v, E.AlongGoal(v.step, v.index) or v, qdb)
		end
	end
end



local function hereAimed()
	local E = ns.Engine
	if not (E and E.GetWhileHereList and E.GetWaypoint) then return nil end
	local wp = E.GetWaypoint()
	if type(wp) ~= "table" or wp.goalIndex == nil then return nil end
	for _, v in ipairs(E.GetWhileHereList()) do
		if v.step == wp.stepIndex and v.index == wp.goalIndex then
			return (v.t == "kill" or v.t == "collect" or NPC_VERBS[v.t]) and QoL.Open(v) and v or nil
		end
	end
	return nil
end



local npcPts, npcPtN = {}, 0
local function npcSpots(goals, raws, own)
	npcPtN = 0
	local C = ns.Compat
	for g = 1, own do
		local gv = goals[g]
		local rg = raws and raws[g] or gv
		if QoL.Open(gv) and NPC_VERBS[gv.t] then
			local p = gv.map and gv or rg
			local c, wx, wy = C.MapToWorld(p.map, p.x, p.y, p.f)
			if c then
				npcPtN = npcPtN + 1
				local pt = npcPts[npcPtN] or {}
				npcPts[npcPtN] = pt
				pt[1], pt[2], pt[3] = c, wx, wy
			end
		end
	end
end




local function npcsFar()
	if npcPtN == 0 then return false end
	local pc, px, py = ns.Compat.GetPlayerWorldPosition()
	if not pc then return false end
	local r = tonumber(ns.Get("behavior.whileHereRadius")) or 180
	for i = 1, npcPtN do
		local pt = npcPts[i]
		if pt[1] == pc and (pt[2] - px) ^ 2 + (pt[3] - py) ^ 2 <= r * r then return false end
	end
	return true
end





local farWatch = nil


local function reverse(i, j, ...)
	for l = 1, select("#", ...) do
		local t = select(l, ...)
		local a, b = i, j
		while a < b do
			t[a], t[b] = t[b], t[a]
			a, b = a + 1, b - 1
		end
	end
end



local function moveBehind(first, k, n, ...)
	if first > k or k >= n then return end
	reverse(first, k, ...)
	reverse(k + 1, n, ...)
	reverse(first, n, ...)
end


function Buttons.TargetInfo(name)
	return TL.info[name]
end























function Buttons.TargetNames(view, raw, npcs, here, cap, info)
	TL.cap = math.max(1, math.min(TL.MAX, math.floor(tonumber(cap) or MAX_NAMES)))
	TL.keep = info and true or false
	wipe(names)
	wipe(nameVerb)
	wipe(nameNpc)
	wipe(nameSpecial)
	wipe(nameSeen)
	if TL.keep then wipe(TL.info) end
	goalCount = 0
	if not view then view, raw = QoL.CurrentStep() end
	if not view then
		TL.keep = false
		return names, nameVerb, nameNpc, nameSpecial
	end
	local qdb = loadedQuestDB()
	local E = ns.Engine
	local stepIndex = view.index or (E and E.GetStepIndex and E.GetStepIndex())


	local goals, raws = view.goals or {}, raw
	local own = #goals
	if E and E.GetAlong and E.AlongGoal then
		local all, allRaw = {}, {}
		for g = 1, #goals do all[g], allRaw[g] = goals[g], raw and raw[g] or goals[g] end
		for _, s in ipairs(E.GetAlong()) do
			for _, gv in ipairs(s.goals) do
				all[#all + 1] = gv
				allRaw[#all] = E.AlongGoal(gv.step, gv.index) or gv
			end
		end
		goals, raws = all, allRaw
	end
	local named = false

	local aimed = here and E and E.AlongGoal and hereAimed()
	local aimedNpc = aimed and NPC_VERBS[aimed.t]
	if aimed then
		local ra = E.AlongGoal(aimed.step, aimed.index) or aimed
		newGoal(aimed.t, aimed.step, aimed.index)
		if aimedNpc then
			local N, id = ns.Names, aimed.npc or ra.npc
			addName((id and N and N.Npc(id)) or aimed.npcName or ra.npcName, id)
		else
			addGoalNames(aimed, ra, qdb)
			named = #goalNames[goalCount] > 0
		end
	end


	for g = 1, own do
		local gv = goals[g]
		local rg = raws and raws[g] or gv
		if QoL.Open(gv) and mobGoal(gv, rg) then
			newGoal(gv.t, stepIndex, g)
			addGoalNames(gv, rg, qdb)
			named = named or #goalNames[goalCount] > 0
		end
	end



	local npcNamed = false
	if npcs and not named then

		if aimedNpc then goalCount = 1 else goalCount, aimed = 0, nil end
		local N = ns.Names
		for g = 1, own do
			local gv = goals[g]
			local rg = raws and raws[g] or gv
			if QoL.Open(gv) and NPC_VERBS[gv.t] then
				newGoal(gv.t, stepIndex, g)
				local id = gv.npc or rg.npc
				addName((id and N and N.Npc(id)) or gv.npcName or rg.npcName, id)
				npcNamed = npcNamed or #goalNames[goalCount] > 0
			end
		end
	end


	local first, npcEnd = 1, 0
	if npcNamed then
		arrowFirst(1)
		interleave(1, names, nameVerb, nameNpc, nameSpecial, nameSeen)
		first, npcEnd = goalCount + 1, #names
	end
	for g = own + 1, #goals do
		local gv = goals[g]
		local rg = raws and raws[g] or gv
		if QoL.Open(gv) and mobGoal(gv, rg) then
			newGoal(gv.t, gv.step, gv.index)
			addGoalNames(gv, rg, qdb)
		end
	end
	arrowFirst(first)
	interleave(first, names, nameVerb, nameNpc, nameSpecial, nameSeen)
	if here then
		first = goalCount + 1
		addHereGoals(qdb, aimed)
		arrowFirst(first)
		interleave(first, names, nameVerb, nameNpc, nameSpecial, nameSeen)
	end


	if npcNamed and #names > npcEnd then
		npcSpots(goals, raws, own)
		farWatch = npcsFar()
		local firstStepNpc = aimedNpc and goalNames[1][1] and 2 or 1
		if farWatch then moveBehind(firstStepNpc, npcEnd, #names, names, nameVerb, nameNpc, nameSpecial) end
	end
	TL.keep = false
	return names, nameVerb, nameNpc, nameSpecial
end



local hereNames, hereVerb, hereNpc, hereSpecial, hereSeen = {}, {}, {}, {}, {}
function Buttons.HereNames()
	wipe(hereNames)
	wipe(hereVerb)
	wipe(hereNpc)
	wipe(hereSpecial)
	wipe(hereSeen)
	TL.keep, TL.cap = false, MAX_NAMES
	goalCount = 0
	addHereGoals(loadedQuestDB())
	arrowFirst(1)
	interleave(1, hereNames, hereVerb, hereNpc, hereSpecial, hereSeen)
	return hereNames, hereVerb, hereNpc, hereSpecial
end





local MARK_UNIT = { mob = "[@target,harm,nodead]", npc = "[@target,exists,nodead,nocombat][@target,noharm,nodead]" }
local MARK_KEY = { mob = "qol.markMob", npc = "qol.markNpc" }
local MARK_DEFAULT = { mob = 8, npc = 1 }
local OTHER = { mob = "npc", npc = "mob" }


local presses = 0


local function markSetting(kind)
	local v = ns.Get(MARK_KEY[kind])
	if v == "cycle" then return v end
	v = tonumber(v)
	return v and v >= 1 and v <= 8 and v == math.floor(v) and v or MARK_DEFAULT[kind]
end



local function flag(fn, ...)
	if not fn then return false end
	local v = fn(...)
	if ns.Compat.IsSecret(v) then return nil end
	return v and true or false
end






function Buttons.MarkRight()
	local raid = flag(IsInRaid)
	local group = raid or flag(IsInGroup)
	if raid == false and group == false then return "set" end
	if flag(UnitIsGroupLeader, "player") then return "set" end
	if raid == false then return "free" end
	return flag(UnitIsGroupAssistant, "player") and "set" or nil
end










local function markLine(kind, unit)
	if not kind or not QoL.On("markTarget") then return nil end
	local right = Buttons.MarkRight()
	if not right then return nil end
	local icon = markSetting(kind)
	if icon ~= "cycle" then return "/tm " .. unit .. (right == "set" and " !" or " ~") .. icon end
	local other, icons = markSetting(OTHER[kind]), {}
	for i = 1, 8 do
		if i ~= other then icons[#icons + 1] = i end
	end
	return "/tm " .. unit .. " ~" .. icons[presses % #icons + 1]
end
function Buttons.MarkLine(kind) return markLine(kind, MARK_UNIT[kind]) end







function Buttons.MixedMarkLines()
	local mob = Buttons.MarkLine("mob")
	return mob and (mob .. "\n" .. markLine("npc", "[@target,noharm,nodead]"))
end


local function nextMark(kind)
	if not kind or not QoL.On("markTarget") or markSetting(kind) ~= "cycle" or not Buttons.MarkRight() then return false end
	presses = presses + 1
	return true
end








function Buttons.PingLine()
	local cmd = SLASH_PING1
	if type(cmd) ~= "string" or not cmd:find("^/[^%s%c]+$") then return nil end
	return cmd .. " [@target]"
end






function Buttons.QuestPingLine()
	if not QoL.On("pingTarget") or not Buttons.MarkRight() then return nil end
	return Buttons.PingLine()
end






function Buttons.SetMacros(b, text, pingText)
	b:SetAttribute("type", text and "macro" or nil)
	b:SetAttribute("macrotext", text)
	b:SetAttribute("type2", pingText and "macro" or nil)
	b:SetAttribute("macrotext2", pingText)
end

















function Buttons.TargetMacro(list, preferred, mark, ping, keep)
	local n = #list
	if n == 0 then return nil end
	local order = {}
	for k = 0, n - 1 do
		local name = list[(preferred - 1 + k) % n + 1]
		if Buttons.MacroSafeName(name) then order[#order + 1] = name end
	end
	local count = #order
	if count == 0 then return nil end
	local tail = (ping and ("\n" .. ping) or "") .. (mark and ("\n" .. mark) or "")
	local text
	repeat
		local lines = {}
		if not keep then lines[1] = "/cleartarget [nocombat][dead]" end
		for k = 1, count do
			lines[#lines + 1] = (k == 1 and "/targetexact " or "/targetexact [noexists] ") .. order[k]
			lines[#lines + 1] = "/cleartarget [dead]"
		end
		text = concat(lines, "\n") .. tail
		count = count - 1
	until #text <= MACRO_LIMIT or count == 0
	return text
end









function Buttons.MarkedMacro(list, first, kindOf, ping, keep)
	local kind = kindOf(first)
	local mark = Buttons.MarkLine(kind)
	local text = Buttons.TargetMacro(list, first, mark, ping, keep)
	if not (text and mark) then return text, kind, false end
	local held = select(2, text:gsub("/targetexact", ""))
	for k = 2, held do
		if kindOf((first - 2 + k) % #list + 1) ~= kind then
			return Buttons.TargetMacro(list, first, Buttons.MixedMarkLines(), ping, keep), kind, true
		end
	end
	return text, kind, false
end





function Buttons.RareCardMacro(name)
	if not Buttons.MacroSafeName(name) then return nil end
	local text = Buttons.TargetMacro({ name }, 1, Buttons.MarkLine("mob"), Buttons.PingLine())
	if not text or #text > MACRO_LIMIT then return nil end
	return text
end






local target = { list = {}, verbs = {}, ids = {}, marks = {}, sig = nil, namesSig = "", cycle = 1, info = {}, foldFirst = nil }



local function targetKind(i)
	return NPC_VERBS[target.verbs[i or target.cycle]] and "npc" or "mob"
end


local function simple() return QoL.On("targetSimple") end






function Buttons.AcquiredIndex(b)
	local name = ns.Compat.Readable(UnitName and UnitName("target"))
	if name then
		for i = 1, b.aList and #b.aList or 0 do
			if b.aList[i] == name then return i end
		end
	end
	return b.aCycle or 1
end








function Buttons.CycleIndex(list)
	if not (list and UnitExists and UnitExists("target")) or (UnitIsDead and UnitIsDead("target")) then return nil end
	local name = ns.Compat.Readable(UnitName and UnitName("target"))
	if not name then return nil end
	for i = 1, #list do
		if list[i] == name then return i end
	end
	return nil
end






function Buttons.SetPress(b, list, kindOf, text, pingText)
	if not text then
		b.press = nil
		return
	end
	local p = b.press or {}
	p.list, p.kindOf, p.text, p.ping = list, kindOf, text, pingText or nil
	b.press = p
end























function Buttons.WireCycle(b, attr)
	attr = attr or "macrotext"
	b:HookScript("PreClick", function(self, mouse)
		local p = self.press
		if not p or QoL.InLockdown() then return end
		local right = mouse == "RightButton"
		if right and not p.ping then return end
		local i = Buttons.CycleIndex(p.list)
		if not i then return end
		local text, kind, mixed
		local ping = (right and Buttons.PingLine()) or (not right and p.ping and Buttons.QuestPingLine()) or nil
		if type(p.kindOf) == "string" then
			kind, mixed = p.kindOf, false
			text = Buttons.TargetMacro(p.list, i, Buttons.MarkLine(kind), ping, true)
		else
			text, kind, mixed = Buttons.MarkedMacro(p.list, i, p.kindOf, ping, true)
		end
		if not text or #text > MACRO_LIMIT then return end
		self:SetAttribute(right and "macrotext2" or attr, text)
		self.pressed, self.pressedKind, self.pressedMixed = true, kind, mixed
	end)
	b:HookScript("PostClick", function(self)
		local p = self.press
		if not self.pressed or QoL.InLockdown() then return end
		self.pressed, self.pressedKind, self.pressedMixed = nil, nil, nil
		self:SetAttribute(attr, p and p.text)
		if p and p.ping then self:SetAttribute("macrotext2", p.ping) end
	end)
end






local seenSpecial, portraits, portraitOrder = {}, {}, {}
local ELITE_CLASS = { elite = true, rareelite = true, rare = true, worldboss = true }

local function codexSpecial(id)
	local C = ns.Codex
	if not (id and C and C.IsLoaded and C.IsLoaded() and C.Npc) then return false end
	local n = C.Npc(id)
	return n ~= nil and (n.elite or n.rare or n.boss) and true or false
end






function Buttons.TargetLook(verb, name, id, special)
	if NPC_VERBS[verb] then return VERB_ICON[verb], "success", true end
	if special or (name and seenSpecial[name]) or codexSpecial(id) then return "icon-elite", "quest", true end
	return VERB_ICON[verb] or "icon-kill", "danger", false
end


function Buttons.Portrait(name)
	return name and portraits[name] or nil
end

local function portraitFor(b, name)
	local tex = portraits[name]
	if tex then return tex end
	if #portraitOrder >= PORTRAIT_CAP then
		local old = table.remove(portraitOrder, 1)
		tex = portraits[old]
		portraits[old] = nil
	else
		tex = b:CreateTexture(nil, "ARTWORK", nil, 1)
	end
	tex:Hide()
	portraits[name] = tex
	portraitOrder[#portraitOrder + 1] = name
	return tex
end






function paintTarget(b)
	local list, cycle = b.aList, b.aCycle or 1
	local n = list and #list or 0
	local name = list and list[cycle]

	b.Label:SetText((simple() or not b.psLive) and name or "")
	if b.psLive then
		for _, tex in pairs(portraits) do tex:Hide() end
	end
	local shown = 0
	if not (name and QoL.On("targetPlate")) then
		b.Icon:SetTexture(media("qol-target"))
		color(b.Icon, "danger")
		b.Icon:Show()
		b.Badge:Hide()
		font(b.Label, "small")
		color(b.Label, "textDim")
		outlineLabel(b, false)
	else
		local glyph, tone, face = Buttons.TargetLook(b.aVerbs[cycle], name, b.aIds[cycle], b.aMarks[cycle])
		local tex = face and b.psLive and portraits[name]
		if tex then
			tex:ClearAllPoints()
			tex:SetAllPoints(b.Icon)
			tex:Show()
			b.Icon:Hide()
			b.Badge:SetTexture(media(glyph))
			color(b.Badge, tone)
			b.Badge:Show()
		else
			b.Icon:SetTexture(media(glyph))
			color(b.Icon, tone)
			b.Icon:Show()
			b.Badge:Hide()
		end

		font(b.Label, "label")
		color(b.Label, tone)
		outlineLabel(b, true)
		for k = 1, math.min(n - 1, #b.Minis) do
			local j = (cycle - 1 + k) % n + 1
			local m = b.Minis[k]
			local g2, t2, face2 = Buttons.TargetLook(b.aVerbs[j], list[j], b.aIds[j], b.aMarks[j])
			local tex2 = face2 and b.psLive and portraits[list[j]]
			m:SetTexture(media(g2))
			color(m, t2)
			if tex2 then
				tex2:ClearAllPoints()
				tex2:SetAllPoints(m)
				tex2:Show()
				m:Hide()
			else
				m:Show()
			end
			shown = k
		end
	end
	for k = shown + 1, #b.Minis do b.Minis[k]:Hide() end
	b.miniCount = shown
	placeLabel(b)
end




local applyTarget



do

	local function folded() return QoL.State().targetFolded and true or false end


	local paintText, paintCounts







	local function rowNote(info, withChance)
		if not (info and info.item) then return nil end
		local c = withChance and info.chance
		if type(c) ~= "number" or c <= 0 then return info.item end
		local pct = c >= 10 and string.format("%d%%", math.floor(c + 0.5)) or (string.format("%.1f", c):gsub("%.0$", "") .. "%")
		return L["%s · %s"]:format(info.item, pct)
	end








	local function paintTones(r)
		local look = r.looks and r.applied and r.looks[r.applied]
		local tone = look and select(2, Buttons.TargetLook(look[1], r.applied, look[2], look[3])) or "danger"
		color(r.Name, tone)
		color(r.Note, "textDim")
		color(r.Mark, (r.closeUnit or r.psNear) and "success" or (tone == "success" and "textDim" or "danger"))
		local p = r.info and r.info.progress
		local cur, max = p and tonumber(p.cur), p and tonumber(p.max)
		local done = cur and max and max > 0 and cur >= max or false
		color(r.Count, done and "success" or "text")





		local tile = r.psStyle and r.psStyle.tile or false
		local near = (r.closeUnit or r.psNear) and true or false
		r.Bar:SetShown(tile)
		r.Badge:SetShown(tile and (r.Count:GetText() or "") ~= "")
		if tile then
			color(r.Bar, done and "textDim" or near and "success" or tone)
			color(r.Count, "text")
			local named = near and not done and QoL.On("targetCloseName") and r.applied ~= nil
			r.Name:SetShown(named)
			r.NameBg:SetShown(named)
		else
			r.Name:Show()
			r.NameBg:Hide()
		end


		local grey = tile and done
		if grey then color(r.Mark, "textDim") end


		local st = r.psStyle
		r.Mark:SetShown(not ((st and st.noFace) or r.face == "icon"))
		if r.face == "icon" then
			local look2 = r.looks and r.applied and r.looks[r.applied]
			local _, t2 = Buttons.TargetLook(look2 and look2[1], r.applied, look2 and look2[2], look2 and look2[3])
			color(r.Face, near and not grey and "success" or t2)
		end
		r.Mark:SetAlpha(grey and 0.45 or 1)
		if r.Face.SetDesaturated then r.Face:SetDesaturated(grey) end
		r.Face:SetAlpha(grey and 0.45 or 1)
		if r.Flat.SetDesaturated then r.Flat:SetDesaturated(grey) end
		r.Flat:SetAlpha(grey and 0.45 or 1)
		r.Dim:SetShown(grey)


		if grey and r.Near:IsShown() then
			r.Near:Hide()
			if r.psPulse then r.psPulse:Stop() end
			r.Flash:Hide()
		elseif near and not grey and not r.Near:IsShown() then
			r.Near:Show()
		end
		if grey ~= (r.psGrey or false) then
			r.psGrey = grey
			paintBorder(r, r.psHover)
		end

		if type(r.Model) == "table" then r.Model:SetAlpha(grey and 0.45 or 1) end
	end





	local FACE_UNITS = { "target" }
	for i = 1, 40 do FACE_UNITS[#FACE_UNITS + 1] = "nameplate" .. i end
	local closeByName = {}




	local function closeUnits()
		wipe(closeByName)

		if not (UnitExists and UnitIsDead and UnitIsPlayer and UnitName) then return closeByName end
		local secret = ns.Compat.IsSecret
		for _, unit in ipairs(FACE_UNITS) do
			local exists = UnitExists(unit)
			if not secret(exists) and exists then
				local dead, player, name = UnitIsDead(unit), UnitIsPlayer(unit), UnitName(unit)
				if not (secret(dead) or secret(player) or secret(name)) and not dead and not player
					and name and not closeByName[name] then
					closeByName[name] = unit
				end
			end
		end
		return closeByName
	end



	local function setNear(r, near, flash)
		if near and not TL.tileDone(r) then
			r.Near:Show()
			if flash and r.psPulse and not ns.Get("ui.reduceMotion") then
				r.Flash:Show()
				r.psPulse:Stop()
				r.psPulse:Play()
			end
		else
			r.Near:Hide()
			if r.psPulse then r.psPulse:Stop() end
			r.Flash:Hide()
		end
		paintBorder(r, r.psHover)
	end





	local MODEL_WAIT, waiting = 30, {}





	local function paintModel(r, m, close)
		if m.drawn == r.npc and m:IsShown() then return true end
		m.drawn = nil
		m:Hide()
		local now = GetTime and GetTime() or 0
		local first = waiting[r.npc]
		if first and not close and now - first > MODEL_WAIT then return nil end
		if ns.Compat.CreatureCached(r.npc) == false then
			waiting[r.npc] = first or now
			return false
		end
		waiting[r.npc] = nil
		m:Show()
		m.drawn = r.npc
		m:SetCreature(r.npc)
		if m.SetPortraitZoom then m:SetPortraitZoom(1) end
		return true
	end

	local characterModel, characterLeft, characterBottom, characterRight, characterTop
	local function screenRect(region, owner)
		local left, bottom, width, height = region:GetRect()
		if not (left and bottom and width and height and width > 0 and height > 0) then return end
		local scale = owner:GetEffectiveScale() or 1
		return left * scale, bottom * scale, (left + width) * scale, (bottom + height) * scale
	end
	local function characterRect()
		if characterModel and characterModel:IsVisible() and TL.rows[1]:IsVisible() then
			return screenRect(characterModel, characterModel)
		end
	end
	local function overlapsCharacter(r)
		if not characterLeft then return false end
		local left, bottom, right, top = screenRect(r.Face, r)
		return left and right > characterLeft and left < characterRight and top > characterBottom and bottom < characterTop
	end


	local function paintRowFace(r, units)
		local unit = units[r.applied]
		local m = r.Model

		r.closeUnit = unit


		paintTones(r)
		local near = unit ~= nil
		if near ~= (r.near == true) then
			r.near = near
			setNear(r, near, true)
		end


		local st = r.psStyle or TL.STYLES.full
		local flat = ns.Get("qol.targetPortraits") == "flat"



		if flat and unit and SetPortraitTexture and r.flatOf ~= r.applied then
			SetPortraitTexture(r.Flat, unit, true)
			r.flatOf = r.applied
		elseif r.flatOf ~= r.applied then
			r.flatOf = nil
		end
		local learned = flat and not st.noFace and r.flatOf ~= nil
		r.Flat:SetShown(learned)
		local drawn


		if r.npc and m.SetCreature and not (st.noFace or flat or overlapsCharacter(r)) then
			drawn = paintModel(r, m, near)
		else
			m:Hide()
			m.drawn = nil
		end
		if st.noFace then
			r.face = nil
			r.Face:SetTexture(nil)
		elseif flat then

			r.Face:SetTexture(nil)
			if learned then
				r.face = "flat"
			else
				local look = r.looks and r.applied and r.looks[r.applied]
				local glyph = Buttons.TargetLook(look and look[1], r.applied, look and look[2], look and look[3])
				r.face = "icon"
				r.Face:SetTexture(media(glyph))
			end
		elseif drawn then
			r.face = "model"
			r.Face:SetTexture(nil)
		elseif unit and SetPortraitTexture then

			r.face = unit
			SetPortraitTexture(r.Face, unit, true)
			r.Face:SetVertexColor(1, 1, 1, 1)
		else
			r.face = nil
			r.Face:SetTexture(nil)
		end

		paintTones(r)
		return drawn == false
	end





	local refold = QoL.Coalesce(function() if Buttons.target then applyTarget(Buttons.target) end end)

	local function paintFaces()
		if not (TL.rows[1] and TL.rows[1].applied) then return end
		characterLeft, characterBottom, characterRight, characterTop = characterRect()
		local units = closeUnits()


		local r1 = TL.rows[1]
		if r1.names then
			local close
			for k = 1, #r1.all do
				if units[r1.all[k]] then
					close = r1.all[k]
					break
				end
			end
			if close then
				if r1.names[1] ~= close and target.foldFirst ~= close then
					target.foldFirst = close
					refold()
				end
			elseif target.foldFirst then

				target.foldFirst = nil
				refold()
			end
			local pick = r1.names[1]
			for k = 1, #r1.names do
				if units[r1.names[k]] then
					pick = r1.names[k]
					break
				end
			end
			if pick ~= r1.applied then
				r1.applied, r1.info = pick, r1.infos[pick]
				paintText(r1)
				paintCounts()
			end
		end
		local wait = false
		for i = 1, #TL.rows do
			if TL.rows[i].applied and paintRowFace(TL.rows[i], units) then wait = true end
		end

		if wait and not TL.faceRetry then
			TL.faceRetry = true
			ns.After(1, function()
				TL.faceRetry = nil
				paintFaces()
			end)
		end
	end
	local paintFacesSoon = QoL.Coalesce(paintFaces)
	TL.paintFacesSoon = paintFacesSoon
	local function characterLayoutChanged()
		if not (TL.rows[1] and TL.rows[1]:IsVisible() and ns.Get("qol.targetPortraits") ~= "flat") then return end
		local left, bottom, right, top = characterRect()
		if left ~= characterLeft or bottom ~= characterBottom or right ~= characterRight or top ~= characterTop then
			paintFacesSoon()
		end
	end
	local function watchCharacterModel()
		local m = _G.CharacterModelFrame
		if not (m and m.HookScript) or m == characterModel then return end
		characterModel = m
		m:HookScript("OnShow", characterLayoutChanged)
		m:HookScript("OnHide", characterLayoutChanged)


		m:HookScript("OnUpdate", characterLayoutChanged)
		characterLayoutChanged()
	end
	watchCharacterModel()
	ns.RegisterEvent("ADDON_LOADED", function(_, name)
		if name == "Blizzard_CharacterFrame" then watchCharacterModel() end
	end)
	ns.On("QUEST_BUTTONS_PLACED", function()
		local row = TL.rows[1]
		if row and row:IsVisible() and characterModel and characterModel:IsVisible() then paintFacesSoon() end
	end)
	for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_NAME_UPDATE" }) do
		ns.RegisterEvent(event, paintFacesSoon)
	end




	ns.RegisterEvent("UNIT_HEALTH", function(_, unit)
		unit = ns.Compat.Readable(unit)
		if not unit then return end
		for i = 1, #TL.rows do
			if TL.rows[i].applied and TL.rows[i].closeUnit == unit then
				if UnitIsDead and ns.Compat.Readable(UnitIsDead(unit)) == false then return end
				return paintFacesSoon()
			end
		end
	end)


	local function countText(info)
		local p = info and info.progress
		local cur, max = p and tonumber(p.cur), p and tonumber(p.max)
		if not (cur and max and max > 0) then return nil end
		return cur .. "/" .. max
	end




	paintText = function(r)
		local note = rowNote(r.info)

		local look = r.looks and r.applied and r.looks[r.applied]
		r.npc = (look and look[2]) or (r.info and r.info.npc) or nil
		r.Name:SetText(r.applied or "")
		r.Note:SetText(note or "")
		TL.layout(r)
	end



	local function leftText(info)
		local p = info and info.progress
		local cur, max = p and tonumber(p.cur), p and tonumber(p.max)
		if not (cur and max and max > 1 and cur < max) then return nil end
		return tostring(max - cur)
	end

	local function role(fs, k)
		if fs.psRole ~= k then
			fs.psRole = k
			font(fs, k)
		end
	end





	local function layout(r)
		local st = r.psStyle or TL.STYLES.full
		local face, mark, name, note, count = r.Face, r.Mark, r.Name, r.Note, r.Count
		local noFace = st.noFace or false
		face:SetShown(not noFace)

		if r.psNoFace ~= noFace then
			r.psNoFace = noFace
			if TL.paintFacesSoon and r.psLive then TL.paintFacesSoon() end
		end
		face:SetSize(st.FACE, st.FACE)
		mark:SetSize(st.FACE, st.FACE)
		face:ClearAllPoints()
		mark:ClearAllPoints()
		name:ClearAllPoints()
		count:ClearAllPoints()


		r.Over:SetFrameLevel(r:GetFrameLevel() + 2)
		local host = st.tile and r.Over or r
		if r.Near:GetParent() ~= host then
			r.Near:SetParent(host)
			r.Flash:SetParent(host)
		end
		r.Near:SetDrawLayer(st.tile and "ARTWORK" or "BACKGROUND", st.tile and 5 or 1)
		r.Flash:SetDrawLayer(st.tile and "ARTWORK" or "BACKGROUND", st.tile and 6 or 2)
		if st.tile then
			face:SetPoint("CENTER", r, "CENTER", 0, 0)
			mark:SetPoint("CENTER", r, "CENTER", 0, 0)
			note:Hide()
			role(count, "small")
			count:SetText(r.applied and leftText(r.info) or "")
			count:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -3, 5)


			role(name, "small")
			local back = r.psSide == "left" or r.psSide == "belowLeft"
			if st.across then


				local over = r.psUp and (r.psSide == "below" or r.psSide == "belowLeft")
				local a, b, y = over and "BOTTOM" or "TOP", over and "TOP" or "BOTTOM", over and 6 or -6
				if back then
					name:SetPoint(a .. "RIGHT", r, b .. "RIGHT", 0, y)
				else
					name:SetPoint(a .. "LEFT", r, b .. "LEFT", 0, y)
				end
			elseif back then
				name:SetPoint("RIGHT", r, "LEFT", -8, 0)
			else
				name:SetPoint("LEFT", r, "RIGHT", 8, 0)
			end
		else
			local gap, pad = st.slim and 4 or 6, st.slim and 1 or 2
			face:SetPoint("LEFT", r, "LEFT", pad, 0)
			mark:SetPoint("LEFT", r, "LEFT", pad, 0)
			role(name, st.slim and "small" or "body")
			if noFace then gap = gap + 1 end
			role(count, st.slim and "small" or "number")
			count:SetText(r.applied and countText(r.info) or "")
			count:SetPoint("RIGHT", r, "RIGHT", -gap, 0)
			note:SetShown(not st.slim)
			if noFace then
				name:SetPoint("LEFT", r, "LEFT", gap, 0)
			elseif not st.slim and (note:GetText() or "") ~= "" then
				name:SetPoint("BOTTOMLEFT", face, "RIGHT", gap, 1)
			else
				name:SetPoint("LEFT", face, "RIGHT", gap, 0)
			end
			local counted = (count:GetText() or "") ~= ""
			name:SetPoint("RIGHT", counted and count or r, counted and "LEFT" or "RIGHT", -gap, 0)
			note:SetPoint("RIGHT", counted and count or r, counted and "LEFT" or "RIGHT", -gap, 0)
		end
		r.Badge:ClearAllPoints()
		r.Badge:SetPoint("TOPLEFT", count, "TOPLEFT", -2, 0)
		r.Badge:SetPoint("BOTTOMRIGHT", count, "BOTTOMRIGHT", 1, -1)
		paintTones(r)

		local p = r.applied and r.info and r.info.progress
		r.psLaidStyle, r.psLaidLevel, r.psLaidSide, r.psLaidUp = st, r:GetFrameLevel(), r.psSide, r.psUp
		r.psLaidApplied, r.psLaidCur, r.psLaidMax, r.psLaidNote = r.applied, p and p.cur, p and p.max, note:GetText()
	end
	TL.layout = layout
	local paintCount = layout





	local function laidSame(r)
		local p = r.applied and r.info and r.info.progress
		return r.psLaidStyle == (r.psStyle or TL.STYLES.full) and r.psLaidLevel == r:GetFrameLevel()
			and r.psLaidSide == r.psSide and r.psLaidUp == r.psUp and r.psLaidApplied == r.applied
			and r.psLaidCur == (p and p.cur) and r.psLaidMax == (p and p.max) and r.psLaidNote == r.Note:GetText()
	end

	paintCounts = function()
		for i = 1, #TL.rows do paintCount(TL.rows[i]) end
	end


	function TL.paintCountsChanged()
		for i = 1, #TL.rows do
			local r = TL.rows[i]
			if not laidSame(r) then paintCount(r) end
		end
	end








	local newRow

	local function applyRows()
		local list = simple() and {} or target.list


		target.rowsFolded = folded()



		for i = #TL.rows + 1, math.min(#list, TL.MAX) do TL.rows[i] = newRow(i) end

		local function markKind(k)
			local kind = targetKind(k)
			return kind, Buttons.MarkLine(kind)
		end
		local fold = folded() and #list > 1
		for i = 1, #TL.rows do
			local r, name, text, pingText, kind, mixed = TL.rows[i], list[i], nil, nil, nil, false
			r.names, r.all, r.infos, r.looks = nil, nil, nil, {}
			if fold then



				if i == 1 then
					local first = 1
					for k = 1, #list do
						if list[k] == target.foldFirst then first = k end
					end




					text, kind, mixed = Buttons.MarkedMacro(list, first, targetKind, Buttons.QuestPingLine())
					pingText = Buttons.MarkedMacro(list, first, targetKind, Buttons.PingLine())
					if text and #text > MACRO_LIMIT then text, pingText = nil, nil end
					if pingText and #pingText > MACRO_LIMIT then pingText = text end
					if text then
						local n = select(2, (pingText or text):gsub("/targetexact", ""))
						r.names, r.all, r.infos = {}, {}, {}
						for k = 1, #list do
							r.all[k] = list[k]
							r.infos[list[k]] = target.info[list[k]]
						end
						for k = 1, n do
							local at = (first - 2 + k) % #list + 1
							r.names[k] = list[at]
							r.looks[list[at]] = { target.verbs[at], target.ids[at], target.marks[at] }
						end
						name = r.names[1]
					end
				end
			elseif name then
				local mark
				kind, mark = markKind(i)
				r.looks[name] = { target.verbs[i], target.ids[i], target.marks[i] }
				text = Buttons.TargetMacro({ name }, 1, mark, Buttons.QuestPingLine())
				pingText = Buttons.TargetMacro({ name }, 1, mark, Buttons.PingLine())
				if text and #text > MACRO_LIMIT then text, pingText = nil, nil end
				if pingText and #pingText > MACRO_LIMIT then pingText = text end
			end
			Buttons.SetMacros(r, text, pingText)

			Buttons.SetPress(r, text and (fold and list or { name }), fold and targetKind or kind, text, pingText)
			r.applied = text and name or nil

			r.kind = r.applied and kind or nil
			r.mixed = r.applied and mixed or nil


			r.info = r.applied and target.info[name] or nil
			paintText(r)
			if r.applied then r:Show() else r:Hide() end
		end
		paintCounts()
		paintFaces()


		placeNow()
	end

	local function rowTooltip(r, tip)
		tip:SetText(r.applied or "")
		local info = r.info
		local note = rowNote(info, true)
		local count = countText(info)
		if note and count then note = L["%s · %s"]:format(note, count) end
		if note or count then tip:AddLine(note or count, 1, 1, 1) end
		if r.all and #r.all > 1 then
			tip:AddLine(L["Folded: targets the first of %d names that is close. Left-click the Nolvus mark to show them all."]:format(#r.all), 1, 1, 1, true)
		end
		if Buttons.PingLine() then tip:AddLine(L["Right-click: target and ping for your group."], 1, 1, 1, true) end
		tip:AddLine(ns.Get("ui.lockHud") and L["Click to target it. Shift-drag to move."]
			or L["Click to target it. Drag to move."], 0.6, 0.6, 0.6)
	end






	local function buildRow(r, plain)
		r.psKind = "targetRow"
		r:SetSize(TL.W, TL.H)
		local bg = r:CreateTexture(nil, "BACKGROUND")
		bg:SetTexture(media("white"))
		bg:SetAllPoints(r)
		r.Bg = bg


		local near = r:CreateTexture(nil, "BACKGROUND", nil, 1)
		near:SetTexture(media("white"))
		near:SetAllPoints(r)
		near:Hide()
		r.Near = near


		local flash = r:CreateTexture(nil, "BACKGROUND", nil, 2)
		flash:SetTexture(media("white"))
		flash:SetAllPoints(r)
		flash:Hide()
		r.Flash = flash
		if flash.CreateAnimationGroup and not plain then

			local pulse = flash:CreateAnimationGroup()
			local function step(order, from, to, seconds)
				local a = pulse:CreateAnimation("Alpha")
				a:SetOrder(order)
				a:SetFromAlpha(from)
				a:SetToAlpha(to)
				a:SetDuration(seconds)
			end
			step(1, 1, 0.15, 0.25)
			step(2, 0.15, 1, 0.2)
			step(3, 1, 0, 0.6)
			pulse:SetScript("OnFinished", function() flash:Hide() end)
			flash.Pulse, r.psPulse = pulse, pulse
		end

		local mark = r:CreateTexture(nil, "ARTWORK", nil, -1)
		mark:SetSize(TL.FACE, TL.FACE)
		mark:SetPoint("LEFT", r, "LEFT", 2, 0)
		mark:SetTexture(media("qol-target"))
		r.Mark = mark

		local face = r:CreateTexture(nil, "ARTWORK")
		face:SetSize(TL.FACE, TL.FACE)
		face:SetPoint("LEFT", r, "LEFT", 2, 0)
		r.Face = face



		local flat = r:CreateTexture(nil, "ARTWORK", nil, 1)
		flat:SetAllPoints(face)
		flat:Hide()
		r.Flat = flat




		if not plain then
			local model = CreateFrame("PlayerModel", nil, r)
			model:SetAllPoints(face)
			if model.SetKeepModelOnHide then model:SetKeepModelOnHide(true) end
			model:Hide()
			r.Model = model
		end





		local over = CreateFrame("Frame", nil, r)
		over:SetAllPoints(r)
		over:SetFrameLevel(r:GetFrameLevel() + 2)
		r.Over = over

		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetTexture(media("white"))
		hl:SetAllPoints(r)
		r.Hl = hl

		local name = r:CreateFontString(nil, "OVERLAY")
		font(name, "body")
		name:SetJustifyH("LEFT")
		if name.SetWordWrap then name:SetWordWrap(false) end
		r.Name = name


		local count = over:CreateFontString(nil, "OVERLAY")
		font(count, "number")
		count:SetJustifyH("RIGHT")
		count:SetPoint("RIGHT", r, "RIGHT", -6, 0)
		r.Count = count

		local note = r:CreateFontString(nil, "OVERLAY")
		font(note, "small")
		note:SetJustifyH("LEFT")
		if note.SetWordWrap then note:SetWordWrap(false) end
		note:SetPoint("TOPLEFT", face, "RIGHT", 6, -1)
		note:SetPoint("RIGHT", r, "RIGHT", -6, 0)
		r.Note = note



		local bar = over:CreateTexture(nil, "ARTWORK", nil, 7)
		bar:SetTexture(media("white"))
		bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 1, 1)
		bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -1, 1)
		bar:SetHeight(3)
		bar:Hide()
		r.Bar = bar
		local badge = over:CreateTexture(nil, "ARTWORK", nil, 7)
		badge:SetTexture(media("white"))
		badge:SetVertexColor(0, 0, 0, 0.85)
		badge:Hide()
		r.Badge = badge

		local dim = over:CreateTexture(nil, "ARTWORK", nil, 4)
		dim:SetTexture(media("white"))
		dim:SetVertexColor(0, 0, 0, 0.5)
		dim:SetAllPoints(face)
		dim:Hide()
		r.Dim = dim
		local nameBg = r:CreateTexture(nil, "BACKGROUND", nil, 3)
		nameBg:SetTexture(media("white"))
		nameBg:SetPoint("TOPLEFT", name, "TOPLEFT", -5, 4)
		nameBg:SetPoint("BOTTOMRIGHT", name, "BOTTOMRIGHT", 5, -4)
		nameBg:Hide()
		r.NameBg = nameBg


		r.psSkinParts = { ground = bg, icon = face, highlight = hl, label = name, count = count, note = note,
			crosshair = mark, wash = near, flash = flash, bar = bar, badge = badge }
	end



	local function buildMark(a)
		a.psKind = "targetMark"
		local bg = a:CreateTexture(nil, "BACKGROUND")
		bg:SetTexture(media("white"))
		bg:SetAllPoints(a)
		a.Bg = bg

		local logo = a:CreateTexture(nil, "ARTWORK")
		logo:SetTexture(media("logo"))
		logo:SetPoint("TOPLEFT", a, "TOPLEFT", 3, -3)
		logo:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", -3, 3)
		a.Icon = logo

		local hl = a:CreateTexture(nil, "HIGHLIGHT")
		hl:SetTexture(media("white"))
		hl:SetAllPoints(logo)
		a.Hl = hl



		local label = a:CreateFontString(nil, "OVERLAY")
		font(label, "small")
		a.Label = label
		a.psSkinParts = { ground = bg, icon = logo, highlight = hl, label = label }
	end








	local function paintLook(r)
		local T = Theme()
		local bg, backing, own = r.Bg, ns.Get("buttons.backing"), ns.Get("buttons.backingColor")
		if backing == "none" then
			bg:Hide()
		else
			bg:Show()
			if isColor(own) then bg:SetVertexColor(own[1], own[2], own[3], own[4] or 1) else color(bg, backing == "dark" and "scrim" or "panel") end
		end
		if T and T.Wash then r.Hl:SetVertexColor(T.Wash("hover")) else r.Hl:SetVertexColor(1, 1, 1, 0.07) end
		if r.psKind == "targetRow" then
			color(r.Near, "success", TL.NEAR)
			color(r.Flash, "success", TL.FLASH)
			color(r.NameBg, "scrim", 0.85)
			color(r.Note, "textDim")
			paintTones(r)
		else
			color(r.Label, "textDim")
		end
		paintBorder(r, r.psHover)
		if r.psLive then applyAlpha(r) end
		skinHook(r)
	end

	newRow = function(i)
		local r = CreateFrame("Button", "NolvusQuestsTargetRow" .. i, UIParent, "SecureActionButtonTemplate")
		r.psLive = true
		r:SetFrameStrata("MEDIUM")
		r:RegisterForClicks("LeftButtonUp", "LeftButtonDown", "RightButtonUp", "RightButtonDown")
		r:RegisterForDrag("LeftButton")

		r:Hide()
		buildRow(r)
		paintLook(r)




		r:Raise()
		local T = Theme()
		if T and T.OnChanged then T.OnChanged(function() if not (T.LiveHidden and T.LiveHidden(r)) then paintLook(r) end end) end
		wire(r, rowTooltip)
		r:HookScript("PostClick", function(self, _, down)
			if down or self.dragging then return end


			local kind, mixed = self.kind or "mob", self.mixed
			if self.pressed then kind, mixed = self.pressedKind, self.pressedMixed end
			if mixed then
				local hostile = flag(UnitCanAttack, "player", "target")
				if hostile then
					kind = "mob"
				elseif hostile == false and flag(UnitExists, "target") then
					kind = "npc"
				end
			end
			Buttons.AdvanceMark(kind)
		end)
		Buttons.WireCycle(r)
		return r
	end

	local function anchorTooltip(a, tip)
		tip:SetText(L["Target list"])
		local key = bindingText(Buttons.target)
		if key then
			tip:AddLine(L["%s targets the first name in the list that is close."]:format(key), 1, 1, 1, true)
		else
			tip:AddLine(L["Bind a key to the target button (Options > Keybindings > Nolvus, or hover this mark in Quick Keybind Mode) to target the first name in the list that is close."], 1, 1, 1, true)
		end
		if folded() ~= (target.rowsFolded or false) then

			tip:AddLine(folded() and L["The list folds to one row after this fight."] or L["The whole list shows after this fight."], 1, 1, 1, true)
		else
			tip:AddLine(folded() and L["Left-click to show the whole list."] or L["Left-click to fold the list to one row."], 1, 1, 1, true)
		end
		tip:AddLine(ns.Get("ui.lockHud") and L["Right-click for its settings. Shift-drag to move."]
			or L["Right-click for its settings. Drag to move."], 0.6, 0.6, 0.6)
		if QoL.InLockdown() then
			tip:AddLine(L["Dragging the Nolvus mark in combat places the buttons after the fight."], 1, 1, 1, true)
		end
	end


	local function newAnchor()
		local a = CreateFrame("Button", "NolvusQuestsTargetAnchor", UIParent)
		a.psLive = true
		a:SetSize(TL.ANCHOR, TL.ANCHOR)
		a:SetFrameStrata("MEDIUM")



		a:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		a:RegisterForDrag("LeftButton")
		a:Hide()
		buildMark(a)
		paintLook(a)

		a:Raise()
		local T = Theme()
		if T and T.OnChanged then T.OnChanged(function() if not (T.LiveHidden and T.LiveHidden(a)) then paintLook(a) end end) end

		wire(a, anchorTooltip)
		a:SetScript("OnClick", function(self, which)
			if self.dragging then return end
			if which == "LeftButton" then

				QoL.State().targetFolded = not folded() or nil
				if Buttons.target then applyTarget(Buttons.target) end
				if GameTooltip and GameTooltip:GetOwner() == self then
					GameTooltip:ClearLines()
					anchorTooltip(self, GameTooltip)
					if ns.Theme then ns.Theme.TipDots(GameTooltip) end
					GameTooltip:Show()
				end
				return
			end
			if which ~= "RightButton" then return end
			if GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end

			ns.Fire("SHOW_OPTIONS", "targeting")
		end)
		return a
	end








	local NO_UNITS = {}
	function Buttons.NewListFaces(parent, n, faces)
		local f = { mark = CreateFrame("Button", nil, parent), rows = {}, faces = faces and true or nil }
		buildMark(f.mark)
		for i = 1, n or 3 do
			f.rows[i] = CreateFrame("Button", nil, parent)
			buildRow(f.rows[i], not faces)
		end
		return f
	end





	function Buttons.PaintListFaces(f, t, entries, side)
		for i, r in ipairs(f.rows) do
			local e = entries[i]
			if e then
				r.applied = e.name
				r.looks = { [e.name] = { e.verb, e.id, e.elite } }
				r.info = { item = e.item, progress = e.max and { cur = e.cur or 0, max = e.max } or nil }
				r.psNear = e.near and true or nil
				paintText(r)
				paintCount(r)

				if f.faces then paintRowFace(r, NO_UNITS) end
				setNear(r, r.psNear, false)
				paintLook(r)
				r:Show()
			else
				r:Hide()
			end
		end
		paintLook(f.mark)
		Buttons.PlaceList(t, f.mark, f.rows, nil, side)
	end



	function TL.paintLooks()
		for i = 1, #TL.rows do paintLook(TL.rows[i]) end
		if TL.anchor then paintLook(TL.anchor) end
	end

	applyTarget = function(b)


		if TL.anchor and not ns.GuideShown() then TL.anchor:Hide() end
		QoL.Secure("target", function()
			local list = target.list

			local cycle = simple() and target.cycle or 1




			local text = Buttons.MarkedMacro(list, cycle, targetKind, Buttons.QuestPingLine())
			local pingText = Buttons.MarkedMacro(list, cycle, targetKind, Buttons.PingLine())
			Buttons.SetMacros(b, text, pingText)
			Buttons.SetPress(b, list, targetKind, text, pingText)
			b.applied = list[cycle]
			b.aList, b.aVerbs, b.aIds, b.aMarks, b.aCycle = list, target.verbs, target.ids, target.marks, cycle
			paintTarget(b)


			if text and simple() then b:Show() else b:Hide() end
			if TL.anchor then

				TL.anchor.wanted = text ~= nil and not simple()
				if TL.anchor.wanted then TL.anchor:Show() else TL.anchor:Hide() end
			end
			applyRows()
		end)
	end

	TL.newAnchor, TL.paintTones, TL.rowNote, TL.paintCounts = newAnchor, paintTones, rowNote, paintCounts
end






local function listed(list, name)
	for i = 1, list and #list or 0 do
		if list[i] == name then return true end
	end
	return false
end

local function seeUnit(unit)
	local b = Buttons.target

	if not (b and (target.list[1] or (b.aList and b.aList[1])) and (QoL.On("targetPlate") or not simple())) then return end
	local C = ns.Compat
	if not C.Readable(UnitExists and UnitExists(unit)) or C.Readable(UnitIsPlayer and UnitIsPlayer(unit)) ~= false then return end
	local name = C.Readable(UnitName and UnitName(unit))
	if not name or not (listed(target.list, name) or listed(b.aList, name)) then return end
	local changed = false
	local class = UnitClassification and C.Readable(UnitClassification(unit))
	if class and ELITE_CLASS[class] and not seenSpecial[name] then
		seenSpecial[name], changed = true, true
	end
	if not portraits[name] and SetPortraitTexture then
		SetPortraitTexture(portraitFor(b, name), unit)
		changed = true
	end
	if changed then
		paintTarget(b)
		for i = 1, #TL.rows do TL.paintTones(TL.rows[i]) end
	end
end
Buttons.SeeUnit = seeUnit


local function seeAll()
	seeUnit("target")
	seeUnit("mouseover")
	local NP = C_NamePlate
	local plates = NP and NP.GetNamePlates and NP.GetNamePlates()
	for i = 1, plates and #plates or 0 do
		local unit = plates[i].namePlateUnitToken or (plates[i].UnitFrame and plates[i].UnitFrame.unit)
		if type(unit) == "string" then seeUnit(unit) end
	end
end

ns.RegisterEvent("PLAYER_TARGET_CHANGED", function() seeUnit("target") end)
ns.RegisterEvent("UPDATE_MOUSEOVER_UNIT", function() seeUnit("mouseover") end)
ns.RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit) if type(unit) == "string" then seeUnit(unit) end end)

local function targetTooltip(b, tip)
	tip:SetText(L["Target"])
	local locked = ns.Get("ui.lockHud")
	if not simple() then
		tip:AddLine(L["Targets the first name in the list that is close. Click a name to target that one."], 1, 1, 1, true)
		if Buttons.PingLine() then tip:AddLine(L["Right-click: target and ping for your group."], 1, 1, 1, true) end
		tip:AddLine(locked and L["Shift-drag to move."] or L["Drag to move."], 0.6, 0.6, 0.6)
		return
	end
	local T = Theme()
	local plate = QoL.On("targetPlate")
	for i = 1, #target.list do
		local r, g, bl = 1, 1, 1
		if plate and T and T.Color then
			local _, tone = Buttons.TargetLook(target.verbs[i], target.list[i], target.ids[i], target.marks[i])
			r, g, bl = T.Color(tone)
		end
		tip:AddLine(target.list[i], r, g, bl)
	end
	if QoL.On("markTarget") and target.list[1] then
		local right, icon = Buttons.MarkRight(), markSetting(targetKind())
		icon = icon == "cycle" and L["a new icon each press"]
			or ("|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. icon .. ":0|t " .. (_G["RAID_TARGET_" .. icon] or icon))
		if right == "set" then
			tip:AddLine(string.format(L["Marks it with %s."], icon), 0.6, 0.6, 0.6, true)
		elseif right == "free" then
			tip:AddLine(string.format(L["Marks it with %s if it has no icon yet: you don't lead the party."], icon), 0.6, 0.6, 0.6, true)
		else
			tip:AddLine(L["Marks nothing: in a raid only the leader and assistants set icons."], 0.6, 0.6, 0.6, true)
		end
	end
	if Buttons.PingLine() then tip:AddLine(L["Right-click: target and ping for your group."], 1, 1, 1, true) end
	tip:AddLine(locked and L["Click again for the next name. Shift-drag to move."]
		or L["Click again for the next name. Drag to move."], 0.6, 0.6, 0.6)
end





local rare = { list = {}, sig = nil, cycle = 1 }

local function isFounder(name)
	local R = ns.Rares
	return R and R.IsFounder and R.IsFounder(name) or false
end






function Buttons.FounderMacro(name)
	if not Buttons.MacroSafeName(name) then return nil end
	local lines = { "/cleartarget [nocombat]", "/targetexact " .. name }
	local first = name:match("^(%S+)%s")
	if first then lines[#lines + 1] = "/targetexact [noexists] " .. first end
	lines[#lines + 1] = "/wave"
	return concat(lines, "\n")
end



local function rareMacro(list, cycle)
	local front = list[cycle]
	if isFounder(front) then return Buttons.FounderMacro(front) end
	local rares, preferred = {}, 1
	for i = 1, #list do
		if not isFounder(list[i]) then
			rares[#rares + 1] = list[i]
			if i == cycle then preferred = #rares end
		end
	end
	return Buttons.TargetMacro(rares, preferred, nil, Buttons.PingLine())
end

local function applyRare(b)
	QoL.Secure("rare", function()
		local list = rare.list
		local text = rareMacro(list, rare.cycle)
		b:SetAttribute("type", text and "macro" or nil)
		b:SetAttribute("macrotext", text)
		b.applied = list[rare.cycle]
		b.Label:SetText(b.applied or "")
		if text then b:Show() else b:Hide() end
	end)
end

local function rareTooltip(b, tip)
	tip:SetText(isFounder(b.applied) and L["Target and wave"] or L["Target rare"])
	for i = 1, #rare.list do tip:AddLine(rare.list[i], 1, 1, 1) end
	tip:AddLine(ns.Get("ui.lockHud") and L["Click again for the next name. Shift-drag to move."]
		or L["Click again for the next name. Drag to move."], 0.6, 0.6, 0.6)
end





local bagTooltip

local function applyBag(b)
	local Space = QoL.Space
	local low = ns.GuideShown() and Space and Space.Low()
	local s = low and Space.Spare()
	local j = low and not s and Space.Junk()
	b.spare, b.junk = s or nil, j or nil
	if s then

		b.Icon:SetTexture(Client.ItemIcon(s.id) or media("icon-use"))
		b.Icon:SetDesaturated(false)
		b.Count:SetText(tostring((Space.Free())))
		b.Label:SetText(L["Press to equip"])
	elseif j then
		b.Icon:SetTexture(Client.ItemIcon(j.id) or media("icon-use"))
		b.Icon:SetDesaturated(not Space.Armed())
		b.Count:SetText(tostring((Space.Free())))
		b.Label:SetText(Space.Armed() and L["Press again to delete"] or "")
	end
	QoL.Secure("bag", function()
		if b.spare or b.junk then b:Show() else b:Hide() end
	end)
	if GameTooltip and GameTooltip:GetOwner() == b then
		if s or j then
			GameTooltip:ClearLines()
			bagTooltip(b, GameTooltip)
			if ns.Theme then ns.Theme.TipDots(GameTooltip) end
			GameTooltip:Show()
		else
			GameTooltip:Hide()
		end
	end
end

function bagTooltip(b, tip)
	local Space = QoL.Space
	local j = b.junk
	local f, t = Space.Free()
	tip:SetText(L["Bag space"])
	tip:AddLine(string.format(L["Free slots: %d of %d"], f, t), 1, 1, 1)
	local s = b.spare
	if s then
		tip:AddLine(string.format(L["Spare bag: %s"], s.link or (L["Item"] .. " " .. s.id)), 1, 1, 1)
		tip:AddLine(L["Press to equip it."], 0.6, 0.6, 0.6)
	elseif j then
		tip:AddLine(string.format(L["Cheapest junk: %s (%s)"], Space.ItemText(j), j.value < math.huge and QoL.Money(j.value) or "?"), 1, 1, 1)
		tip:AddLine(L["Press twice to delete it."], 0.6, 0.6, 0.6)
	end
	tip:AddLine(ns.Get("ui.lockHud") and L["Shift-drag to move."] or L["Drag to move."], 0.6, 0.6, 0.6)
end









function Buttons.GuideNameMacro(goal, raw)
	if not QoL.On("guideNameTarget") or type(goal) ~= "table" then return nil end
	raw = type(raw) == "table" and raw or goal
	local t = goal.t
	if t ~= "kill" and t ~= "collect" and not NPC_VERBS[t] then return nil end
	local N = ns.Names


	local chosen = goal.npc ~= nil or goal.npcName ~= nil
	local npc, name
	if chosen then npc, name = goal.npc, goal.npcName else npc, name = raw.npc, raw.npcName end
	name = (npc and N and N.Npc and N.Npc(npc)) or name
	if chosen and not name and t ~= "kill" then return nil end
	if not name then

		if t == "kill" and not (raw.logLine or goal.logLine) then
			name = goal.subject or raw.target
		elseif t == "collect" then
			local source = goal.source
			if type(source) == "table" then
				if source.kind == "npc" then name = source.name end
			elseif raw.from and (raw.fromKind == nil or raw.fromKind == "npc") then
				name = (raw.fromId and N and N.Npc and N.Npc(raw.fromId)) or raw.from
			end
		end
	end
	if not Buttons.MacroSafeName(name) then return nil end
	local kind = (t == "kill" or t == "collect") and "mob" or "npc"
	local macro = Buttons.TargetMacro({ name }, 1, Buttons.MarkLine(kind))

	if not macro or #macro > MACRO_LIMIT then return nil end
	return macro, name, kind
end






local function stepGoal(view, raw, goals, optional)
	for g = 1, #goals do
		local gv = goals[g]
		local rg = raw and raw[g] or gv
		local isOptional = (rg.optional or gv.optional) and true or false
		if isOptional == optional and QoL.Open(gv) then
			local t = gv.t
			if t == "use" then
				local item = gv.item or rg.item
				if item and Client.ItemCount(item) > 0 and not onTaxi() then return "item", item end
			elseif t == "hearth" then
				if canHearth() then return "item", Client.HEARTHSTONE end
			elseif t == "kill" or t == "collect" then

				if #Buttons.TargetNames({ goals = { gv } }, { rg }) > 0 then return "target", Buttons.TargetNames(view, raw) end
			elseif NPC_VERBS[t] then

				local name = gv.npcName or rg.npcName
				if Buttons.MacroSafeName(name) then return "npc", name end
			end
		end
	end
end

local stepNames, stepSeen = {}, {}
function Buttons.StepAction(view, raw)

	local F = QoL.Flight
	local slot = F and F.TakeSlot and F.TakeSlot()
	if slot then return "fly", slot end
	if not view then view, raw = QoL.CurrentStep() end
	local goals = view and view.goals or {}
	local kind, value
	if view then kind, value = stepGoal(view, raw, goals, false) end


	if kind ~= "item" then
		local cast, id, castReady = Buttons.RouteCast()
		if cast and castReady then kind, value = cast, id end
	end
	if not view then return kind, value end
	if not kind then kind, value = stepGoal(view, raw, goals, true) end
	if not kind and not onTaxi() then
		local item = Buttons.ChooseQuestItem(view, raw)
		if item then kind, value = "item", item end
	end

	if not kind then
		local DB = QoL.DisenchantBag
		local de = DB and DB.Offer(view)
		if de then kind, value = "disenchant", de end
	end





	if (kind == "target" or kind == "npc" or not kind) and ns.Get("behavior.whileHereStepKey") then
		wipe(stepNames)
		wipe(stepSeen)
		local npc = kind == "npc" and value or nil
		if npc then
			stepNames[1], stepSeen[npc] = npc, true
		else
			for i = 1, kind and #value or 0 do
				stepNames[i], stepSeen[value[i]] = value[i], true
			end
		end
		local before = #stepNames
		local here = Buttons.HereNames()
		for i = 1, #here do
			if not stepSeen[here[i]] then
				stepSeen[here[i]] = true
				stepNames[#stepNames + 1] = here[i]
			end
		end
		if npc and #stepNames > before then
			npcSpots(goals, raw, #goals)
			local far = npcsFar()
			farWatch = far
			if far then moveBehind(1, before, #stepNames, stepNames) end
			return "target", stepNames, npc
		end
		if not npc and #stepNames > 0 then return "target", stepNames end
	end
	return kind, value
end


local step = { kind = nil, value = nil, list = {}, npc = nil, sig = nil, cycle = 1 }

local STEP_MARK = { target = "mob", npc = "npc" }



local function stepKind(i)
	if step.kind == "target" then return step.list[i or step.cycle] == step.npc and "npc" or "mob" end
	return STEP_MARK[step.kind]
end

local function applyStep(b)
	QoL.Secure("step", function()
		local text, pingText, item, spell, de
		if step.kind == "target" then



			text = Buttons.MarkedMacro(step.list, step.cycle, stepKind, Buttons.QuestPingLine())
			pingText = Buttons.MarkedMacro(step.list, step.cycle, stepKind, Buttons.PingLine())
			Buttons.SetPress(b, step.list, stepKind, text, pingText)
		elseif step.kind == "npc" then
			text = Buttons.TargetMacro({ step.value }, 1, Buttons.MarkLine("npc"), Buttons.QuestPingLine())
			pingText = Buttons.TargetMacro({ step.value }, 1, Buttons.MarkLine("npc"), Buttons.PingLine())
			Buttons.SetPress(b, { step.value }, "npc", text, pingText)
		elseif step.kind == "item" then
			item = "item:" .. step.value
		elseif step.kind == "spell" then
			local P = ns.Nav and ns.Nav.prompts
			spell = P and P.SpellName and P.SpellName(step.value) or step.value
		elseif step.kind == "disenchant" then
			de = step.value
			text = QoL.DisenchantBag.Macro(de)
		end
		if step.kind ~= "target" and step.kind ~= "npc" then Buttons.SetPress(b, nil, nil, nil) end


		Buttons.SetMacros(b, text, pingText)
		if item then b:SetAttribute("type", "item") elseif spell then b:SetAttribute("type", "spell") end
		b:SetAttribute("item", item)
		b:SetAttribute("spell", spell)
		b.aList, b.aNpc, b.aKind, b.aCycle = step.list, step.npc, step.kind, step.cycle
		b.psDisenchant = de
	end)
end





local itemButton, hearthButton, targetButton, rareButton, stepButton, bagButton






local questWin, questWinQuest

local QUEST_BUTTONS = { accept = "QuestFrameAcceptButton", continue = "QuestFrameCompleteButton", complete = "QuestFrameCompleteQuestButton" }
local STEP_BINDING = "CLICK NolvusQuestsStepButton:LeftButton"


local function openGoal(view, raw, test)
	local goals = view.goals or {}
	for g = 1, #goals do
		if QoL.Open(goals[g]) and test(goals[g], raw and raw[g] or goals[g]) then return goals[g] end
	end
	return nil
end








function Buttons.InteractStage(view, raw)
	if not (QoL.On("stepInteract") and BINDING_NAME_INTERACTTARGET) or ns.GamepadUI() then return nil end
	if not view then view, raw = QoL.CurrentStep() end
	local E = ns.Engine
	if not view or (E and E.GetLiveStep and E.GetLiveStep() ~= E.GetStepIndex()) then return nil end
	if questWin then
		local q = questWinQuest
		if questWin == "detail" then
			return openGoal(view, raw, function(gv) return gv.t == "accept" and gv.quest == q end) and "accept" or nil
		end
		if not openGoal(view, raw, function(gv) return gv.t == "turnin" and gv.quest == q end) then return nil end
		if questWin == "progress" then return "continue" end
		return (GetNumQuestChoices and GetNumQuestChoices() or 0) <= 1 and "complete" or nil
	end
	if not (UnitExists and UnitExists("target")) or (UnitIsPlayer and UnitIsPlayer("target")) then return nil end


	local name = ns.Compat.Readable(UnitName and UnitName("target"))
	if UnitIsDead and UnitIsDead("target") then
		local list = Buttons.TargetNames(view, raw)
		for i = 1, #list do
			if list[i] == name then return "interact" end
		end
		return nil
	end
	if UnitCanAttack and UnitCanAttack("player", "target") then return nil end
	local npc = ns.Compat.GetNpcID("target")
	return openGoal(view, raw, function(gv, rg)
		return NPC_VERBS[gv.t] and ((npc ~= nil and (gv.npc or rg.npc) == npc) or (name ~= nil and (gv.npcName or rg.npcName) == name))
	end) and "interact" or nil
end



local interactSig = ""
local function applyInteract(stage)
	local keys = { GetBindingKey and GetBindingKey(STEP_BINDING) }
	local sig = stage and (stage .. "\n" .. concat(keys, "\n")) or ""
	if sig == interactSig or not stepButton then return end
	QoL.Secure("stepInteract", function()
		interactSig = sig
		ClearOverrideBindings(stepButton)
		if not stage then return end
		for i = 1, #keys do
			if stage == "interact" then
				SetOverrideBinding(stepButton, true, keys[i], "INTERACTTARGET")
			elseif _G[QUEST_BUTTONS[stage]] then
				SetOverrideBindingClick(stepButton, true, keys[i], QUEST_BUTTONS[stage], "LeftButton")
			end
		end
	end)
end
local refreshInteract = QoL.Coalesce(function() applyInteract(Buttons.InteractStage()) end)

for event, kind in pairs({ QUEST_DETAIL = "detail", QUEST_PROGRESS = "progress", QUEST_COMPLETE = "complete", QUEST_FINISHED = false }) do
	ns.RegisterEvent(event, function()
		questWin = kind or nil
		questWinQuest = kind and GetQuestID and GetQuestID() or nil
		refreshInteract()
	end)
end
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "UPDATE_BINDINGS", "LOOT_CLOSED" }) do
	ns.RegisterEvent(event, refreshInteract)
end



function Buttons.AdvanceMark(kind)
	if not nextMark(kind) then return false end
	if targetButton then applyTarget(targetButton) end
	if stepButton then applyStep(stepButton) end
	ns.Fire("QOL_TARGET_MARK_CHANGED", kind)
	return true
end




local FAR_POLL = 1
local farTicker, farWatched



local watchReady
do
	local readyAt
	function watchReady(left)
		if not left then return end
		local now = GetTime()
		local at = now + left
		if readyAt and readyAt > now and readyAt <= at + 0.05 then return end
		readyAt = at
		ns.After(left + 0.05, function()
			readyAt = nil
			Buttons.Refresh()
		end)
	end
end

local function refresh()
	if not itemButton then return end

	local view, raw = QoL.CurrentStep()
	farWatch = nil
	local guideShown = ns.GuideShown()



	local DT = ns.UI and ns.UI.DungeonTracker
	local runItem = DT and DT.UseItem and DT.UseItem() or nil



	local itemOn = QoL.On("itemButton") and (guideShown or runItem ~= nil) and not onTaxi()
	local item = itemOn and (guideShown and view and Buttons.ChooseQuestItem(view, raw) or runItem) or nil
	local DB = QoL.DisenchantBag
	local de = itemOn and guideShown and not item and DB and DB.Offer(view) or nil
	local QL = QoL.QuestLoot
	local loot = itemOn and not item and not de and QL and QL.Current() or nil
	applyItem(itemButton, item or loot, loot, nil, de)

	local hearthOn = QoL.On("hearthButton") and guideShown
	local cast, castID, _, castLeft = Buttons.RouteCast()
	if hearthOn and view and Buttons.WantsHearth(view) then
		applyItem(hearthButton, Client.HEARTHSTONE)
	elseif hearthOn and cast then
		applyItem(hearthButton, cast == "item" and castID or nil, nil, cast == "spell" and castID or nil)
	else
		applyItem(hearthButton, nil)
	end

	watchReady(castLeft)



	local cap = not simple() and ns.Get("qol.targetRows") or MAX_NAMES
	local list, verbs, ids, marks
	if QoL.On("targetButton") and guideShown and view then list, verbs, ids, marks = Buttons.TargetNames(view, raw, true, true, cap, true) else list = {} end



	local mark = QoL.On("markTarget") and (markSetting("mob") .. " " .. markSetting("npc") .. " " .. tostring(Buttons.MarkRight()) .. "\n") or ""
	mark = mark .. (Buttons.QuestPingLine() or "") .. "\n"
	local namesSig = concat(list, "\n")

	local parts = { simple() and "simple" or "list", mark }
	for i = 1, #list do
		local info = Buttons.TargetInfo(list[i])


		parts[#parts + 1] = list[i] .. "\t" .. tostring(info and info.npc) .. "\t" .. tostring(TL.rowNote(info))
			.. "\t" .. tostring(verbs and verbs[i]) .. "\t" .. tostring(marks and marks[i]) .. "\t" .. tostring(ids and ids[i])
	end
	local sig = concat(parts, "\n")
	if sig ~= target.sig then
		target.sig = sig
		local copy, cv, ci, cm, info = {}, {}, {}, {}, {}
		for i = 1, #list do
			copy[i], cv[i], ci[i], cm[i] = list[i], verbs[i], ids[i], marks[i]
			info[list[i]] = Buttons.TargetInfo(list[i])
		end
		target.list, target.verbs, target.ids, target.marks, target.info = copy, cv, ci, cm, info
		target.cycle = 1

		if namesSig ~= target.namesSig then
			target.namesSig = namesSig
			if #copy > 0 and QoL.On("targetAnnounce") then ns.Print(L["Targeting: %s"]:format(concat(copy, ", "))) end
		end
		applyTarget(targetButton)
		seeAll()
	end






	for name, info in pairs(target.info) do
		local fresh = Buttons.TargetInfo(name)
		if fresh then info.progress, info.chance = fresh.progress, fresh.chance end
	end
	TL.paintCountsChanged()


	local R = ns.Rares
	local rares = QoL.On("rareButton") and guideShown and R and R.Nearby and R.Nearby() or {}
	local raresSig = concat(rares, "\n")
	if raresSig ~= rare.sig then
		rare.sig = raresSig
		local copy = {}
		for i = 1, #rares do
			if Buttons.MacroSafeName(rares[i]) then copy[#copy + 1] = rares[i] end
		end
		rare.list = copy
		rare.cycle = 1
		applyRare(rareButton)
	end

	local kind, value, npc = Buttons.StepAction(view, raw)
	local stepSig = mark .. (kind == "target" and ("target\n" .. tostring(npc) .. "\n" .. concat(value, "\n"))
		or (tostring(kind) .. "\n" .. (kind == "disenchant" and DB.Macro(value) or tostring(value))))
	if stepSig ~= step.sig then
		step.sig, step.kind, step.npc, step.cycle = stepSig, kind, npc, 1
		local copy = {}
		if kind == "target" then
			for i = 1, #value do copy[i] = value[i] end
		else
			step.value = value
		end
		step.list = copy
		applyStep(stepButton)
	end
	farWatched = farWatch
	if farWatch ~= nil and not farTicker then
		farTicker = ns.NewTicker(FAR_POLL, function()
			if farWatched ~= nil and npcsFar() ~= farWatched then refresh() end
		end)
	elseif farWatch == nil and farTicker then
		farTicker:Cancel()
		farTicker = nil
	end
	applyInteract(Buttons.InteractStage(view, raw))

	applyBag(bagButton)
end
local refreshSoon, refreshOnLog = QoL.Coalesce(refresh)
Buttons.Refresh = refresh

local function repaintItems()
	if not itemButton then return end
	if itemButton.itemID then paintItem(itemButton) end
	if hearthButton.itemID then paintItem(hearthButton) elseif hearthButton.spellID then paintSpell(hearthButton) end
end

local function create()
	if itemButton then return end

	holder = CreateFrame("Frame", nil, UIParent)
	holder:SetSize(SIZE, SIZE)
	holder:SetMovable(true)
	holder:SetClampedToScreen(true)
	itemButton = newItemButton("NolvusQuestsQuestItemButton", "item")
	hearthButton = newItemButton("NolvusQuestsHearthButton", "hearth")

	itemButton:HookScript("PostClick", function(self, _, down)
		if down or self.dragging then return end
		local id = self.itemID
		if id and id == self.glowID and QoL.QuestLoot then QoL.QuestLoot.Used(id) end
	end)
	itemButton:HookScript("PreClick", Buttons.CheckDisenchant)
	targetButton = newButton("NolvusQuestsTargetButton", "target", targetTooltip)
	targetButton:HookScript("PostClick", function(self, _, down)
		if down or self.dragging then return end

		local n = simple() and #target.list or 0

		local kind = NPC_VERBS[self.aVerbs and self.aVerbs[Buttons.AcquiredIndex(self)]] and "npc" or "mob"
		if n > 1 then target.cycle = target.cycle % n + 1 end
		local marked = Buttons.AdvanceMark(kind)
		if n > 1 and not marked then applyTarget(targetButton) end
	end)
	Buttons.WireCycle(targetButton)
	rareButton = newButton("NolvusQuestsRareButton", "rare", rareTooltip)
	rareButton:HookScript("PostClick", function(self, _, down)
		if down or self.dragging then return end
		local n = #rare.list
		if n > 1 then
			rare.cycle = rare.cycle % n + 1
			applyRare(rareButton)
		end
	end)
	TL.anchor = TL.newAnchor()
	bagButton = newButton("NolvusQuestsBagButton", "bag", bagTooltip)
	bagButton:HookScript("PostClick", function(self, _, down)
		if down or self.dragging then return end
		local Space = QoL.Space
		if Space then Space.Press() end
		applyBag(self)
	end)

	bag = bagButton
	QoL.Secure("init:bagMove", function()
		bagButton:SetMovable(true)
		bagButton:SetClampedToScreen(true)
	end)
	adoptBagPos()



	stepButton = CreateFrame("Button", "NolvusQuestsStepButton", UIParent, "SecureActionButtonTemplate")
	stepButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown", "RightButtonUp", "RightButtonDown")
	QoL.Secure("init:NolvusQuestsStepButton", function() stepButton:Hide() end)
	stepButton:HookScript("PreClick", Buttons.CheckDisenchant)
	stepButton:HookScript("PostClick", function(self, _, down)
		if down then return end

		if step.kind == "fly" then
			QoL.Flight.Take()
			return
		end
		local n = #step.list
		local names = step.kind == "target" and n > 1
		local kind = STEP_MARK[self.aKind]
		if self.aKind == "target" then kind = self.aList[Buttons.AcquiredIndex(self)] == self.aNpc and "npc" or "mob" end
		if names then step.cycle = step.cycle % n + 1 end
		local marked = Buttons.AdvanceMark(kind)
		if names and not marked then applyStep(self) end
	end)
	Buttons.WireCycle(stepButton)
	Buttons.item, Buttons.hearth, Buttons.target, Buttons.rare, Buttons.step, Buttons.bag = itemButton, hearthButton, targetButton, rareButton, stepButton, bagButton
	Buttons.rows, Buttons.anchor = TL.rows, TL.anchor
	set = { bagButton, hearthButton, itemButton, targetButton, rareButton }


	local QB = QoL.QuickBind
	local useIcon = function() return media("icon-use") end
	QB.Add(itemButton, { force = true, enabled = function() return QoL.On("itemButton") end, icon = useIcon })
	QB.Add(hearthButton, { force = true, enabled = function() return QoL.On("hearthButton") end,
		icon = function() return Client.ItemIcon(Client.HEARTHSTONE) or media("icon-hearth") end })


	QB.Add(targetButton, { force = true, enabled = function() return QoL.On("targetButton") and simple() end })
	QB.Add(TL.anchor, { force = true, enabled = function() return QoL.On("targetButton") and not simple() end,
		command = "CLICK NolvusQuestsTargetButton:LeftButton", wanted = function(a) return a.wanted == true end })
	QB.Add(rareButton, { force = true, enabled = function() return QoL.On("rareButton") end })
	QB.Add(bagButton, { force = true, enabled = function() return QoL.On("bagSpace") end,
		wanted = function(b) return b.junk ~= nil end, icon = useIcon })


	local function placeLabels() for i = 1, #set do placeLabel(set[i]) end end
	local function cameOrWent()
		placeLabels()
		placedSoon()
	end
	for i = 1, #set do
		set[i].psStack = set
		set[i]:HookScript("OnShow", cameOrWent)
		set[i]:HookScript("OnHide", cameOrWent)
	end
	fighting = QoL.InLockdown()
	for i = 1, #set do applyAlpha(set[i]) end
	placeLabels()

	relabel = placeLabels
	place()
end



local function combat(on)
	fighting = on
	if not set then return end
	for i = 1, #set do applyAlpha(set[i]) end

	TL.paintLooks()
end
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() combat(true) end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() combat(false) end)


local PLACE_KEYS = {
	["qol.buttonScale"] = true, ["buttons.itemSize"] = true, ["buttons.hearthSize"] = true, ["buttons.targetSize"] = true,
	["buttons.rareSize"] = true, ["buttons.bagSize"] = true, ["buttons.spacing"] = true, ["buttons.layout"] = true,
	["buttons.listUp"] = true,
}

ns.OnLogin(function()
	create()
	refresh()
end)

QoL.OnStep(refreshSoon)
ns.RegisterEvent("BAG_UPDATE_DELAYED", function()
	repaintItems()
	refreshSoon()
end)
ns.RegisterEvent("QUEST_LOG_UPDATE", refreshOnLog)

ns.On("DISENCHANT_BAG_CHANGED", refreshSoon)
ns.RegisterEvent("BAG_UPDATE_COOLDOWN", repaintItems)

ns.RegisterEvent("SPELL_UPDATE_COOLDOWN", function()
	if hearthButton and hearthButton.spellID then
		paintSpell(hearthButton)
		refreshSoon()
	end
end)

ns.On("ROUTE_CHANGED", refreshSoon)
ns.On("ROUTE_ADVANCED", refreshSoon)
ns.RegisterEvent("SPELLS_CHANGED", refreshSoon)

ns.RegisterEvent("GROUP_ROSTER_UPDATE", refreshSoon)
ns.RegisterEvent("PARTY_LEADER_CHANGED", refreshSoon)


ns.RegisterEvent("PLAYER_CONTROL_LOST", refreshSoon)
ns.RegisterEvent("PLAYER_CONTROL_GAINED", refreshSoon)
ns.RegisterEvent("UPDATE_BINDINGS", function()
	if not itemButton then return end
	refreshHotkey(itemButton)
	refreshHotkey(hearthButton)
	refreshHotkey(targetButton)
	refreshHotkey(rareButton)
	refreshHotkey(bagButton)
end)
ns.On("RARE_NEARBY", refreshSoon)
ns.On("FLIGHT_MARK_CHANGED", refreshSoon)
ns.On("QUESTDB_LOADED", refreshSoon)
ns.On("NAME_LEARNED", refreshSoon)
ns.On("BAG_SPACE", refreshSoon)
ns.On("WHILE_HERE_CHANGED", refreshSoon)
ns.On("QUEST_LOOT_CHANGED", refreshSoon)
ns.On("DUNGEON_RUN_CHANGED", refreshSoon)

ns.On("WAYPOINT_CHANGED", refreshSoon)
ns.On("SETTING_CHANGED", function(path)
	if not itemButton or type(path) ~= "string" then return end
	local all = path == ""
	if PLACE_KEYS[path] or path == "qol.buttonTextSide" or path == "qol.targetListStyle" or path == "qol" or path == "buttons" or all then
		place()
	end

	local section = path == "" or path == "qol"
	if path == "qol.targetCloseName" or section then TL.paintLooks() end
	if (path == "qol.targetPortraits" or section) and TL.paintFacesSoon then TL.paintFacesSoon() end
	if path:sub(1, 8) == "buttons." or path == "buttons" or path == "ui.reduceMotion" or path == "ui" or all then
		for i = 1, #set do
			paintFace(set[i])
			applyAlpha(set[i])
		end
		TL.paintLooks()
	end
	if path == "qol.buttonTextSide" or path == "qol" or path == "" then
		for i = 1, #set do placeLabel(set[i]) end
	end
	if path == "qol.targetPlate" or path == "qol" or path == "" then
		paintTarget(targetButton)
		seeAll()
	end
	if path:sub(1, 4) == "qol." or path == "qol" or path == "ui.shown" or path == "ui"
		or path == "behavior.whileHereStepKey" or path == "behavior" or path == "" then refreshSoon() end
end)
ns.On("GUIDE_SHOWN", function() if itemButton then refreshSoon() end end)


function Buttons.ResetPositions()
	local s = QoL.State()
	s.buttonPos, s.bagButtonPos = nil, nil
	if itemButton then place() end
end




function Buttons.Holder() return holder end


function Buttons.ListRows() return TL.count() end
function Buttons.SavedPos() return savedPos() end
function Buttons.SetPosition(p)
	QoL.State().buttonPos = type(p) == "table" and p or nil
	if itemButton then place() end
end
