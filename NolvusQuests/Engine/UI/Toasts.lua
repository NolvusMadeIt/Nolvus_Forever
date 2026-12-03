
































local _, ns = nil, NolvusQuests
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L

local floor, max, min, type, ipairs, pairs, tonumber = math.floor, math.max, math.min, type, ipairs, pairs, tonumber

local TS = {}
UI.Toasts = TS

local KINDS = { "rare", "transport", "whilehere", "headsup" }
TS.KINDS = KINDS

local STACKED = { rare = true, transport = true, whilehere = true }
local DEFAULT_LINE = { "TOP", "TOP", 0, -72 }

local function look(extra)
	local t = { scale = 1, alpha = 1, enter = "slide", speed = 1, titleSize = 1, bodySize = 1, bgAlpha = 1, bg = false, border = false, borderSize = 0 }
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end

local DEFAULTS = {
	rare = look(),

	transport = look({ enter = "fade", linger = 6, point = false }),
	whilehere = { seconds = 8, point = false },



	headsup = look({ seconds = 0, place = "above", compact = false, pos = false }),

	classcard = { mode = "full", shine = true, glow = 1, stripe = 4, note = true, titleSize = 1, bodySize = 1 },
	stack = false, growth = "down", spacing = 8, max = 3, stackPoint = false,
}
ns.RegisterDefaults("toasts", DEFAULTS)

function TS.Get(kind, prop)
	local v = ns.Get("toasts." .. kind .. "." .. prop)
	if v == nil then
		local d = DEFAULTS[kind]
		v = type(d) == "table" and d[prop] or nil
	end
	return v
end

local function num(kind, prop, lo, hi)
	local d = DEFAULTS[kind]
	local v = tonumber(TS.Get(kind, prop)) or (type(d) == "table" and d[prop]) or 1
	return min(hi, max(lo, v))
end

function TS.Scale(kind) return num(kind, "scale", 0.4, 2.5) end
function TS.Alpha(kind) return num(kind, "alpha", 0.1, 1) end

local function rgba(v)
	if type(v) == "table" and tonumber(v[1]) then return v[1], v[2] or 0, v[3] or 0, tonumber(v[4]) or 1 end
	return nil
end





local attached = setmetatable({}, { __mode = "k" })
local dirty = setmetatable({}, { __mode = "k" })





local function ownGround(frame)
	local get = frame.psOwnGround
	if not get then return end
	local d = frame.psSkin
	local r, g, b = rgba(get("bg"))
	if r and d and d.bg and d.bg:IsShown() then d.bg:SetVertexColor(r, g, b, frame.psBgAlpha or Theme.GroundAlpha()) end
	local br, bg, bb, ba = rgba(get("border"))
	local size = floor(min(6, max(0, tonumber(get("borderSize")) or 0)) + 0.5)
	if br or size > 0 then
		if not br then br, bg, bb, ba = Theme.Color("windowBorder") end
		if size < 1 then
			local _, own = Theme.WindowBorder()
			size = own or 1
		end
		Theme.Border(frame, br, bg, bb, ba or 1, nil, size)
		for _, e in ipairs(frame.psBorder or {}) do e:Show() end
	end
end





function TS.PaintGround(frame, get)
	local k = min(1, max(0, tonumber(get("bgAlpha")) or 1))
	frame.psBgAlpha = k ~= 1 and Theme.GroundAlpha() * k or nil
	frame.psOwnGround, frame.psAfterPaint = get, ownGround
	Theme.Repaint(frame)

	if not frame.psSkin then ownGround(frame) end
end

local function paintGround(frame, kind)
	TS.PaintGround(frame, function(prop) return TS.Get(kind, prop) end)
end


local function paintAccents(frame, kind, list)
	if not list then return end
	local r, g, b = rgba(TS.Get(kind, "accent"))
	for _, region in ipairs(list) do
		if r then
			W.Uncolor(region)
			if region.SetTextColor then region:SetTextColor(r, g, b, 1) else region:SetVertexColor(r, g, b, 1) end
		else
			W.Color(region, "accent")
		end
	end
end



local CARDS = { headsup = true, classcard = true }




local function skinParts(t)
	local p = t.parts
	if not p then
		p = { titles = t.titles, bodies = t.bodies, accents = t.accents or {} }
		t.parts = p
	end
	return p
end

function TS.ApplyLook(frame, relayout)
	local t = frame and frame.psToast
	if not t then return end
	local kind = t.kind
	if Theme.SetFontScale and not t.shared then
		local tk, bk = num(kind, "titleSize", 0.6, 2), num(kind, "bodySize", 0.6, 2)
		for _, fs in ipairs(t.titles) do Theme.SetFontScale(fs, tk) end
		for _, fs in ipairs(t.bodies) do Theme.SetFontScale(fs, bk) end
	end
	if t.shared then

		frame:SetScale(frame.psFit or 1)
		frame.psBgAlpha = nil
		Theme.Repaint(frame)
		if frame:IsShown() and not Anim.IsRunning(frame, "alpha") then frame:SetAlpha(1) end
	elseif not t.inline then


		if not t.noScale or t.sandbox then frame:SetScale(frame.psBandScale or TS.Scale(kind) * (frame.psFit or 1)) end
		paintGround(frame, kind)
		paintAccents(frame, kind, t.accents)
		if frame:IsShown() and not Anim.IsRunning(frame, "alpha") then frame:SetAlpha(TS.Alpha(kind)) end
	end
	if relayout and t.relayout then t.relayout(frame) end

	local hook = CARDS[kind] and "card" or "toast"
	if Theme.SkinHooks and Theme.SkinHooks(hook) then Theme.SkinHook(hook, frame, kind, skinParts(t)) end
end

local function refresh(frame, relayout)
	local t = frame.psToast
	if t.sandbox and not frame:IsVisible() then
		dirty[frame] = true
		return
	end
	TS.ApplyLook(frame, relayout)
end





local line, anchor = {}, nil

local function stackOn() return ns.Get("toasts.stack") and true or false end
function TS.Stacked(kind) return STACKED[kind] and stackOn() or false end
function TS.Line() return line end

local function placeAnchor()
	local p = ns.Get("toasts.stackPoint")
	if type(p) ~= "table" or type(p[1]) ~= "string" then p = DEFAULT_LINE end
	anchor:ClearAllPoints()
	anchor:SetPoint(p[1], UIParent, p[2] or p[1], tonumber(p[3]) or 0, tonumber(p[4]) or 0)
end


function TS.StackAnchor()
	if not anchor then
		anchor = CreateFrame("Frame", "NolvusQuestsToastLine", ns.UIParent)
		anchor:SetSize(320, 8)
		placeAnchor()
	end
	return anchor
end

local function lineIndex(frame)
	for i, f in ipairs(line) do if f == frame then return i end end
	return nil
end



local function hang(list, from, up, gap)
	local prev
	for _, f in ipairs(list) do
		f.psGrowUp = up or nil
		local s = f:GetScale()
		if s <= 0 then s = 1 end
		if up then
			if prev then Anim.Anchor(f, "BOTTOM", prev, "TOP", 0, gap / s) else Anim.Anchor(f, "BOTTOM", from, "BOTTOM", 0, 0) end
		else
			if prev then Anim.Anchor(f, "TOP", prev, "BOTTOM", 0, -gap / s) else Anim.Anchor(f, "TOP", from, "TOP", 0, 0) end
		end
		prev = f
	end
end

local function spacing() return min(60, max(0, tonumber(ns.Get("toasts.spacing")) or 8)) end
local function growsUp() return ns.Get("toasts.growth") == "up" end

local function layoutLine()
	if not stackOn() or #line == 0 then return end
	hang(line, TS.StackAnchor(), growsUp(), spacing())
end


local function trim()
	local most = floor(min(5, max(1, tonumber(ns.Get("toasts.max")) or 3)))
	while #line > most do
		local oldest = table.remove(line, 1)
		local t = oldest.psToast
		if t and t.hide then t.hide(oldest) else oldest:Hide() end
	end
end

local function join(frame)
	if not TS.Stacked(frame.psToast.kind) or lineIndex(frame) then return end
	line[#line + 1] = frame
	trim()
	layoutLine()
end

local function leave(frame)
	local i = lineIndex(frame)
	if not i then return end
	table.remove(line, i)
	frame.psGrowUp = nil
	layoutLine()
end



local function restack()
	if stackOn() then
		if anchor then placeAnchor() end
		for frame, kind in pairs(attached) do
			if STACKED[kind] and not frame.psToast.sandbox and frame:IsShown() and not lineIndex(frame) then line[#line + 1] = frame end
		end
		trim()
		layoutLine()
		return
	end
	local was = line
	line = {}
	for _, f in ipairs(was) do
		f.psGrowUp = nil
		if f.psOwnPlace then f.psOwnPlace() end
	end
end



function TS.Place(kind, frame, own)
	frame.psOwnPlace = own
	if not TS.Stacked(kind) or not frame.psToast then
		frame.psGrowUp = nil
		return false
	end
	if not lineIndex(frame) then
		line[#line + 1] = frame
		trim()
	end
	layoutLine()
	return true
end

function TS.Attach(kind, frame, opts)
	opts = opts or {}
	frame.psToast = {
		kind = kind, titles = opts.titles or {}, bodies = opts.bodies or {}, accents = opts.accents,
		relayout = opts.relayout, hide = opts.hide, sandbox = opts.sandbox and true or false,
		noScale = opts.noScale, inline = opts.inline, shared = opts.shared,
	}
	attached[frame] = kind
	if opts.sandbox then
		frame:HookScript("OnShow", function(self)
			if dirty[self] then
				dirty[self] = nil
				TS.ApplyLook(self, true)
			end
		end)
	elseif STACKED[kind] then
		frame:HookScript("OnShow", join)
		frame:HookScript("OnHide", leave)
	end
	TS.ApplyLook(frame)
end





local function speedOf(kind) return num(kind, "speed", 0.25, 4) end

local function sharedLook(frame) return frame.psToast and frame.psToast.shared end




function TS.Enter(kind, frame, dy, dur, fromAlpha, alphaDur)
	local shared = sharedLook(frame)
	local style = not shared and TS.Get(kind, "enter") or "slide"
	local speed = shared and 1 or speedOf(kind)
	local a = shared and 1 or TS.Alpha(kind)
	dur = (dur or Anim.BASE) / speed
	alphaDur = (alphaDur or dur * speed) / speed
	if frame.psGrowUp then dy = -dy end
	if style == "none" then
		if frame.psAnchor then Anim.To(frame, "offset", 0, 0, 0) end
		Anim.To(frame, "alpha", a, a, 0)
	elseif style == "fade" then
		if frame.psAnchor then Anim.To(frame, "offset", 0, 0, 0) end
		Anim.To(frame, "alpha", fromAlpha or 0, a, alphaDur, "out")
	else
		Anim.To(frame, "alpha", fromAlpha or 0, a, alphaDur, "out")
		if frame.psAnchor then Anim.To(frame, "offset", dy, 0, dur, "out") end
	end
end


function TS.Leave(kind, frame, dy, dur, done)
	local shared = sharedLook(frame)
	local style = not shared and TS.Get(kind, "enter") or "slide"
	dur = (dur or Anim.FAST) / (shared and 1 or speedOf(kind))
	if frame.psGrowUp then dy = -dy end
	if style == "none" then
		Anim.To(frame, "alpha", 0, 0, 0, nil, done)
		return
	end
	if style ~= "fade" and frame.psAnchor then Anim.To(frame, "offset", 0, dy, dur, "out") end
	Anim.To(frame, "alpha", frame:GetAlpha(), 0, dur, "out", done)
end





ns.On("SETTING_CHANGED", function(path)
	if path ~= "" and path ~= "toasts" and path:sub(1, 7) ~= "toasts." then return end
	local kind, prop = path:match("^toasts%.([^.]+)%.?(.*)$")
	if kind and type(DEFAULTS[kind]) == "table" then
		if prop == "point" then return end
		for frame, k in pairs(attached) do
			if k == kind then refresh(frame, true) end
		end
		layoutLine()
	elseif kind == "stackPoint" then
		if anchor then placeAnchor() end
	elseif kind then
		restack()
	else
		for frame in pairs(attached) do refresh(frame, true) end
		if anchor then placeAnchor() end
		restack()
	end
end)


Theme.OnChanged(function()
	for frame in pairs(attached) do
		if not (Theme.LiveHidden and Theme.LiveHidden(frame)) then refresh(frame, false) end
	end
end)






function TS.MoverSpec()
	return {
		key = "toastLine", label = L["Alert line"],
		frame = function() return stackOn() and TS.StackAnchor() or nil end,
		enabled = stackOn,
		size = function() return 320, 60 end,
		get = function()
			local p = ns.Get("toasts.stackPoint")
			if type(p) ~= "table" or type(p[1]) ~= "string" then p = DEFAULT_LINE end
			return p[1], p[2] or p[1], tonumber(p[3]) or 0, tonumber(p[4]) or 0
		end,
		set = function(point, rel, x, y) ns.Set("toasts.stackPoint", { point, rel or point, floor((x or 0) + 0.5), floor((y or 0) + 0.5) }) end,
		reset = function() ns.Set("toasts.stackPoint", nil) end,
		keys = { "toasts.stackPoint" },
		settings = "toasts.stack",
	}
end

ns.OnLogin(function()
	local M = ns.Movers
	if M and M.Register then M.Register(TS.MoverSpec()) end
end)
