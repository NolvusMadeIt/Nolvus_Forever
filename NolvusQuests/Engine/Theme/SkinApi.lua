










local _, ns = nil, NolvusQuests
local Theme = ns.Theme
local I = ns.ThemeInternal
local FAILED, SCHEME_INFO, SKINS = I.FAILED, I.SCHEME_INFO, I.SKINS
local failSkin, field, format, get, ipairs, pairs, pcall = I.failSkin, I.field, I.format, I.get, I.ipairs, I.pairs, I.pcall
local resolve, switchSkin, type, variantOf = I.resolve, I.switchSkin, I.type, I.variantOf














Theme.API_VERSION = 2



local PAINT_KINDS = { window = true, guide = true, toast = true, panel = true, sidebar = true, inset = true, button = true,
	dropdown = true, tile = true, editbox = true, checkbox = true, tab = true, close = true, scrollbar = true }

















local HOOKS = { arrow = true, pin = true, guideTitle = true, guideRow = true, guideLayout = true, guideRender = true,
	guideProgress = true, guideAnchor = true, guideTab = true, guidePlace = true, guideMenu = true, guideTakes = true, guidePerson = true,
	guideInset = true, guideUpRow = true, guideShows = true, guideSpace = true, card = true, toast = true,
	actionButton = true }




local LAYOUT_HOOKS = { guideLayout = true, guideRender = true, guidePlace = true, guideAnchor = true, guideTakes = true,
	guidePerson = true, guideInset = true, guideUpRow = true, guideShows = true, guideTitle = true, guideRow = true,
	guideProgress = true, guideSpace = true }


local LAYOUTS, LAYOUT_FAILED = {}, {}

I.PAINT_KINDS, I.HOOKS, I.LAYOUT_HOOKS, I.LAYOUTS = PAINT_KINDS, HOOKS, LAYOUT_HOOKS, LAYOUTS






HOOKS.trackerPlace, LAYOUT_HOOKS.trackerPlace = true, true







HOOKS.guideKindRow, HOOKS.guideMeter = true, true
LAYOUT_HOOKS.guideKindRow, LAYOUT_HOOKS.guideMeter = true, true

local CAPABILITIES = {}
for _, c in ipairs({ "schemes", "skins", "tokens", "legibility", "fonts", "fontSizes", "textShadow", "icons", "media.band",
	"media.bandStars", "media.medallion", "arrow.style", "mapIcons", "events", "preview", "preset", "lightSchemes", "guideParts",

	"variants", "resolve", "shadow", "artTint", "media.dart", "tokens.accent2", "tokens.glow", "tokens.pins",
	"kit.glow", "kit.gameArt", "kit.crossfade", "kit.tintArt", "kit.gradient.horizontal", "kit.color",
	"media.pins", "arrow.parts", "pin.parts", "skins.installed", "theme.functions", "layouts", "layouts.preset", "guideReach",
	"guideParts.kind" }) do CAPABILITIES[c] = true end
for kind in pairs(PAINT_KINDS) do CAPABILITIES["surfaces." .. kind] = true end
for name in pairs(HOOKS) do CAPABILITIES["surfaces." .. name] = true end



function Theme.HasCapability(name)
	return CAPABILITIES[name] == true
end


function Theme.Capabilities()
	local out = {}
	for c in pairs(CAPABILITIES) do out[#out + 1] = c end
	table.sort(out)
	return out
end



function Theme.SkinSurfaces()
	local paint, hooks = {}, {}
	for k in pairs(PAINT_KINDS) do paint[#paint + 1] = k end
	for k in pairs(HOOKS) do hooks[#hooks + 1] = k end
	table.sort(paint)
	table.sort(hooks)
	return { paint = paint, hooks = hooks }
end


local function report(kind, id, spec, msg)
	if ns.Debug then ns.Debug(format("%s %s (%s): %s", kind, tostring(id), type(spec) == "table" and tostring(spec.addon) or "?", msg)) end
end
I.report = report





function Theme.RegisterScheme(id, spec)
	local ok, msg = I.register.scheme(id, spec)
	if not ok then report("scheme", id, spec, "refused: " .. tostring(msg)) end
	return ok, msg
end


local refusedSaid = {}
function Theme.RegisterSkin(id, spec)
	local ok, msg = I.register.skin(id, spec)
	if not ok then
		report("skin", id, spec, "refused: " .. tostring(msg))


		if type(id) == "string" and get("ui.skin") == id and not SKINS[id] and not refusedSaid[id] and ns.Print and ns.L then
			refusedSaid[id] = true
			local addon = type(spec) == "table" and type(spec.addon) == "string" and spec.addon or "?"
			ns.Print(format(ns.L["The skin %s (from %s) could not be added: %s. Nolvus's own look stands in."], id, addon, tostring(msg)))
		end
	end
	return ok, msg
end


function Theme.RegisterLayout(id, spec)
	local ok, msg = I.register.layout(id, spec)
	if not ok then report("layout", id, spec, "refused: " .. tostring(msg)) end
	return ok, msg
end




function Theme.SkinInfo(id)
	local s = SKINS[id]
	if not s then return nil end
	return { id = id, name = s.builtin and s.label() or s.name, addon = s.addon, author = s.author, version = s.version,
		desc = s.desc, base = s.base, scheme = s.scheme, builtin = s.builtin or false, failed = FAILED[id],
		api = s.builtin and Theme.API_VERSION or s.api }
end




function Theme.SkinVariants(id)
	local s = SKINS[id]
	if not (s and s.variants) then return nil end
	local out = {}
	for i, vid in ipairs(s.variants) do
		local v = s.variantBy[vid]
		out[i] = { id = vid, name = v.name, desc = v.desc }
	end
	return out
end



function Theme.SkinVariant(id)
	local s = SKINS[id]
	return s and variantOf(s) or nil
end

function Theme.SchemeInfo(id)
	local i = SCHEME_INFO[id]
	if not i then return nil end
	return { id = id, name = i.builtin and i.label() or i.name, addon = i.addon, author = i.author, version = i.version,
		desc = i.desc, builtin = i.builtin or false, api = i.builtin and Theme.API_VERSION or i.api }
end



function Theme.SkinScheme()
	local s = SKINS[Theme.SkinId()]
	return s and not s.builtin and field(s, "scheme") or nil
end



function Theme.SkinArrowStyle()
	local s = SKINS[Theme.SkinId()]
	return s and not s.builtin and field(s, "arrow") or nil
end

function Theme.SkinMapIcons()
	local s = SKINS[Theme.SkinId()]
	return s and s.mapIcons or nil
end




local liveId, liveHooks
I.onSwitch = function(id)
	local s = SKINS[id]
	liveId, liveHooks = id, s and not s.builtin and s.hooks or nil
end



local layoutId, layoutHooks





local liveDefaults
local function applyDefaults(defs)
	if not ns.SetLayoutDefaults then return end
	local paths, old = {}, {}
	for p in pairs(liveDefaults or {}) do paths[p] = true end
	for p in pairs(defs or {}) do paths[p] = true end
	for p in pairs(paths) do old[p] = ns.Get(p) end
	ns.SetLayoutDefaults(defs)
	liveDefaults = defs
	for p in pairs(paths) do
		local v = ns.Get(p)
		if v ~= old[p] and ns.Fire then ns.Fire("SETTING_CHANGED", p, v) end
	end
end




local function failLayout(id, err)
	if LAYOUT_FAILED[id] then return end
	LAYOUT_FAILED[id] = tostring(err)
	local l = LAYOUTS[id]
	if ns.NoteError then ns.NoteError(format("layout %s (%s): %s", tostring(id), l and tostring(l.addon) or "?", tostring(err))) end
	if layoutId == id then
		layoutId, layoutHooks = nil, nil
		applyDefaults(nil)
		if ns.After then ns.After(0, function() Theme.Refresh() end) end
	end
end






local BOTH = { guideTitle = true, guideRow = true, guideRender = true, guidePlace = true, guideProgress = true }
local LAYOUT_DECIDES = { guidePlace = true }





local function layoutOf(choice)
	if choice == nil then return layoutId, layoutHooks end
	local l = choice and not LAYOUT_FAILED[choice] and LAYOUTS[choice]
	if l then return choice, l.hooks end
	return nil, nil
end



local function hookFor(surface, lhooks)
	local fn = lhooks and lhooks[surface]
	if fn then return fn, true end
	fn = liveHooks and liveHooks[surface]
	if fn and not FAILED[liveId] then return fn, false end
	return nil
end




local function runHooks(lid, lhooks, surface, ...)
	local lfn = BOTH[surface] and lhooks and lhooks[surface]
	if not lfn then
		local fn, byLayout = hookFor(surface, lhooks)
		if not fn then return false end
		local ok, v = pcall(fn, ...)
		if ok then return true, v end
		if byLayout then failLayout(lid, v) else failSkin(liveId, v) end
		return false
	end
	local ran, v = false, nil
	local ok, r = pcall(lfn, ...)
	if ok then ran, v = true, r else failLayout(lid, r) end
	local sfn = liveHooks and liveHooks[surface]
	if sfn and not FAILED[liveId] then
		local sid = liveId
		local sok, sr = pcall(sfn, ...)
		if not sok then
			failSkin(sid, sr)
		else
			if not ran or (v == nil and not LAYOUT_DECIDES[surface]) then v = sr end
			ran = true
		end
	end
	return ran, v
end







function Theme.SkinHook(surface, ...)
	return (runHooks(layoutId, layoutHooks, surface, ...))
end





function Theme.SkinHookValue(surface, ...)
	local ran, v = runHooks(layoutId, layoutHooks, surface, ...)
	if not ran then return false end
	return true, v
end





function Theme.SkinHookFor(choice, surface, ...)
	local id, hooks = layoutOf(choice)
	return (runHooks(id, hooks, surface, ...))
end

function Theme.SkinHookValueFor(choice, surface, ...)
	local id, hooks = layoutOf(choice)
	local ran, v = runHooks(id, hooks, surface, ...)
	if not ran then return false end
	return true, v
end



function Theme.SkinHooks(surface)
	return hookFor(surface, layoutHooks) ~= nil
end











function Theme.GuideParts()
	local G = ns.UI and ns.UI.GuideFrame
	return G and G.SkinParts and G.SkinParts() or nil
end






function Theme.GuideReach(window)
	if type(window) ~= "table" then return 0, 0 end
	return tonumber(rawget(window, "psTopReach")) or 0, tonumber(rawget(window, "psBottomReach")) or 0
end



function Theme.PaletteFor(id)
	if not SKINS[id] then return nil end
	return resolve(id)
end




















local ON_DEMAND = { DEMAND_LOADED = true, DEP_DEMAND_LOADED = true }
local function installed(key)
	local A = C_AddOns
	local out = {}
	if not (A and A.GetNumAddOns and A.GetAddOnInfo and A.GetAddOnMetadata) then return out end
	for i = 1, A.GetNumAddOns() do
		local name, title, notes, loadable, reason = A.GetAddOnInfo(i)

		local declared = type(name) == "string" and not ns.Data.Folded(name) and A.GetAddOnMetadata(name, key) or nil
		if type(declared) == "string" then
			local ids = {}
			for id in declared:gmatch("[^,%s]+") do ids[#ids + 1] = id end
			if #ids > 0 then
				local loaded = A.IsAddOnLoaded and A.IsAddOnLoaded(name) and true or false
				out[#out + 1] = { addon = name, title = title or name, notes = notes, ids = ids, loaded = loaded,
					reason = not loaded and not loadable and not ON_DEMAND[reason] and (reason or "DISABLED") or nil }
			end
		end
	end
	return out
end
function Theme.InstalledSkins() return installed("X-Nolvus-Skin") end



local waiting = {}
local function afterFight()
	if ns.UnregisterEvent then ns.UnregisterEvent("PLAYER_REGEN_ENABLED", afterFight) end
	local list = waiting
	waiting = {}
	for name in pairs(list) do C_AddOns.LoadAddOn(name) end
end
local function loadSkinAddon(rec)
	if InCombatLockdown and InCombatLockdown() then
		if not next(waiting) and ns.RegisterEvent then ns.RegisterEvent("PLAYER_REGEN_ENABLED", afterFight) end
		waiting[rec.addon] = true
		return false, "in combat: it loads once the fight ends"
	end
	local ok, why = C_AddOns.LoadAddOn(rec.addon)
	if not ok then
		report("skin addon", rec.addon, nil, "did not load: " .. tostring(why))
		return false, tostring(why or "it did not load")
	end
	return true
end







local BUILDERS = {}
function Theme.SkinBuilder(id, build)
	if type(id) ~= "string" or type(build) ~= "function" or SKINS[id] then return end
	BUILDERS[id] = build
end


local function build(id)
	local b = BUILDERS[id]
	if not b then return false end
	BUILDERS[id] = nil
	local ok, err = pcall(b)
	if not ok then report("skin", id, nil, "its build failed: " .. tostring(err)) end
	return SKINS[id] ~= nil
end


function Theme.SkinWaits(id) return BUILDERS[id] ~= nil end




function Theme.LoadSkinAddon(id)
	if SKINS[id] or SCHEME_INFO[id] then return true end
	if BUILDERS[id] then
		if build(id) then return true end
		return false, "its build did not register it"
	end
	for _, rec in ipairs(Theme.InstalledSkins()) do
		for _, x in ipairs(rec.ids) do
			if x == id then
				if rec.loaded then return false, "its addon " .. rec.addon .. " is loaded but did not register it" end
				if rec.reason then return false, rec.reason end
				local ok, why = loadSkinAddon(rec)
				if not ok then return false, why end
				build(id)
				if SKINS[id] or SCHEME_INFO[id] then return true end
				return false, "its addon " .. rec.addon .. " loaded but did not register it"
			end
		end
	end
	return false, "no installed addon declares it (## X-Nolvus-Skin)"
end




local loadedAll = false
function Theme.LoadInstalledSkins()
	if InCombatLockdown and InCombatLockdown() then return 0 end
	local n = 0
	if not loadedAll then
		loadedAll = true
		for _, rec in ipairs(Theme.InstalledSkins()) do
			if not rec.loaded and not rec.reason and loadSkinAddon(rec) then n = n + 1 end
		end
	end
	local ids = {}
	for id in pairs(BUILDERS) do ids[#ids + 1] = id end
	table.sort(ids)
	for _, id in ipairs(ids) do build(id) end
	return n
end



local function wantSaved()
	local skin, scheme = get("ui.skin"), get("ui.scheme")
	if type(skin) == "string" and not SKINS[skin] then Theme.LoadSkinAddon(skin) end
	if type(scheme) == "string" and not SCHEME_INFO[scheme] and scheme ~= "ellesmere" then Theme.LoadSkinAddon(scheme) end
end
if ns.OnLogin then ns.OnLogin(wantSaved) end
if ns.On then
	ns.On("SETTING_CHANGED", function(path)
		if path == "ui.skin" or path == "ui.scheme" or path == "ui" or path == "" then
			if not (ns.IsLoggedIn and not ns.IsLoggedIn()) then wantSaved() end
		end
	end)
end














function Theme.InstalledLayouts() return installed("X-Nolvus-Layout") end



function Theme.LoadLayoutAddon(id)
	if LAYOUTS[id] then return true end
	for _, rec in ipairs(Theme.InstalledLayouts()) do
		for _, x in ipairs(rec.ids) do
			if x == id then
				if rec.loaded then return false, "its addon " .. rec.addon .. " is loaded but did not register it" end
				if rec.reason then return false, rec.reason end
				local ok, why = loadSkinAddon(rec)
				if not ok then return false, why end
				if LAYOUTS[id] then return true end
				return false, "its addon " .. rec.addon .. " loaded but did not register it"
			end
		end
	end
	return false, "no installed addon declares it (## X-Nolvus-Layout)"
end



local function switchLayout()
	local want = get("ui.layout")
	local l = type(want) == "string" and not LAYOUT_FAILED[want] and LAYOUTS[want] or nil
	local id = l and want or nil
	if id == layoutId then return false end
	local was = layoutId and LAYOUTS[layoutId]
	layoutId, layoutHooks = id, l and l.hooks or nil
	applyDefaults(l and l.defaults or nil)




	if was and type(was.onLeave) == "function" then
		local G = ns.UI and ns.UI.GuideFrame
		local windows = {}
		local live = Theme.GuideParts()
		if live then windows[1] = { live, true } end
		for copy in pairs(G and G.copies or {}) do
			local p = copy.SkinParts and copy.SkinParts()
			if p then windows[#windows + 1] = { p, false } end
		end
		if #windows == 0 then windows[1] = { nil, true } end
		for _, w in ipairs(windows) do
			local ok, err = pcall(was.onLeave, was.id, w[1], w[2])
			if not ok then
				failLayout(was.id, err)
				break
			end
		end
	end
	if l and type(l.onApply) == "function" then
		local ok, err = pcall(l.onApply, l.id)
		if not ok then failLayout(l.id, err) end
	end
	return true
end

I.layoutRegistered = function(id)
	if get("ui.layout") == id and not (ns.IsLoggedIn and not ns.IsLoggedIn()) and switchLayout() then Theme.Refresh() end
end


local function wantLayout()
	local id = get("ui.layout")
	if type(id) == "string" and not LAYOUTS[id] then Theme.LoadLayoutAddon(id) end
	if switchLayout() then Theme.Refresh() end
end
if ns.OnLogin then ns.OnLogin(wantLayout) end
if ns.On then
	ns.On("SETTING_CHANGED", function(path)
		if path == "ui.layout" or path == "ui" or path == "" then
			if not (ns.IsLoggedIn and not ns.IsLoggedIn()) then wantLayout() end
		end
	end)
end



function Theme.SetLayout(id)
	if id ~= nil and id ~= false then
		local ok, why = Theme.LoadLayoutAddon(id)
		if not ok then return false, why end
	end
	ns.Set("ui.layout", id or nil)
	return true
end


function Theme.LayoutId() return layoutId end


function Theme.Layouts()
	local out = {}
	for id in pairs(LAYOUTS) do out[#out + 1] = id end
	table.sort(out)
	return out
end





function Theme.LayoutInfo(id)
	local l = LAYOUTS[id]
	if not l then return nil end
	local hooks = {}
	for k in pairs(l.hooks or {}) do hooks[#hooks + 1] = k end
	table.sort(hooks)
	local defaults = {}
	for k, v in pairs(l.defaults or {}) do defaults[k] = v end
	local preset = l.preset
	if preset then
		local set = {}
		for k, v in pairs(preset.set) do set[k] = v end
		preset = { label = preset.label, help = preset.help, set = set }
	end
	return { id = id, name = l.name, addon = l.addon, author = l.author, version = l.version, desc = l.desc, api = l.api,
		hooks = hooks, defaults = defaults, preset = preset, failed = LAYOUT_FAILED[id] }
end











function Theme.LayoutPresets()
	local out = {}
	for _, rec in ipairs(Theme.InstalledLayouts()) do
		local named = {}
		local stage = C_AddOns.GetAddOnMetadata(rec.addon, "X-Nolvus-Layout-Stage")
		stage = type(stage) == "string" and stage:lower():match("^%s*(%a+)%s*$") or nil
		if stage ~= "alpha" and stage ~= "beta" then stage = nil end
		local declared = C_AddOns.GetAddOnMetadata(rec.addon, "X-Nolvus-Layout-Preset")
		if type(declared) == "string" then
			for item in declared:gmatch("[^;]+") do
				local id, label = item:match("^%s*([^=%s]+)%s*=%s*(.-)%s*$")
				if not id then id = item:match("^%s*([^=%s]+)%s*$") end
				if id then named[id] = label ~= "" and label or id end
			end
		end
		for _, id in ipairs(rec.ids) do
			local info = LAYOUTS[id] and Theme.LayoutInfo(id)
			if info then
				local p = info.preset
				if p then
					out[#out + 1] = { id = id, label = p.label or info.name, help = p.help, set = p.set, loaded = true, addon = rec.addon, stage = stage }
				end
			elseif named[id] and not rec.loaded and not rec.reason then
				out[#out + 1] = { id = id, label = named[id], help = rec.notes, set = {}, loaded = false, addon = rec.addon, stage = stage }
			end
		end
	end
	return out
end




local BUILTIN_SCHEME_LABEL = {
	dusk = function() return ns.L["Dusk"] end,
	night = function() return ns.L["Night"] end,
	graphite = function() return ns.L["Graphite"] end,
}
local BUILTIN_SKIN_LABEL = {
	nolvusquests = function() return ns.L["Nolvus"] end,
	halo = function() return ns.L["Halo"] end,
	hearth = function() return ns.L["Hearth"] end,
	forever = function() return ns.L["WoW Forever"] end,
	blizzard = function() return ns.L["Blizzard"] end,
	classic = function() return ns.L["Classic"] end,
}
for id, label in pairs(BUILTIN_SCHEME_LABEL) do SCHEME_INFO[id] = { id = id, builtin = true, label = label } end
for id, label in pairs(BUILTIN_SKIN_LABEL) do SKINS[id] = { id = id, base = id, builtin = true, label = label } end

if ns.OnLogin then ns.OnLogin(switchSkin) end
