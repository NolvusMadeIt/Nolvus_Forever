



































local ns = NolvusQuests
local UI, W = ns.UI, ns.Widgets
local L = ns.L
local O = UI.Options
local abs, type, pairs, ipairs = math.abs, type, pairs, ipairs

local function same(a, b)
	if type(a) == "number" and type(b) == "number" then return abs(a - b) < 1e-6 end
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if not same(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end
O.Same = same

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copy(x) end
	return t
end



local function unionOf(list)
	local set, keys = {}, {}
	for _, p in ipairs(list) do
		if not p.layout and not p.snapshot then
			for k in pairs(p.set or {}) do
				if not set[k] then set[k], keys[#keys + 1] = true, k end
			end
		end
	end
	table.sort(keys)
	return set, keys
end


local function layoutInUse()
	local T = ns.Theme
	return T and T.LayoutId and T.LayoutId() or nil
end


local function target(p, k)
	local v = p.set and p.set[k]
	if v == nil then return ns.GetDefault(k) end
	return v
end

function O.PresetOf(list)
	if list.layouts then
		local id = layoutInUse()
		if id then
			for _, p in ipairs(list) do
				if p.layout == id then return p.value end
			end
			return nil
		end
	end
	local _, keys = unionOf(list)
	for _, p in ipairs(list) do
		local match = not p.layout and not p.snapshot
		for _, k in ipairs(keys) do
			if ns.GetDefault(k) ~= nil and not same(ns.Get(k), target(p, k)) then
				match = false
				break
			end
		end
		if match then return p.value end
	end
	return nil
end

function O.ApplyPreset(list, value)
	local p = list[1]
	for _, x in ipairs(list) do
		if x.value == value then p = x end
	end
	if not p then return end
	local LC = UI.LayoutCard

	if p.snapshot then
		if LC then LC.Restore(p.snapshot) end
		return
	end



	if list.layouts and LC and O.PresetOf(list) == nil then
		local newest = LC.Snapshots()[1]
		if not (newest and LC.Matches(newest)) then
			LC.Take(string.format(L["Before %s (%s)"], tostring(p.label), date and date("%Y-%m-%d") or "?"))
		end
	end
	if list.layouts then
		local T = ns.Theme
		if p.layout then
			local ok, why = T.SetLayout(p.layout)
			if not ok then
				if ns.Print then ns.Print(string.format(L["The layout %s could not be chosen: %s."], tostring(p.label), tostring(why))) end
				return
			end

			local info = T.LayoutInfo(p.layout)
			local spec = info and info.preset
			if spec then
				local was = p
				p = {}
				for k, v in pairs(was) do p[k] = v end
				p.set = spec.set
			end


			if p.tag and ns.Print then
				ns.Print(string.format(L["%s: /reload after picking it."], tostring(p.label)))
			end
		else
			local id = layoutInUse() or ns.Get("ui.layout")
			for _, x in ipairs(list) do
				if x.layout and x.layout == id then
					for k, v in pairs(x.set or {}) do
						if same(ns.Get(k), v) then ns.Set(k, nil) end
					end
				end
			end
			if ns.Get("ui.layout") ~= nil then T.SetLayout() end
		end
	end
	local set, keys = unionOf(list)


	ns.Batch(function()
		for _, k in ipairs(keys) do
			local def = ns.GetDefault(k)
			if def ~= nil then
				local want = p.set and p.set[k]
				if want == nil then
					if not same(ns.Get(k), def) then ns.Set(k, nil) end
				elseif not same(ns.Get(k), want) then
					ns.Set(k, copy(want))
				end
			end
		end
		if p.layout then
			for k, v in pairs(p.set or {}) do
				if not set[k] and not same(ns.Get(k), v) then ns.Set(k, copy(v)) end
			end
		end
	end)
end



local function valueText(c, v)
	if c.kind == "slider" then
		local f = c.format
		if type(f) == "function" then
			local ok, s = pcall(f, v)
			if ok and s then return tostring(s) end
		elseif type(f) == "string" then
			local ok, s = pcall(string.format, f, v)
			if ok then return s end
		end
		return tostring(v)
	elseif c.kind == "dropdown" or c.kind == "cards" or c.kind == "font" then
		local list = c.choices
		if type(list) == "function" then
			local ok, l = pcall(list)
			list = ok and l or nil
		end
		for _, ch in ipairs(list or {}) do
			if ch.value == v then return ch.text or ch.label or tostring(v) end
		end
		return tostring(v)
	elseif c.kind == "toggle" then
		return v and L["On"] or L["Off"]
	elseif c.kind == "color" and type(v) == "table" then
		return W.ColorHex and W.ColorHex(v[1] or 1, v[2] or 1, v[3] or 1) or ""
	end
	return tostring(v)
end


local function homeControl(key) return O.HomeControl(key) end

function O.PresetSummary(p)
	if p.layout or p.snapshot then return p.help or p.label end
	if not (p.set and next(p.set)) then return p.help or L["Every setting here at its default."] end
	local parts = {}
	for _, k in ipairs(select(2, unionOf({ p }))) do
		local c = homeControl(k)
		local label = c and (type(c.label) == "function" and c.label() or c.label)
		if label then parts[#parts + 1] = label .. " " .. valueText(c, p.set[k]) end
	end
	local text = table.concat(parts, ", ")
	if p.help then text = p.help .. "\n" .. text end
	return text
end




function O.WithSettings(values, fn, ...)
	local get = ns.Get
	ns.Get = function(path)
		local v = values[path]
		if v ~= nil then return v end
		return get(path)
	end
	local ok, a, b, c = pcall(fn, ...)
	ns.Get = get
	if not ok then
		if geterrorhandler then geterrorhandler()(a) end
		return nil
	end
	return a, b, c
end



function O.PresetValues(list, p)
	local _, keys = unionOf(list)
	local out = {}
	for _, k in ipairs(keys) do out[k] = target(p, k) end
	if p.layout or p.snapshot then
		for k, v in pairs(p.set or {}) do out[k] = v end
	end
	return out
end





local arts = setmetatable({}, { __mode = "k" })
local function redrawShown()
	for art, draw in pairs(arts) do
		if art:IsVisible() then draw() end
	end
end
ns.On("SETTING_CHANGED", redrawShown)
if ns.Theme and ns.Theme.OnChanged then ns.Theme.OnChanged(redrawShown) end


local STAGES = {
	alpha = { tag = L["Alpha"], tip = L["Alpha: /reload after picking it."] },
	beta = { tag = L["Beta"], tip = L["Beta: /reload after picking it."] },
}




local function presetsOf(opts)
	local T = ns.Theme
	if not (opts.layouts and T and T.LayoutPresets) then return opts.presets end
	local list = { layouts = true }
	for i, p in ipairs(opts.presets) do list[i] = p end
	for _, lp in ipairs(T.LayoutPresets()) do
		local stage = STAGES[lp.stage]


		local info = stage and T.LayoutInfo and T.LayoutInfo(lp.id)
		local author = stage and (info and info.author or (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(lp.addon, "Author")))
		local tip = stage and stage.tip
		if tip and type(author) == "string" and author ~= "" then
			tip = tip .. " " .. string.format(L["Any issues: @%s in a bug report or on Discord."], author:lower())
		end
		list[#list + 1] = { value = "layout:" .. lp.id, label = lp.label, help = lp.help, set = lp.set, layout = lp.id,
			loaded = lp.loaded, addon = lp.addon, draw = opts.layouts.draw, note = not lp.loaded and L["Not loaded"] or nil,
			tag = stage and stage.tag, tagTip = tip }
	end

	local LC = UI.LayoutCard
	for i, snap in ipairs(LC and LC.Snapshots() or {}) do
		list[#list + 1] = { value = "snapshot:" .. i .. ":" .. tostring(snap.at), label = snap.name, snapshot = snap, set = snap.values,
			draw = opts.presets[1] and opts.presets[1].draw, help = L["Your setup as it was saved: a click puts back every window setting it holds."] }
	end
	return list
end
O.PresetsOf = presetsOf

function O.PresetCards(opts)
	local list = opts.presets
	local set = unionOf(list)

	if opts.layouts then set["ui.layout"], set["ui.skin"] = true, true end
	return {
		kind = "cards", label = opts.label or L["Presets"], wide = true, presets = list, watch = set,
		help = opts.help or L["A look in one click: it sets the settings it names and puts the others of these looks back to their defaults. Right-click goes back to the defaults."],
		search = opts.search or "preset, presets, look, style, quick, one click, recommended",
		get = function() return O.PresetOf(presetsOf(opts)) end,
		set = function(v) O.ApplyPreset(presetsOf(opts), v) end,
		choices = function()
			local all = presetsOf(opts)
			local out = {}
			for i, p in ipairs(all) do
				local draw
				if p.draw then
					draw = function(art)
						local function go() p.draw(art, p, O.PresetValues(all, p)) end
						arts[art] = go
						go()
					end
				end
				out[i] = { value = p.value, label = p.label, note = p.note, tag = p.tag, tagTip = p.tagTip, draw = draw, tip = O.PresetSummary(p) }
			end
			return out
		end,
	}
end
