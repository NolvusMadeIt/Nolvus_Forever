
































local ADDON, ns = (...), NolvusQuests
local UI, Theme = ns.UI, ns.Theme
local L = ns.L
local format = string.format

local UC = {}
UI.UpdateCard = UC

UC.DELAY = 10
UC.FRESH = 120
UC.DAILY = 86400

local function U() return ns.Update end
local function CT() return UI.ClassToast end

local shownThisSession = false
local bannerHidden = false
local waiting = false
local loginDone = false






local function howTo()
	if U().HasClient() then return L["Nolvus Client can update it for you: open it, press Update, then restart the game or /reload."] end
	return L["Update it with the CurseForge app or Nolvus Client (or the zip from GitHub), then restart the game or /reload."]
end


function UC.Model(n)

	local m = { update = n.latest or "old", icon = Theme.Media("logo"), titleColor = "text", head = L["NOLVUSQUESTS UPDATE"], facts = L["Nolvus update"] }
	if n.kind == "old" then
		m.title = L["Check for a newer Nolvus"]
		m.giver = format(L["This Nolvus is %d weeks old: updates come often."], n.weeks)
	else
		m.title = format(L["Nolvus %s is out"], n.latest)
		if n.behind >= 2 then
			m.giver = format(L["You're on %s, %d updates behind: fixes for the quests and arrow issues players report are in the newer versions."], n.mine, n.behind)
		else
			m.giver = format(L["You're on %s."], n.mine)
		end
	end
	m.route = howTo()
	local latest = n.latest
	m.act = { label = L["What's new"], run = function() return UC.WhatsNew(latest) end }
	m.later = { label = L["Got it"], run = function() U().Snooze() end }
	return m
end



function UC.WhatsNew(version)
	if not UI.ShowCopy then return false end
	UI.ShowCopy(version and format(L["Nolvus %s: what's new"], version) or L["Nolvus releases"], U().ReleaseURL(version), {
		hint = L["The link is selected for you: copy it with Ctrl+C (Cmd+C on a Mac) and open it in your browser."],
	})
	return true
end





local function behind()
	local n = U().Notice()
	return n and n.kind == "behind" and n or nil
end





function UC.Wanted()
	local n = behind()
	if not n or shownThisSession or U().Snoozed() then return false end
	if ns.Get("update.card") then return true end
	return n.behind >= 2 and U().SinceShown() >= UC.DAILY
end


local function blocked()
	local C = ns.Compat
	if C.InCombat and C.InCombat() then return "combat" end
	if C.IsInInstance and C.IsInInstance() then return "instance" end
	local T = CT()
	if T and T.current and T.current.update == nil then return "card" end
	if U().SinceFirstRun() < UC.FRESH then return "fresh" end
	return nil
end


local hooked = false
local function shownWithWindow()
	local w = UI.GuideFrame and UI.GuideFrame.frame
	if hooked or not w then return end
	hooked = true
	w:HookScript("OnShow", function()
		local T = CT()
		local m = T and T.current
		if m and m.update and m.update ~= "old" and T.frame and T.frame:IsShown() then U().MarkShown(m.update) end
	end)
end


local function put(n)
	local T = CT()
	if not (T and T.ShowCard) then return false end
	local m = UC.Model(n)
	local on = T.ShowCard(m)
	if n.kind == "behind" then
		if on then
			U().MarkShown(n.latest)
		elseif T.current == m then
			shownWithWindow()
		end
	end
	return on
end




function UC.Show(force)
	local n = U().Notice()
	if force then
		if not n then return false end
		put(n)
		return CT().current ~= nil and CT().current.update ~= nil
	end
	if not UC.Wanted() then return false end
	if blocked() then
		waiting = true
		return false
	end
	waiting = false
	shownThisSession = true
	put(n)
	return true
end

local function retry()
	if not waiting then return end
	ns.After(1, function()
		if waiting then UC.Show() end
	end)
end






local function banner()
	local n = U().Notice()
	if not n then return nil end
	local strong = n.kind == "behind" and n.behind >= 2
	if not strong and (bannerHidden or not ns.Get("update.card")) then return nil end
	n.closable = not strong
	return n
end




local laidOut = ""
local function key(n)
	return n and (UC.BannerText(n) .. (n.closable and "|x" or "")) or ""
end

function UC.Banner()
	local n = banner()
	laidOut = key(n)
	return n
end

function UC.BannerText(n)
	if n.kind == "old" then return format(L["This Nolvus is %d weeks old: updates come often, check for a newer one."], n.weeks) end
	if n.behind >= 2 then return format(L["Nolvus %s is out: you're on %s, %d updates behind."], n.latest, n.mine, n.behind) end
	return format(L["Nolvus %s is out: you're on %s."], n.latest, n.mine)
end

function UC.DismissBanner()
	local n = banner()
	if n and n.closable then bannerHidden = true end
end



local function relayout()
	local GF = UI.GuideFrame
	if not (GF and GF.frame and GF.Layout and ns.IsLoggedIn()) or key(banner()) == laidOut then return end
	GF.Layout()
end





ns.OnLogin(function()
	ns.After(UC.DELAY, function()
		loginDone = true
		UC.Show()
		relayout()
	end)
end)



ns.On("UPDATE_KNOWN", function()
	relayout()
	if loginDone then ns.After(1, function() UC.Show() end) end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", retry)
ns.RegisterEvent("PLAYER_ENTERING_WORLD", retry)
ns.On("HEADS_UP_HIDDEN", retry)

ns.OnLogin(function()
	local left = UC.FRESH - U().SinceFirstRun()
	if left > 0 then ns.After(left + 1, function() retry() end) end
end)
ns.On("SETTING_CHANGED", function(path)
	if path == "update.card" then relayout() end
end)
