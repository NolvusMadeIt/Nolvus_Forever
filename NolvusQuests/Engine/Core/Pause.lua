






















local ADDON, ns = (...), NolvusQuests
local L = ns.L

local type, max = type, math.max





ns.RegisterDefaults("pause", { map = false, automation = false })


local ARMED_FOR = 2 * 60 * 60

local function readable(v)
	local C = ns.Compat
	if C and C.Readable then return C.Readable(v) end
	return v
end

local function deadOrGhost()
	if UnitIsGhost and readable(UnitIsGhost("player")) then return true end
	if UnitIsDeadOrGhost and readable(UnitIsDeadOrGhost("player")) then return true end
	return false
end


local function armedTooLong()
	local s = ns.CharState().pause
	return type(s) == "table" and s.state == "armed" and type(s.at) == "number" and ns.Now() - s.at > ARMED_FOR
end





local pending = false

local function evaluate()
	pending = false
	local state = ns.Paused()
	if not state then return end



	if state == "armed" and armedTooLong() then
		ns.SetPaused(false, "expired")
		return
	end
	if ns.PauseInside() then

		ns.SetPaused(true, "entered")
		return
	end
	if state == "armed" then return end

	if deadOrGhost() then return end
	ns.SetPaused(false, "left")
end

local function soon()
	if pending then return end
	pending = true
	if C_Timer and C_Timer.After then
		ns.After(0, evaluate)
	else
		evaluate()
	end
end

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function() soon() end)
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", function() soon() end)
ns.RegisterEvent("PLAYER_UNGHOST", function() soon() end)
ns.RegisterEvent("PLAYER_ALIVE", function() soon() end)






local function expireLater(at)
	if not (C_Timer and C_Timer.After) then return end
	ns.After(max(at + ARMED_FOR - ns.Now(), 0) + 1, function()
		local s = ns.CharState().pause
		if ns.Paused() ~= "armed" or type(s) ~= "table" or s.at ~= at then return end
		if armedTooLong() then
			ns.SetPaused(false, "expired")
		else
			expireLater(at)
		end
	end)
end

local function timeArmed()
	local s = ns.CharState().pause
	if ns.Paused() == "armed" and type(s) == "table" and type(s.at) == "number" then expireLater(s.at) end
end



ns.On("NOLVUSQUESTS_PAUSED", function(state)
	if state == "armed" then timeArmed() end
end)
ns.OnInit(timeArmed)









function ns.PauseHowToEnd()
	local key = GetBindingKey and GetBindingKey("NOLVUSQUESTS_PAUSE")
	if key == "" then key = nil end
	local named = key and GetBindingText and GetBindingText(key)
	if type(named) == "string" and named ~= "" then key = named end
	if key then return L["Press %s to resume, or open the guide window."]:format(key) end
	if ns.Get("maps.minimapButton") then return L["Right-click the minimap button and pick Pause to resume, or open the guide window."] end
	if ns.GamepadUI() then return L["Open the guide window to resume."] end
	return L["Type /nolvusquests resume, or open the guide window."]
end



ns.On("NOLVUSQUESTS_PAUSED", function(state, why)
	if state then
		if why ~= "hand" then return end
		local howTo = ns.PauseHowToEnd()
		ns.Print(L["Nolvus is paused: the arrow and the guide window step aside. It resumes by itself when you leave the dungeon alive."] .. " " .. howTo)
		local alerts = ns.Nav and ns.Nav.alerts
		if alerts and alerts.ShowNotice then alerts.ShowNotice(L["Nolvus is paused"], howTo, 10) end
		return
	end


	local back = ns.GuideShown()
	if why == "expired" then
		ns.Print(L["Paused for two hours without a dungeon: Nolvus resumed."])
	elseif why == "window" and not ns.Hidden() then

		ns.Print(L["Nolvus resumed: the guide window is back."])
	elseif not back then
		ns.Print(L["Nolvus resumed."])
	elseif why == "left" then
		ns.Print(L["Nolvus resumed: you are back out of the dungeon."])
	else
		ns.Print(L["Nolvus resumed: the arrow and the guide window are back."])
	end

	local alerts = ns.Nav and ns.Nav.alerts
	if alerts and alerts.HideNotice then alerts.HideNotice() end
end)







local function notPaused() ns.Print(L["Nolvus is not paused."]) end

ns.RegisterCommand("pause", function(rest)
	local arg = ((rest or ""):match("^%s*(%S*)") or ""):lower()
	if arg == "" then
		ns.TogglePaused("hand")
	elseif arg == "on" then
		if ns.Paused() then return ns.Print(L["Nolvus is already paused."]) end
		ns.SetPaused(true, "hand")
	elseif arg == "off" then
		if not ns.Paused() then return notPaused() end
		ns.SetPaused(false, "hand")
	else
		ns.Print(L["Usage: /nolvusquests pause [on | off]"])
	end
end, L["Pause the guide: the arrow and the guide window step aside, and it resumes by itself when you leave the dungeon alive (on, off)"], true)

ns.RegisterCommand("resume", function()
	if not ns.Paused() then return notPaused() end
	ns.SetPaused(false, "hand")
end, L["Resume a paused guide"], true)
