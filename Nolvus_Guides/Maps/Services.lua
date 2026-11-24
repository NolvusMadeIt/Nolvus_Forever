local ADDON, ns = ...
local Maps, L = ns.Maps, ns.L
local type, ipairs, pairs = type, ipairs, pairs
local LAYER = "maps.services"

local TRACK = "Interface\\Minimap\\Tracking\\"
local GOSSIP = "Interface\\GossipFrame\\"
-- Paths confirmed in Forever's CASC listfile (Interface/Minimap/Tracking/*.blp and GossipFrame icons).
local CATEGORIES = {
	{ key = "repair", label = L["Repair"], icon = TRACK .. "Repair" },
	{ key = "mailbox", label = L["Mailboxes"], icon = TRACK .. "Mailbox", on = true },
	{ key = "class", label = L["Class trainers"], icon = TRACK .. "Class", on = true },
	{ key = "weapon", label = L["Weapon masters"], icon = GOSSIP .. "TrainerGossipIcon" },
	{ key = "auctioneer", label = L["Auctioneers"], icon = TRACK .. "Auctioneer" },
	{ key = "banker", label = L["Bankers"], icon = TRACK .. "Banker" },
	{ key = "battlemaster", label = L["Battlemasters"], icon = TRACK .. "BattleMaster" },
	{ key = "spirithealer", label = L["Spirit healers"], icon = GOSSIP .. "HealerGossipIcon" },
	{ key = "stablemaster", label = L["Stable masters"], icon = TRACK .. "StableMaster" },
	{ key = "trainer", label = L["Profession trainers"], icon = TRACK .. "Profession" },
	{ key = "vendor", label = L["Vendors"], icon = GOSSIP .. "VendorGossipIcon" },
	{ key = "innkeeper", label = L["Innkeepers"], icon = TRACK .. "Innkeeper" },
	{ key = "flightmaster", label = L["Flight masters"], icon = TRACK .. "FlightMaster" },
}
Maps.ServiceCategories = CATEGORIES
local filters = {}
for _, category in ipairs(CATEGORIES) do
	filters[category.key] = category.on == true
end

function Maps.ServiceIcon(category, size)
	local path = category and category.icon
	if type(path) ~= "string" or path == "" then return "" end
	return string.format("|T%s:%d:%d|t", path, size or 16, size or 16)
end

ns.RegisterDefaults("maps", {
	servicePins = false, serviceMinimap = false, serviceFilters = filters,
	serviceRing = true, serviceRingSize = 1, serviceRingAlpha = 1,
	serviceRingColor = { 1, 1, 1 }, serviceRingStyle = "dashed", serviceRingHighlight = true,
})

local function rolesOf(record)
	local roles = {}
	local nearby = ns.Nav and ns.Nav.nearby
	local weapon = record.kind ~= "object" and nearby and nearby.WEAPON_MASTERS and nearby.WEAPON_MASTERS[record.id]
	local classOrWeapon = weapon and true or false
	if weapon then roles.weapon = true end
	local info = ns.Compat.GetPlayerInfo and ns.Compat.GetPlayerInfo() or {}
	for _, role in ipairs(record.roles or {}) do
		if type(role) == "string" then
			if role:sub(1, 6) == "class:" then
				classOrWeapon = true
				if role:sub(7) == info.class then roles.class = true end
			elseif role:sub(1, 8) == "trainer:" then
				roles.trainer = true
			else
				roles[role] = true
				if role == "weapon" then classOrWeapon = true end
			end
		end
	end
	if classOrWeapon then roles.trainer = nil end
	return roles
end

local function rgb(key)
	if ns.Theme and ns.Theme.Color then return ns.Theme.Color(key) end
	return 1, 1, 1
end
Maps.ServiceColor = function()
	local r, g, b = rgb("npc")
	return { r, g, b, 1 }
end


local RING_PAD = 11
local function serviceRingOpts()
	if ns.Get("maps.serviceRing") ~= true then return nil end
	local c, a = ns.Get("maps.serviceRingColor"), tonumber(ns.Get("maps.serviceRingAlpha")) or 1
	local r, g, b = 1, 1, 1
	if type(c) == "table" then
		r, g, b = c[1] or c.r or 1, c[2] or c.g or 1, c[3] or c.b or 1
		if type(c[4] or c.a) == "number" then a = a * (c[4] or c.a) end
	end
	local scale = tonumber(ns.Get("maps.serviceRingSize")) or 1
	return {
		ring2 = { r, g, b, a },
		ring2Pad = RING_PAD * scale,
		ring2Solid = ns.Get("maps.serviceRingStyle") == "solid",
		ringHighlight = ns.Get("maps.serviceRingHighlight") == true,
	}
end

local function applyServiceRing(p)
	local o = serviceRingOpts()
	if not o then return p end
	p.ring2, p.ring2Pad, p.ring2Solid, p.ringHighlight = o.ring2, o.ring2Pad, o.ring2Solid, o.ringHighlight
	return p
end
Maps.ApplyServiceRing = applyServiceRing

function Maps.BuildServicePins(records)
	local pins, seen = {}, {}
	local observations = {}
	local function repeatedSpawn(record, spawn, mailbox)
		local c, wx, wy = ns.Compat.MapToWorld(spawn.map, spawn.x, spawn.y, spawn.f)
		local key = mailbox and "mailbox" or (record.kind or "npc") .. ":" .. record.id
		local points = observations[key] or {}
		local radius2 = mailbox and 100 or 225
		for _, point in ipairs(points) do
			if not mailbox and point.spawn.map == spawn.map and (point.spawn.f or "l") == (spawn.f or "l")
				and (point.spawn.x - spawn.x) ^ 2 + (point.spawn.y - spawn.y) ^ 2 <= 9 then return true end
			if c and point.c == c and (point.wx - wx) ^ 2 + (point.wy - wy) ^ 2 <= radius2 then return true end
		end
		points[#points + 1] = { spawn = spawn, c = c, wx = wx, wy = wy }
		observations[key] = points
		return false
	end
	local info = ns.Compat.GetPlayerInfo and ns.Compat.GetPlayerInfo() or {}
	local faction = info.faction == "Alliance" and "A" or info.faction == "Horde" and "H" or nil
	local color = Maps.ServiceColor()
	for _, record in ipairs(records or {}) do
		if record.faction == nil or record.faction == "AH" or (faction and record.faction == faction) then
			local roles, selected, labels = rolesOf(record), nil, {}
			for _, category in ipairs(CATEGORIES) do
				if roles[category.key] then
					labels[#labels + 1] = category.label
					if not selected and ns.Get("maps.serviceFilters." .. category.key) then selected = category end
				end
			end
			if selected then
				for _, spawn in ipairs(record.spawns or {}) do
					local map, x, y = spawn.map, spawn.x, spawn.y
					if type(map) == "number" and map > 0 and type(x) == "number" and type(y) == "number"
						and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
						local key = table.concat({ record.kind or "npc", record.id, map, x, y, spawn.f or "l" }, ":")
						if not seen[key] and not repeatedSpawn(record, spawn, roles.mailbox) then
							seen[key] = true
							local name = record.name or tostring(record.id)
							local p = { id = record.id, kind = record.kind or "npc", category = selected.key,
								name = name, subName = record.subName,
								map = map, x = x, y = y, f = spawn.f, icon = selected.icon, menuIcon = selected.icon,
								size = 16, minimapSize = 16, color = { 1, 1, 1, 1 }, medal = false, priority = 1 }
								applyServiceRing(p)
							p.tooltip = function(tip)
								tip:SetText(name, rgb("text"))
								if record.subName and record.subName ~= "" then tip:AddLine(record.subName, rgb("textDim")) end
								tip:AddLine(table.concat(labels, " · "), rgb("textDim"))
								tip:AddLine(Maps.FormatCoords(x, y), rgb("textMuted"))
								tip:AddLine(L["Click to set a waypoint"], rgb("textDim"))
							end
							p.onClick = function(button)
								if button == "LeftButton" and ns.Nav and ns.Nav.SetTarget then
									ns.Nav.SetTarget(map, x, y, name, spawn.f, p.kind)
								end
							end
							pins[#pins + 1] = p
						end
					end
				end
			end
		end
	end
	return pins
end

local records, job, failure, loading, scheduled, wanted
local refresh, step
local function publish()
	Maps.HideServiceMenu()
	if not (ns.Pins and ns.Pins.SetLayer) then return end
	local world = ns.Get("maps.servicePins") == true
	local minimap = ns.Get("maps.serviceMinimap") == true
	if not records or not (world or minimap) then ns.Pins.ClearLayer(LAYER); return end
	ns.Pins.SetLayer(LAYER, Maps.BuildServicePins(records), {
		world = world, minimap = minimap, edge = false,
		minMapType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3,
		worldLayout = Maps.LayoutServicePins,
	})
end

local function inCombat()
	return InCombatLockdown and InCombatLockdown()
end

local function schedule()
	if scheduled then return end
	if C_Timer and C_Timer.After then
		scheduled = true
		ns.After(0.01, function() scheduled = false; step() end)
	end
end

step = function()
	if not job or not (ns.Get("maps.servicePins") or ns.Get("maps.serviceMinimap")) or inCombat() then return end
	local current = job
	for _ = 1, 100 do
		local source = current.sources[current.source]
		if not source then
			records, job = current.records, nil
			publish()
			return
		end
		local id = source.ids[current.index]
		if id then
			local rec = source.read(id)
			if rec then current.records[#current.records + 1] = rec end
			current.index = current.index + 1
		else
			current.source, current.index = current.source + 1, 1
		end
	end
	schedule()
end

refresh = function()
	if not ns.IsLoggedIn() or loading then return end
	local world = ns.Get("maps.servicePins") == true
	local minimap = ns.Get("maps.serviceMinimap") == true
	if not (world or minimap) then publish(); return end
	if records then publish(); return end
	if inCombat() then return end
	if job then schedule(); return end
	loading = true
	local source, why = Maps.ServiceSource()
	loading = false
	if not source then
		if failure ~= why then
			failure = why
			ns.Print(L["NPC service data is unavailable. Reinstall the complete Nolvus Guides package, including Nolvus_Codex."])
		end
		return
	end
	failure = nil
	local sources = { source }
	local mailboxes = Maps.ServiceMailboxSource()
	if mailboxes then sources[#sources + 1] = mailboxes end
	job = { sources = sources, source = 1, index = 1, records = {} }
	step()
end
Maps.RefreshServicePins = refresh

function Maps.ServiceMapShown()
	if wanted then return end
	wanted = true
	refresh()
end

local function addMenu(_, root)
	local menu = root:CreateButton(L["Nolvus Guides: NPC services"])
	local function checkbox(parent, label, key)
		return parent:CreateCheckbox(label, function() return ns.Get(key) == true end, function()
			ns.Set(key, not ns.Get(key))
			return MenuResponse and MenuResponse.Refresh
		end)
	end
	checkbox(menu, L["Show NPC services"], "maps.servicePins")
	checkbox(menu, L["Service icons on the minimap"], "maps.serviceMinimap")
	menu:CreateDivider()
	for _, category in ipairs(CATEGORIES) do
		checkbox(menu, category.label, "maps.serviceFilters." .. category.key)
	end
end
Maps.AddServiceMenu = addMenu

local controls = {
	{ kind = "toggle", key = "maps.servicePins", label = L["Show NPC services"],
		help = L["Marks friendly service NPCs and mailboxes on zone and city maps, using the game's own minimap tracking icons. Click an individual icon to set a waypoint, or a city group to choose an NPC and destination; choose categories here or in the map's tracking menu."] },
	{ kind = "toggle", key = "maps.serviceMinimap", label = L["Service icons on the minimap"],
		help = L["Shows the enabled NPC service categories on the minimap, with the same icons the game uses for tracking."] },
}
local function servicesOff()
	return not ns.Get("maps.servicePins") and not ns.Get("maps.serviceMinimap")
end
local function ringOff()
	return servicesOff() or ns.Get("maps.serviceRing") ~= true
end
local function percent(v)
	return string.format("%d%%", math.floor((tonumber(v) or 0) * 100 + 0.5))
end
controls[#controls + 1] = { kind = "toggle", key = "maps.serviceRing", label = L["Service circles"],
	help = L["White dashed circles around NPC service icons on the map and minimap. The default matches the current look."],
	child = true, disabled = servicesOff }
controls[#controls + 1] = { kind = "slider", key = "maps.serviceRingSize", label = L["Circle size"],
	min = 0.5, max = 2, step = 0.05, format = percent, child = true, disabled = ringOff,
	help = L["How large the circle is around each service icon."] }
controls[#controls + 1] = { kind = "slider", key = "maps.serviceRingAlpha", label = L["Circle opacity"],
	min = 0.1, max = 1, step = 0.05, format = percent, child = true, disabled = ringOff,
	help = L["How light or dark the circle is. Lower is lighter."] }
controls[#controls + 1] = { kind = "color", key = "maps.serviceRingColor", label = L["Circle colour"],
	child = true, disabled = ringOff, help = L["Colour of the circle around each service icon."] }
controls[#controls + 1] = { kind = "dropdown", key = "maps.serviceRingStyle", label = L["Circle style"],
	choices = { { value = "dashed", label = L["Dashed"] }, { value = "solid", label = L["Solid"] } },
	child = true, disabled = ringOff, help = L["Dashed is the current look; solid is a continuous ring."] }
controls[#controls + 1] = { kind = "toggle", key = "maps.serviceRingHighlight", label = L["Highlight on hover"],
	help = L["Brightens the circle and adds a glow when you hover a service icon, and on the nearest service to you."],
	child = true, disabled = ringOff }
for _, category in ipairs(CATEGORIES) do
	controls[#controls + 1] = { kind = "toggle", key = "maps.serviceFilters." .. category.key, label = category.label,
		help = category.key == "class" and L["Shows trainers for your character's class."] or L["Shows this service category on the map and minimap."],
		child = true, disabled = servicesOff }
end
ns.RegisterOptions({ page = L["Map"], tab = L["Rares & travel"], section = L["NPC services"], controls = controls })

ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "maps" or path == "maps.servicePins" or path == "maps.serviceMinimap"
		or path == "maps.serviceFilters" or (type(path) == "string" and path:sub(1, 20) == "maps.serviceFilters.")
		or (type(path) == "string" and path:sub(1, 16) == "maps.serviceRing") then refresh() end
end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", refresh)
ns.RegisterEvent("ADDON_LOADED", function(_, name)
	if name == "Nolvus_Codex" then refresh() end
end)
local function invalidate()
	records, job = nil, nil
	refresh()
end
ns.On("CODEX_LOADED", invalidate)
ns.On("NAMES_LOADED", invalidate)
ns.OnLogin(function()
	if not ns.GamepadUI() and Menu and Menu.ModifyMenu then
		Menu.ModifyMenu("MENU_WORLD_MAP_TRACKING", addMenu)
		Menu.ModifyMenu("MENU_MINIMAP_TRACKING", addMenu)
	end
	if ns.Theme and ns.Theme.OnChanged then ns.Theme.OnChanged(publish) end
	refresh()
end)
