local ADDON, ns = ...
local Nav = ns.Nav
local L = ns.L

local type, floor, format, sqrt = type, math.floor, string.format, math.sqrt

local Alerts = {}
Nav.alerts = Alerts

ns.RegisterDefaults("nav", { alerts = true, alertBanner = true, alertSound = true, alertFlash = true })

local AT_DOCK = 30
local ON_BOARD = 20
local WINDOW = 5
local RADIUS = 120
local REPEAT = 120
local LINGER = 6
Alerts.AT_DOCK, Alerts.ON_BOARD, Alerts.RADIUS = AT_DOCK, ON_BOARD, RADIUS

local ARRIVES = {
	boat = L["Boat to %s"],
	zeppelin = L["Zeppelin to %s"],
	tram = L["Tram to %s"],
}
local SOUND = { boat = 566652, zeppelin = 566719, tram = 566056 }
Alerts.SOUND = SOUND

local alerted = {}

function Alerts.Due(seconds, lead)
	return type(seconds) == "number" and seconds <= lead and seconds > lead - WINDOW
end

function Alerts.Countdown(seconds)
	seconds = floor((seconds or 0) + 0.5)
	if seconds < 0 then seconds = 0 end
	return format("%d:%02d", floor(seconds / 60), seconds % 60)
end

local WIDTH, HEIGHT, PAD = 320, 56, 16
local DEFAULT_Y = -72
local banner

local function build()
	local Theme, W, Anim = ns.Theme, ns.Widgets, ns.Anim
	local f = CreateFrame("Frame", "NolvusTransitAlert", UIParent)
	f:SetSize(WIDTH, HEIGHT)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetPoint("TOP", UIParent, "TOP", 0, DEFAULT_Y)
	f.psLight = true
	Theme.Skin(f, "window")

	local head = CreateFrame("Frame", nil, f)
	head:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	head:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	f.Head = head
	f.Night = head:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.Night:SetTexture(Theme.Media("white"))
	f.Night:SetAllPoints(head)
	W.Painter(f.Night, function(t)
		t:SetShown(Theme.SkinKey() == "nolvus")
		local tr, tg, tb = Theme.Color("scrim")
		local br, bg, bb = Theme.Color("bg")
		if t.SetGradient and CreateColor then
			t:SetVertexColor(1, 1, 1, 1)
			t:SetGradient("VERTICAL", CreateColor(br, bg, bb, 1), CreateColor(tr, tg, tb, 1))
		else
			t:SetVertexColor(br, bg, bb, 1)
		end
	end)
	if W.Haze then f.Haze = W.Haze(head, { height = HEIGHT, sub = -6 }) end
	f.Band = Theme.Band(head, "BACKGROUND", -5)
	f.Band:SetAllPoints(head)
	f.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, HEIGHT - 2))

	f.Ring = W.Tex(head, "ARTWORK", "qol-ring", "place")
	f.Ring:SetSize(32, 32)
	f.Ring:SetPoint("LEFT", f, "LEFT", PAD, 0)
	f.Glyph = W.Tex(head, "OVERLAY", "icon-boat", "place")
	f.Glyph:SetSize(16, 16)
	f.Glyph:SetPoint("CENTER", f.Ring, "CENTER", 0, 0)

	W.Painter(f.Ring, function(t)
		local skin = Theme.SkinKey()
		if skin == "nolvus" then
			t:SetTexture(Theme.Media("qol-ring"))
			t:SetSize(32, 32)
			W.Color(t, "place")
			W.Color(f.Glyph, "place")
		else
			local size = skin == "halo" and 30 or 32
			t:SetTexture(Theme.Media("skin-ring"))
			t:SetSize(size * 60 / 48, size * 60 / 48)
			if skin == "halo" then W.Color(t, "accent") else W.Uncolor(t); t:SetVertexColor(0.78, 0.612, 0.243, 1) end
			W.Color(f.Glyph, "accent")
		end
	end)
	f.Title = W.Text(head, "title", "title")
	f.Title:SetPoint("BOTTOMLEFT", f.Ring, "RIGHT", 12, 1)
	f.Title:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
	f.Title:SetJustifyH("LEFT")
	f.Title:SetWordWrap(false)
	f.When = W.Text(head, "small", "textDim")
	f.When:SetPoint("TOPLEFT", f.Ring, "RIGHT", 12, -3)
	f.When:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
	f.When:SetJustifyH("LEFT")
	f.When:SetWordWrap(false)
	for _, fs in ipairs({ f.Title, f.When }) do
		W.Painter(fs, function(t)
			local r, g, b = Theme.Color("shade")
			t:SetShadowOffset(0, -1)
			t:SetShadowColor(r, g, b, 0.85)
		end)
	end

	f.Timer = W.ProgressLine(head, 2)
	f.Timer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	f.Timer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	if W.Rim then W.Rim(f, { height = HEIGHT }) end

	f:SetScript("OnMouseUp", function(self) self:Hide() end)
	f:SetScript("OnUpdate", ns.Safe(function(self)
		local left = self.arriveAt - GetTime()
		if left <= -LINGER then
			self:Hide()
			return
		end
		local shown = left > 0 and floor(left + 0.5) or 0
		if shown ~= self.lastShown then
			self.lastShown = shown
			self.When:SetText(left > 0 and format(self.whenFormat, Alerts.Countdown(left)) or L["Arriving now"])
		end
		W.SetProgress(self.Timer, left > 0 and left / self.total or 0, WIDTH - 2)
	end))
	f:Hide()
	f.Anim = Anim
	banner = f
	Alerts.banner = f
end

local function showBanner(title, whenFormat, seconds)
	if not (ns.Theme and ns.Widgets and ns.Anim) then return end
	if not banner then build() end
	banner.Title:SetText(title)
	banner.whenFormat = whenFormat
	banner.total = seconds > 0 and seconds or 1
	banner.arriveAt = GetTime() + seconds
	banner.lastShown = nil
	banner.When:SetText(format(whenFormat, Alerts.Countdown(seconds)))
	local wasShown = banner:IsShown()
	banner:Show()
	if not wasShown then banner.Anim.To(banner, "alpha", 0, 1, banner.Anim.FAST, "out") end
end
Alerts.ShowBanner = showBanner

---------------------------------------------------------------------------
-- Checking
---------------------------------------------------------------------------

local function alert(key, kind, title, whenFormat, seconds)
	local now = GetTime()
	local last = alerted[key]
	if last and now - last < REPEAT then return false end
	alerted[key] = now
	if ns.Get("nav.alertBanner") then showBanner(title, whenFormat, seconds) end
	if ns.Get("nav.alertSound") and PlaySoundFile then PlaySoundFile(SOUND[kind], "Master") end
	if ns.Get("nav.alertFlash") and FlashClientIcon then FlashClientIcon() end
	ns.Fire("NAV_TRANSIT_ALERT", kind, title, seconds)
	return true
end

local function yards(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 then return math.huge end
	local dx, dy = x1 - x2, y1 - y2
	return sqrt(dx * dx + dy * dy)
end

local function rideLeg()
	if not Nav.GetRoute then return nil end
	local legs, ci = Nav.GetRoute()
	local leg = type(legs) == "table" and ci and legs[ci]
	if leg and ARRIVES[leg.kind] then return leg end
	return nil
end

function Alerts.Check()
	if not ns.Get("nav.alerts") or not ns.GuideShown() or Nav.HandedOff() then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	local X = ns.Transit
	if type(X) ~= "table" then return false end
	local now = X.Now and X.Now() or (GetServerTime and GetServerTime()) or 0

	local ride = X.Riding and X.Riding(now)
	if type(ride) == "table" then
		if ARRIVES[ride.kind] and ride.dock and Alerts.Due(ride.arriveIn, ON_BOARD) then
			return alert(tostring(ride.route) .. ":" .. ride.dock, ride.kind,
				format(L["Arriving at %s"], ride.dock), L["Docks in %s"], ride.arriveIn)
		end
		return false
	end

	local leg = rideLeg()
	if not (leg and leg.from and X.NextArrival) then return false end
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	local from = leg.from
	if not pc or yards(pc, px, py, from.c, from.wx, from.wy) > RADIUS then return false end
	local id = type(leg.transport) == "table" and leg.transport.id or leg.transport
	if not id then return false end
	local arriveIn, _, timed = X.NextArrival(leg.kind, id, now, leg.side)
	if timed == false or not arriveIn or arriveIn <= 0 or not Alerts.Due(arriveIn, AT_DOCK) then return false end
	local T = Nav.travel
	local to = leg.to and ((T and T.PlaceName and T.PlaceName(leg.to)) or leg.to.name) or ""
	return alert(tostring(id) .. ":" .. tostring(leg.side or from.name or "?"), leg.kind,
		format(ARRIVES[leg.kind], to), L["Arrives in %s"], arriveIn)
end

function Alerts:Refresh() Alerts.Check() end
Nav.RegisterModule(Alerts)
ns.On("NAV_TRANSIT", function() Alerts.Check() end)

function Alerts.ShowSample()
	showBanner(format(ARRIVES.boat, L["Menethil Harbor"]), L["Arrives in %s"], AT_DOCK)
	if ns.Get("nav.alertSound") and PlaySoundFile then PlaySoundFile(SOUND.boat, "Master") end
end

if ns.RegisterOptions then
	local function off() return not ns.Get("nav.alerts") end
	local H = Nav.HandoffOption
	local function alerts()
		return H({ kind = "toggle", key = "nav.alerts", label = L["Transport alerts"],
			search = "boat, ship, zeppelin, tram, transport, departure, arrival, warning",
			help = L["Before your boat, zeppelin or tram comes in: 30 seconds ahead at the dock, 20 before the next stop on board. Never for lifts or in combat."] })
	end
	local ok, err = ns.RegisterOptions({
		page = L["Guide"], tab = L["Arrow & routes"], section = L["Along the route"],
		controls = {
			alerts(),
			H({ kind = "toggle", key = "nav.alertBanner", label = L["Show a banner"], disabled = off,
				help = L["A small card near the top of the screen with a countdown. Click it to dismiss."] }),
			H({ kind = "toggle", key = "nav.alertSound", label = L["Play the transport's sound"], disabled = off,
				help = L["The ship's bell, the zeppelin's horn or the tram, on the Master channel so you hear it with the game in the background."] }),
			H({ kind = "toggle", key = "nav.alertFlash", label = L["Flash the taskbar icon"], disabled = off,
				help = L["The game's icon flashes while the game is in the background."] }),
			{ kind = "button", button = L["Show"], label = L["Show a sample alert"], disabled = off,
				help = L["See the banner and hear the boat's bell."],
				onClick = function() Alerts.ShowSample() end },
		},
	})
	if not ok and geterrorhandler then geterrorhandler()(err) end
	ok, err = ns.RegisterOptions({ page = L["Quality of Life"], tab = L["Travel"], section = L["Along the route"], controls = { alerts() } })
	if not ok and geterrorhandler then geterrorhandler()(err) end
end
