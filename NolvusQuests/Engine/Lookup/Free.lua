


























local ADDON, ns = (...), NolvusQuests
local Lookup, L = ns.Lookup, ns.L
local Free = {}
ns.Free = Free

ns.RegisterDefaults("free", {


	pick = "balanced",
	hints = true,
	details = true,
})


Free.ORDERS = { "balanced", "near", "xp" }
local ORDER_AT = { balanced = 1, near = 2, xp = 3 }

Free.ADDON = "NolvusQuests_RoamMode"
Free.GUIDE = Lookup.GuideId("free", "log")

function Free.IsGuide(id) return id == Free.GUIDE end


function Free.State()
	local s = ns.CharState()
	local f = s.free
	if type(f) ~= "table" then
		f = {}
		s.free = f
	end
	if type(f.out) ~= "table" then f.out = {} end
	return f
end



function Free.IsBackTarget(id)
	return type(id) == "string" and Lookup.ParseGuideId(id) == nil
end

ns.On("TABS_CHANGED", function(list, active)
	local t = type(list) == "table" and list[active] or nil
	if t and Free.IsBackTarget(t.guideId) then Free.State().from = t.guideId end
end)

function Free.IsOn()
	local E = ns.Engine
	return E ~= nil and E.TabIds ~= nil and E.TabIds()[Free.GUIDE] == true
end


local door = {}

function Free.Load()
	if Free.Build then return true end
	local _, why = ns.Data.Pack(Free.ADDON)
	if not Free.Build then return nil, why or "missing" end
	return true
end

function Free.Say(why)
	ns.Print((why == "combat" and L["Free mode starts after combat."])
		or (why == "tabs" and L["Six tabs is the limit. Close one to open another."])
		or L["Free mode can't start: its folder NolvusQuests_RoamMode or the Codex is missing or turned off."])
end


local function via(name, ...)
	local ok, why = Free.Load()
	if not ok then
		Free.Say(why)
		return nil, why
	end
	if Free[name] ~= door[name] then return Free[name](...) end
	return nil, "missing"
end

function door.Start() return via("Start") end
function door.Toggle() return via("Toggle") end
function door.Stop() end
function door.ReturnTitle() return nil end

function door.Pinned()
	local f = ns.CharState().free
	return type(f) == "table" and f.pin or nil
end
function door.Pin(q, on) return via("Pin", q, on) end
function door.RowItems() return nil end
function door.Why() return nil end
function door.MenuItems()
	return { { text = L["Turn on Free mode"], icon = "icon-freemode", tip = L["Your own quests, planned for you: pick up what you like, Nolvus orders them and the arrow leads."],
		onClick = function() Free.Toggle() end } }
end
for k, fn in pairs(door) do Free[k] = fn end


function Free.Pick()
	local v = ns.Get("free.pick")
	if ORDER_AT[v] then return v end
	return ns.GetBaseDefault("free.pick")
end


function Free.NextPick(rule)
	local i = ORDER_AT[rule or Free.Pick()] or 1
	return Free.ORDERS[i % #Free.ORDERS + 1]
end

function Free.PickLabel(rule)
	return (rule == "balanced" and L["Balanced"]) or (rule == "xp" and L["Most XP a minute first"]) or L["Nearest first"]
end


function Free.PickRule(rule)
	return (rule == "balanced" and L["The best trip first: XP for the walk, quests started and stops shared."])
		or (rule == "xp" and L["The most XP for each minute of walking and work first."])
		or L["The quest you reach soonest first, its neighbours after it."]
end

function Free.SetPick(rule)
	ns.Set("free.pick", ORDER_AT[rule] and rule or ns.GetBaseDefault("free.pick"))
end

Lookup.RegisterPlanner("free", function()
	local ok, why = Free.Load()
	if not ok then return nil, why end
	return Free.Build()
end)

ns.RegisterCommand("free", function(arg)
	local ok, why = Free.Load()
	if not ok then return Free.Say(why) end
	Free.Command(arg)
end, L["Free mode: follow your own quests (on, off, balanced, nearest, xp)"])
