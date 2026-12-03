






























































local ns = NolvusQuests
local Theme, W = ns.Theme, ns.Widgets
local L = ns.L
local type, pairs, ipairs, pcall, floor, max, min = type, pairs, ipairs, pcall, math.floor, math.max, math.min



local UI = ns.UI or {}
ns.UI = UI

local P = {}
UI.Preview = P


local MAX = 0.55
P.MAX = MAX

local function report(err)
	if geterrorhandler then geterrorhandler()(err) end
end



if type(NolvusQuestsDB) == "table" then NolvusQuestsDB.optionsBackdrop = nil end






local function prefixMatch(watch, path)
	if type(path) ~= "string" or path == "" then return true end
	for _, p in ipairs(watch) do
		if p == "" or path == p or path:sub(1, #p) == p then return true end

		if p:sub(-1) == "." and path == p:sub(1, -2) then return true end
	end
	return false
end


function P.Snap(f, v)
	local px = Theme.Pixel(f)
	if not (px and px > 0) then return v end
	return floor(v / px + 0.5) * px
end




function P.TrueScale(f)
	local parent = f:GetParent()
	local u = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	local e = parent and parent.GetEffectiveScale and parent:GetEffectiveScale() or u
	if not (u and e and e > 0 and u > 0) then return 1 end
	return u / e
end





local hosts = setmetatable({}, { __mode = "k" })

local function hintDismissed() return ns.DB().optionsPreviewHint == true end

local function hostOf(f)
	while f do
		if rawget(f, "psIsHost") then return f end
		f = f:GetParent()
	end
end







local function hotspotEdge(b, on)
	local lit = rawget(b, "psLit") and true or false
	local light = rawget(b, "psLight")
	if light and not lit then
		if b:IsShown() then b:Hide() end
		return
	end
	local r, g, bb = Theme.Accent()
	local shown = (on or lit) and true or false
	local scale = b:GetEffectiveScale()
	if light then b:Show() end
	if rawget(b, "psEdgeShown") == shown and b.psEdgeLit == lit and b.psEdgeScale == scale
		and b.psEdgeR == r and b.psEdgeG == g and b.psEdgeB == bb then
		return
	end
	b.psEdgeShown, b.psEdgeLit, b.psEdgeScale, b.psEdgeR, b.psEdgeG, b.psEdgeB = shown, lit, scale, r, g, bb
	Theme.Border(b, r, g, bb, shown and 1 or 0)
	if rawget(b, "psEdgeOnly") then return end
	local wash = rawget(b, "Wash")
	if lit and not wash then
		wash = b:CreateTexture(nil, "BACKGROUND")
		wash:SetTexture(Theme.Media("white"))
		wash:SetAllPoints(b)
		b.Wash = wash
	end
	if wash then
		wash:SetVertexColor(r, g, bb, 0.16)
		wash:SetShown(lit and true or false)
	end
end



local function byKey(host, key)
	local map = rawget(host, "psByKey")
	if not map then
		map = {}
		host.psByKey = map
	end
	local list = map[key]
	if not list then
		list = {}
		map[key] = list
	end
	return list
end

local function controlFor(key)
	local O = UI.Options
	return O and O.ControlByKey and O.ControlByKey(key)
end



local HOT_LINES = { L["Click to find its settings."] }
local function hotspotEnter(self)
	hotspotEdge(self, true)
	local c = controlFor(self.psKey)
	if c then W.Tooltip(self, "ANCHOR_TOP", UI.Options.LabelOf(c), HOT_LINES) end
end
local function hotspotLeave(self)
	hotspotEdge(self, false)
	W.HideTooltip(self)
end

function P.Hotspot(frame, region, key)
	local b = CreateFrame("Button", nil, frame)
	b:SetAllPoints(region)
	b:SetFrameLevel(frame:GetFrameLevel() + 20)
	b.psKey, b.psPadSkip, b.psSpot = key, true, region

	local spots = rawget(frame, "psSpots")
	if not spots then
		spots = {}
		frame.psSpots = spots
	end
	spots[#spots + 1] = b
	hotspotEdge(b, false)
	b:SetScript("OnEnter", hotspotEnter)
	b:SetScript("OnLeave", hotspotLeave)
	b:SetScript("OnClick", function(self)
		if not hintDismissed() then
			ns.DB().optionsPreviewHint = true
			P.HintGone()
		end
		local c = controlFor(self.psKey)
		if c then UI.Options.Jump(c) end
	end)
	local host = hostOf(frame)
	if host then host.psHotspots = (host.psHotspots or 0) + 1 end
	local list = byKey(host or frame, key)
	list[#list + 1] = b
	return b
end


function P.Hot(f, region, key)
	if not region then return nil end
	local b = P.Hotspot(f, region, key)
	local hots = rawget(f, "Hots")
	if not hots then
		hots = {}
		f.Hots = hots
	end
	hots[key] = b
	return b
end


local function within(region, f)
	local p = region.GetParent and region:GetParent()
	while p do
		if p == f then return true end
		p = p:GetParent()
	end
	return false
end





local function lightFrame(rec)
	local region, owner = rec.psRegion, rec.psOwner
	local parent = owner
	if not within(region, owner) then
		parent = (region.IsObjectType and region:IsObjectType("Frame")) and region or region:GetParent()
	end
	local l = CreateFrame("Frame", nil, parent)
	local o = rec.psOut or 0
	l:SetPoint("TOPLEFT", region, "TOPLEFT", -o, o)
	l:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", o, -o)

	l:SetFrameLevel(parent:GetFrameLevel() + (parent == owner and 18 or 60))
	l:EnableMouse(false)
	l.psKey, l.psEdgeOnly, l.psLight = rec.psKey, (rec.psEdgeOnly or parent ~= owner) or nil, true
	return l
end








local RING = 3
local function addLights(f, key, edge, out, ...)
	local list = byKey(hostOf(f) or f, key)
	local made = {}
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region then
			local rec = { psRegion = region, psOwner = f, psKey = key, psEdgeOnly = edge or nil, psOut = out }
			list[#list + 1] = rec
			made[#made + 1] = rec
		end
	end
	return made
end
function P.Light(f, key, ...) return addLights(f, key, false, nil, ...) end
function P.LightEdge(f, key, ...) return addLights(f, key, true, nil, ...) end
function P.LightRing(f, key, ...) return addLights(f, key, true, RING, ...) end






function P.LightEach(f, key, fn, ring)
	local list = byKey(hostOf(f) or f, key)
	local rec = { psEach = fn, psOwner = f, psKey = key, psOut = ring and RING or nil, psMade = setmetatable({}, { __mode = "k" }) }
	list[#list + 1] = rec
	return rec
end





local memo = { lighting = 0, at = {}, opaque = {} }
local function opaque(f)
	if memo.at[f] == memo.lighting then return memo.opaque[f] end
	local p = f.GetParent and f:GetParent()
	local v = not (f.GetAlpha and f:GetAlpha() <= 0.001) and (p == nil or opaque(p))
	memo.at[f], memo.opaque[f] = memo.lighting, v
	return v
end
local function showing(region)
	if region.IsVisible and not region:IsVisible() then return false end
	if region.GetAlpha and region:GetAlpha() <= 0.001 then return false end
	local p = region.GetParent and region:GetParent()
	return p == nil or opaque(p)
end


local function shownBy(b, make)
	if not rawget(b, "psRegion") then return b end
	local l = rawget(b, "Frame")
	if not l and make then
		l = lightFrame(b)
		b.Frame = l
	end
	return l
end







local NONE = {}
function P.LightUp(owner, key)
	if not owner then return 0 end
	local old = rawget(owner, "psLitList") or NONE
	local lit = rawget(owner, "psLitSpare")
	if not lit or lit == old then lit = {} end
	for i = #lit, 1, -1 do lit[i] = nil end
	local stamp = (rawget(owner, "psLitStamp") or 0) + 1
	owner.psLitStamp = stamp
	local list = key and rawget(owner, "psByKey") and owner.psByKey[key]
	memo.lighting = memo.lighting + 1
	for _, b in ipairs(list or NONE) do
		local each = rawget(b, "psEach")
		if each then
			local ok, parts = pcall(each)
			if not ok then report(parts) end
			for _, region in ipairs(ok and type(parts) == "table" and parts or NONE) do
				if showing(region) then
					local l = b.psMade[region]
					if not l then
						l = lightFrame({ psRegion = region, psOwner = b.psOwner, psKey = key, psEdgeOnly = true, psOut = b.psOut })
						b.psMade[region] = l
					end
					lit[#lit + 1] = l
				end
			end
		elseif not rawget(b, "psRegion") or showing(b.psRegion) then
			lit[#lit + 1] = shownBy(b, true)
		end
	end
	for _, l in ipairs(lit) do l.psLitStamp = stamp end
	for _, l in ipairs(old) do
		if l.psLitStamp ~= stamp then
			l.psLit = nil
			hotspotEdge(l, false)
		end
	end
	for _, l in ipairs(lit) do
		l.psLit = true
		hotspotEdge(l, false)
	end
	owner.psLitList, owner.psLitSpare = lit, old ~= NONE and old or nil
	return #lit
end










local BAND_PAD, PICKER_W, PICKER_H, PICKER_GAP = 20, 220, 28, 14
local LINE_GAP, LINE_H, STATE_GAP, BAND_SIDE = 10, 15, 40, 24
local PLAY_GAP, PLAY_UNDER, PLAY_H = 16, 8, 22
P.BAND_PAD, P.PICKER_H, P.PICKER_GAP, P.LINE_GAP, P.LINE_H, P.STATE_GAP = BAND_PAD, PICKER_H, PICKER_GAP, LINE_GAP, LINE_H, STATE_GAP
P.PLAY_UNDER, P.PLAY_H, P.BAND_SIDE = PLAY_UNDER, PLAY_H, BAND_SIDE

local bands = setmetatable({}, { __mode = "k" })




local function shownIn(region, f)
	if region.GetAlpha and region:GetAlpha() <= 0.001 then return false end
	local r = region
	while r and r ~= f do
		if r.IsShown and not r:IsShown() then return false end
		r = r.GetParent and r:GetParent()
	end
	return true
end






local function hostHeight(f, h, slot)
	local host, O = hostOf(f), UI.Options
	if not (host and O and O.frame) then return end
	h = P.Snap(host, tonumber(h) or 0)
	local s = rawget(O.frame, "PreviewSlot")
	if s and rawget(s, "psHost") == host then
		if slot then W.ShellPreview(O.frame, host, h) end
	else
		host:SetHeight(max(1, h))
	end
end





local function bandAgain(f)
	if not f:IsVisible() then
		f.psDirty = true
		return
	end
	if not f.psWidth then return end
	hostHeight(f, f:Layout(f.psWidth, f.psRoom), true)
end
P.Again = bandAgain



local function choicesOf(pick)
	local list = pick.choices
	if type(list) == "function" then list = list() end
	return list or {}
end

local function pickerLabel(f)
	local pick, cur = f.psPick, f.psPick.get()
	for _, c in ipairs(choicesOf(pick)) do
		if c.value == cur then return c.label end
	end
	return ""
end

local function newPicker(f)
	local b = CreateFrame("Button", nil, f)
	b:SetSize(PICKER_W, PICKER_H)
	Theme.Skin(b, "dropdown")
	b.Label = W.Text(b, "label", "text")
	b.Label:SetPoint("LEFT", b, "LEFT", 10, 0)
	b.Label:SetPoint("RIGHT", b, "RIGHT", -26, 0)
	b.Arrow = W.Tex(b, "ARTWORK", "chevron-down", "textDim")
	b.Arrow:SetSize(12, 12)
	b.Arrow:SetPoint("RIGHT", b, "RIGHT", -9, 0)
	b:SetScript("OnClick", function(self)
		if W.MenuShown(self) then return W.HideMenu() end
		local pick, items = f.psPick, {}
		local cur = pick.get()
		for i, c in ipairs(choicesOf(pick)) do
			items[i] = { text = c.label, checked = c.value == cur, onClick = function()
				pick.set(c.value)
				bandAgain(f)
			end }
		end
		W.ShowMenu(self, items, { minWidth = PICKER_W, point = "TOP", relPoint = "BOTTOM", current = true })
	end)
	return b
end





















function P.Band(parent, opts)
	opts = opts or {}
	local f = CreateFrame("Frame", nil, parent)
	bands[f] = true
	f.Ground = W.Fill(f, "bg", "BACKGROUND", -8)
	if opts.picker then
		f.psPick = opts.picker
		f.Picker = newPicker(f)
	end
	f.Hint = W.Text(f, "label", "textMuted")
	f.Hint:SetJustifyH("CENTER")
	f.Hint:Hide()
	if opts.play then
		f.Play = W.Button(f, opts.playLabel or L["Play"], opts.play, { height = PLAY_H })
		f.Play:SetWidth(math.ceil(W.TextWidth(f.Play.Label)) + 32)
		f.Play:SetFrameLevel(f:GetFrameLevel() + 30)
	end
	f.psWatch = opts.watch


	f.psFitNote = opts.fitNote ~= false
	function f:Hot(region, key) return P.Hot(self, region, key) end
	function f:Light(key, ...) return P.Light(self, key, ...) end
	function f:LightEdge(key, ...) return P.LightEdge(self, key, ...) end
	function f:LightRing(key, ...) return P.LightRing(self, key, ...) end
	function f:LightEach(key, fn, ring) return P.LightEach(self, key, fn, ring) end
	function f:TrueScale() return P.TrueScale(self) end
	function f:Label(text)
		local fs = W.Text(self, "label", "textMuted")
		fs:SetJustifyH("CENTER")
		fs:SetText(text)
		return fs
	end
	f:SetScript("OnShow", function(self)
		if self.psDirty and self.psWidth then self:Layout(self.psWidth, self.psRoom) end
	end)



	W.Painter(f.Ground, function()
		if f:IsVisible() and f.psWidth then hostHeight(f, f:Layout(f.psWidth, f.psRoom)) else f.psDirty = true end
	end, true)

	function f:Layout(width, room)
		self.psDirty = nil
		self:SetWidth(width)
		self.psWidth, self.psRoom = width, room
		local pick, play = rawget(self, "Picker"), rawget(self, "Play")
		if pick then pick.Label:SetText(pickerLabel(self)) end
		local w, h, place, labels
		if type(self.Content) == "function" then


			local tall = room and (room - 2 * BAND_PAD - (pick and (PICKER_H + PICKER_GAP) or 0)) or nil
			local ok, a, b, c, d = pcall(self.Content, self, width, tall)
			if ok then w, h, place, labels = a, b, c, d else report(a) end
		end
		local y = BAND_PAD
		if pick then
			pick:ClearAllPoints()
			pick:SetPoint("TOP", self, "TOPLEFT", P.Snap(self, width / 2), -y)
			y = y + PICKER_H + PICKER_GAP
		end
		local hint
		if not (w and h and place) then

			if play then play:Hide() end
			hint = L["Not loaded"]
		else



			local below = (labels and (LINE_GAP + LINE_H) or 0) + BAND_PAD
			local k = min(1, (width - 2 * BAND_SIDE) / max(1, w))
			if room then k = min(k, (room - y - below) / max(1, h)) end
			if k < 0.995 and room then k = min(k, (room - y - below - LINE_GAP - LINE_H) / max(1, h)) end
			k = max(0.05, k)
			if k >= 0.995 then k = 1 end
			self.psFit = k
			local left = floor((width - w * k) / 2 + 0.5)
			place(left, y, k)
			local foot = y + h * k
			if play then


				play:Show()
				play:ClearAllPoints()
				local pw = play:GetWidth()
				if left + w * k + PLAY_GAP + pw <= width - 16 then
					play:SetPoint("BOTTOMLEFT", self, "TOPLEFT", P.Snap(self, left + w * k + PLAY_GAP), -P.Snap(self, foot))
				else
					play:SetPoint("TOPRIGHT", self, "TOPLEFT", P.Snap(self, left + w * k), -P.Snap(self, foot + PLAY_UNDER))
					foot = foot + PLAY_UNDER + PLAY_H
				end
			end
			y = foot
			if labels then
				for _, l in ipairs(labels) do
					l[1]:ClearAllPoints()
					l[1]:SetPoint("TOP", self, "TOPLEFT", P.Snap(self, left + l[2] * k), -P.Snap(self, y + LINE_GAP))
				end
				y = y + LINE_GAP + LINE_H
			end
			if k < 1 and self.psFitNote then
				hint = string.format(L["Shown at %d%% to fit"], floor(k * 100 + 0.5))
			else
				local host = hostOf(self)
				if host and (host.psHotspots or 0) > 0 and not hintDismissed() then hint = L["Click a part of the preview to find its settings."] end
			end
		end
		self.Hint:SetShown(hint ~= nil)
		if hint then
			self.Hint:SetText(hint)
			self.Hint:ClearAllPoints()
			self.Hint:SetPoint("TOP", self, "TOPLEFT", P.Snap(self, width / 2), -P.Snap(self, y + LINE_GAP))
			y = y + LINE_GAP + LINE_H
		end
		y = y + BAND_PAD
		self.psHeight = y
		self:SetHeight(y)


		for _, b in ipairs(rawget(self, "psSpots") or {}) do b:SetShown(shownIn(b.psSpot, self)) end
		return y
	end
	return f
end


function P.IsBand(f) return f ~= nil and bands[f] == true end



local LIVE_SCENE = {
	["guideWindow.bgOpacity"] = "ground", ["guideWindow.bgColor"] = "ground", ["ui.opacity"] = "alpha",
}





ns.On("SETTING_CHANGED", function(path)
	local live = ns.SettingLive()
	if type(path) == "string" and path ~= "" then
		if live and Theme.LivePaints(path) then return end
		if not live and Theme.IsLook(path) then return end
	end
	local scene = live and LIVE_SCENE[path]
	for f in pairs(bands) do
		local watch = f.psWatch
		if watch and prefixMatch(watch, path) then
			local copy = scene and rawget(f, "Scene") and f.Scene.Copy
			if copy and f:IsVisible() then
				if scene == "ground" then copy.ApplyGround() else copy.ApplyAlpha(false) end
				f.psDirty = true
			elseif f:IsVisible() and f.psWidth then
				hostHeight(f, f:Layout(f.psWidth, f.psRoom))
			else
				f.psDirty = true
			end
		end
	end
end)



function P.HintGone()
	for f in pairs(bands) do
		if not f:IsVisible() then
			f.psDirty = true
		elseif not hostOf(f) and f.psWidth then
			f:Layout(f.psWidth, f.psRoom)
		end
	end
	local O = UI.Options
	if O and O.Relayout then O.Relayout() end
end


















local MAP_W, MAP_H, ADT = 1002, 668, 1600 / 3
local HERO_SCENE = {
	zone = 1429, frame = { left = 1535.417, right = -1935.417, top = -7939.583, bottom = -10254.166 },
	crop = { 382, 377, 488, 186 },
	player = { 530, 469 }, ahead = { 548, 471 },

	tiles = { { 32, 49, 204494 }, { 32, 50, 204495 }, { 33, 49, 204534 }, { 33, 50, 204535 } },
	walk = { { 512, 468 }, { 548, 471 }, { 560, 492 }, { 565, 503 } },
	target = { 565, 503 }, area = 56,
	steps = { { 600, 466 }, { 656, 446 }, { 672, 500 } },
	card = { 605, 480 },
}
P.HERO_SCENE = HERO_SCENE


local MM, MM_YARDS, MM_BLOCK, MAP_GAP, SHADE = 140, 466.6667, 150, 48, 26
local MM_TILE = 160
local RING, RING_CX, RING_CY, RING_TOP = "Interface\\Minimap\\UI-Minimap-Border", 168.5, 106.5, 30
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
P.MM, P.MM_YARDS = MM, MM_YARDS



function P.HeroWorld(mx, my, scene)
	local Z = (scene or HERO_SCENE).frame
	return Z.top + my / MAP_H * (Z.bottom - Z.top), Z.left + mx / MAP_W * (Z.right - Z.left)
end



local function gradient(t, dir, r, g, b, a0, a1)
	if t.SetGradient and CreateColor then
		t:SetGradient(dir, CreateColor(r, g, b, a0), CreateColor(r, g, b, a1))
	else
		t:SetVertexColor(r, g, b, (a0 + a1) / 2)
	end
end



function P.InnerShade(frame, reach, strength)
	local over = CreateFrame("Frame", nil, frame)
	over:SetAllPoints(frame)
	local sides = {}
	for _, s in ipairs({ { "TOPLEFT", "TOPRIGHT", "h" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "h" }, { "TOPLEFT", "BOTTOMLEFT", "w" }, { "TOPRIGHT", "BOTTOMRIGHT", "w" } }) do
		local t = over:CreateTexture(nil, "ARTWORK")
		t:SetTexture(Theme.Media("white"))
		t:SetPoint(s[1], over, s[1], 0, 0)
		t:SetPoint(s[2], over, s[2], 0, 0)
		if s[3] == "h" then t:SetHeight(reach) else t:SetWidth(reach) end
		sides[#sides + 1] = t
	end
	W.Painter(over, function()
		local r, g, b = Theme.Color("scrim")
		gradient(sides[1], "VERTICAL", r, g, b, 0, strength)
		gradient(sides[2], "VERTICAL", r, g, b, strength, 0)
		gradient(sides[3], "HORIZONTAL", r, g, b, strength, 0)
		gradient(sides[4], "HORIZONTAL", r, g, b, 0, strength)
	end)
	return over
end




function P.SharpArt(parent, w, h, cx, cy, ground, zone)
	local ZA = UI.ZoneArt
	if not (ZA and ZA.Create) then return nil end
	local art = ZA.Create(parent, w, h, ground or "scrim")
	art:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
	for _, k in ipairs({ "Fade", "Top", "Rule" }) do
		local r = rawget(art, k)
		if r then r:Hide() end
	end
	art.psZoom = 1 / max(w / MAP_W, h / MAP_H)
	art.psDesat, art.psFocusY, art.psW, art.psH = 0.1, h / 2, w, h
	local ok, err = pcall(ZA.Paint, art, zone or HERO_SCENE.zone, cx / MAP_W * 100, cy / MAP_H * 100, 1)
	if not ok then report(err) end
	return art
end








function P.MapHero(f, scene, mapLabel)
	scene = scene or HERO_SCENE
	local h = {}
	local cx0, cy0, cw, ch = unpack(scene.crop)
	local box = CreateFrame("Frame", nil, f)
	box:SetSize(cw + MAP_GAP + MM_BLOCK, ch)
	h.box = box

	local map = CreateFrame("Frame", nil, box)
	map:SetSize(cw, ch)
	map:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
	if map.SetClipsChildren then map:SetClipsChildren(true) end
	h.Art = P.SharpArt(map, cw, ch, cx0 + cw / 2, cy0 + ch / 2, nil, scene.zone)
	if not h.Art then W.Fill(map, "panel", "BACKGROUND", -6) end
	local base = h.Art and h.Art.Over and h.Art.Over:GetFrameLevel() or map:GetFrameLevel() + 3
	P.InnerShade(map, SHADE, 0.6):SetFrameLevel(base + 1)
	local R = ns.RouteLines
	if R and R.NewCanvas then
		h.World = R.NewCanvas(CreateFrame("Frame", nil, map))
		h.World:SetAllPoints(map)
		h.World:SetFrameLevel(base + 2)
	end
	h.Layer = CreateFrame("Frame", nil, map)
	h.Layer:SetAllPoints(map)
	h.Layer:SetFrameLevel(base + 4)
	h.Me = h.Layer:CreateTexture(nil, "OVERLAY")
	h.Me:SetTexture("Interface\\WorldMap\\WorldMapArrow")
	local edge = CreateFrame("Frame", nil, map)
	edge:SetAllPoints(map)
	edge:SetFrameLevel(base + 8)
	W.Painter(edge, function(self)
		local r, g, b, a = Theme.Wash("border")
		Theme.Border(self, r, g, b, min(1, (a or 0.1) * 1.8))
	end)
	h.Map = map

	local mm = CreateFrame("Frame", nil, box)
	mm:SetSize(MM, MM)
	mm:SetPoint("CENTER", box, "TOPLEFT", cw + MAP_GAP + MM_BLOCK / 2, -ch / 2)
	if mm.CreateMaskTexture then
		local mask = mm:CreateMaskTexture()
		mask:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(mm)
		h.Tiles = {}

		local wx, wy = P.HeroWorld(scene.player[1], scene.player[2], scene)
		local gx, gy = 32 - wy / ADT, 32 - wx / ADT
		for i, t in ipairs(scene.tiles) do
			local tex = mm:CreateTexture(nil, "BACKGROUND")
			tex:SetTexture(t[3])
			tex:SetSize(MM_TILE, MM_TILE)
			tex:SetPoint("TOPLEFT", mm, "CENTER", (t[1] - gx) * MM_TILE, -(t[2] - gy) * MM_TILE)
			tex:AddMaskTexture(mask)
			h.Tiles[i] = tex
		end
		h.Mask = mask
	end
	h.MmArrow = mm:CreateTexture(nil, "ARTWORK")
	h.MmArrow:SetTexture("Interface\\Minimap\\MinimapArrow")
	h.MmArrow:SetSize(32, 32)
	h.MmArrow:SetPoint("CENTER", mm, "CENTER", 0, 0)
	if R and R.NewCanvas then
		h.MmCanvas = R.NewCanvas(CreateFrame("Frame", nil, mm))
		h.MmCanvas:SetAllPoints(mm)
		h.MmCanvas:SetFrameLevel(mm:GetFrameLevel() + 2)
	end
	h.MmLayer = CreateFrame("Frame", nil, mm)
	h.MmLayer:SetAllPoints(mm)
	h.MmLayer:SetFrameLevel(mm:GetFrameLevel() + 4)
	local ringFrame = CreateFrame("Frame", nil, mm)
	ringFrame:SetFrameLevel(mm:GetFrameLevel() + 8)
	ringFrame:SetAllPoints(mm)

	h.Ring = ringFrame:CreateTexture(nil, "OVERLAY")
	h.Ring:SetTexture(RING)
	h.Ring:SetTexCoord(0, 1, RING_TOP / 256, 1)
	h.Ring:SetSize(256, 256 - RING_TOP)
	h.Ring:SetPoint("TOPLEFT", mm, "CENTER", -RING_CX, RING_CY - RING_TOP)
	h.Minimap = mm
	local labels = { mapLabel or f:Label(L["World map"]), f:Label(L["Minimap"]) }
	local facing = math.atan2(-(scene.ahead[1] - scene.player[1]), -(scene.ahead[2] - scene.player[2]))
	h.Facing = facing
	function h.Size()
		local t = f:TrueScale()
		h.Me:SetSize(32 * t, 32 * t)
		h.Me:ClearAllPoints()
		h.Me:SetPoint("CENTER", h.Layer, "TOPLEFT", scene.player[1] - cx0, -(scene.player[2] - cy0))
		if h.Me.SetRotation then h.Me:SetRotation(facing) end
		if h.MmArrow.SetRotation then h.MmArrow:SetRotation(facing) end
		return cw + MAP_GAP + MM_BLOCK, ch, { { labels[1], cw / 2 }, { labels[2], cw + MAP_GAP + MM_BLOCK / 2 } }
	end
	function h.Place(left, top, k)
		box:SetScale(k)
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", f, "TOPLEFT", P.Snap(f, left) / k, -P.Snap(f, top) / k)
	end
	return h
end






local LINE_ROOM = LINE_GAP + LINE_H + LINE_GAP



local function hostFor(win, view, t)
	local host = rawget(view, "PreviewHost")
	if host then return host end
	host = CreateFrame("Frame", nil, W.ShellPreviewSlot(win))
	if host.SetClipsChildren then host:SetClipsChildren(true) end
	host.psIsHost = true
	host.Hotspot = function(self, region, key) return P.Hotspot(self, region, key) end
	view.PreviewHost = host
	hosts[host] = true
	local ok, f = pcall(t.preview, host)
	if not ok then
		report(f)
		f = nil
	end
	host.Frame = f
	if f then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)

		if rawget(f, "Hotspot") == nil then f.Hotspot = function(self, region, key) return P.Hotspot(self, region, key) end end
	end

	host.Line = W.Text(host, "label", "textMuted")
	host.Line:SetJustifyH("CENTER")
	host.Line:Hide()
	host:Hide()
	return host
end








function P.Place(win, view, t, width, room, fresh)
	if not (t and t.preview) or view.empty then
		W.ShellPreview(win, nil)
		return
	end
	local host = hostFor(win, view, t)
	local f = host.Frame
	if not f then
		W.ShellPreview(win, nil)
		return
	end
	local maxH = max(1, floor(room * MAX))
	f:SetScale(1)
	if bands[f] then
		host.Line:Hide()
		local ok, h
		if fresh and f:IsVisible() and not f.psDirty and f.psWidth == width and f.psRoom == maxH and f.psHeight then
			ok, h = true, f.psHeight
		else
			ok, h = pcall(f.Layout, f, width, maxH)
		end
		if not ok then
			report(h)
			h = 0
		end
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
		f:Show()
		W.ShellPreview(win, host, P.Snap(host, tonumber(h) or 0))
		return
	end
	local function layout(w)
		local ok, h = pcall(f.Layout, f, w)
		if not ok then
			report(h)
			h = 0
		end
		return tonumber(h) or 0
	end
	local cap = f.caption
	if type(cap) == "function" then cap = cap() end
	if cap == "" then cap = nil end
	local hint = (host.psHotspots or 0) > 0 and not hintDismissed()
	local line = (cap or hint) and LINE_ROOM or 0
	local h, scale = layout(width), 1
	if h > maxH - line then


		line = LINE_ROOM
		scale = (maxH - line) / h
		h = layout(width / scale)
		scale = min(scale, (maxH - line) / max(1, h))
	end
	f:SetScale(scale)
	f:SetWidth(width / scale)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
	f:Show()
	local shown = h * scale
	local text = cap
	if scale < 0.995 then
		local fit = string.format(L["Shown at %d%% to fit"], floor(scale * 100 + 0.5))
		text = cap and (cap .. "  \194\183  " .. fit) or fit
	elseif not cap and hint then
		text = L["Click a part of the preview to find its settings."]
	end
	host.Line:SetShown(text ~= nil)
	if text then
		host.Line:SetText(text)
		host.Line:ClearAllPoints()
		host.Line:SetPoint("TOP", host, "TOPLEFT", P.Snap(host, width / 2), -P.Snap(host, shown + LINE_GAP))
	end
	W.ShellPreview(win, host, P.Snap(host, shown + (text and LINE_ROOM or 0)))
end




function P.Focus(view, key)
	local host = view and rawget(view, "PreviewHost")
	if not host then return end
	P.LightUp(host, host:IsShown() and key or nil)
	local f = host:IsShown() and host.Frame
	if not (key and f and type(f.Focus) == "function") then return end
	local ok, err = pcall(f.Focus, f, key)
	if not ok then report(err) end
end
