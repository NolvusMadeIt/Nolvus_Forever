local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local SH = W.SHELL
local format, floor, max, min, ipairs, pairs = string.format, math.floor, math.max, math.min, ipairs, pairs
local tostring, tonumber, type = tostring, tonumber, type

-- Nolvus Macros: visual macro builder for WoW Forever.
-- Pick spells from your spellbook, items from your bags/gear, or start from a template;
-- configure targets, conditionals, and /castsequence resets; inspect the plain-English
-- summary and 255-character count; and save/edit/delete/drag real game macros.

local M = {}
UI.Macros = M

local KEY = "Macros"
local MAX_BODY, WARN_AT, NAME_MAX = 255, 220, 16
local ICON_Q = 134400
local LEFT_MIN, LEFT_MAX = 256, 286
local ROW_H, ICON_CELL = 26, 32
local FOOTER_H = 196
local HEADER_H = 68

if ns.RegisterDefaults then
	ns.RegisterDefaults("macros", {
		scope = "char",
		showtip = true,
		usableOnly = true,
		moreConds = false,
	})
end

local function prefGet(k, fallback)
	if ns.Get then
		local v = ns.Get("macros." .. k)
		if v ~= nil then return v end
	end
	return fallback
end

local function prefSet(k, v)
	if ns.Set then ns.Set("macros." .. k, v) end
end

local KINDS = {
	{ key = "cast", label = L["Cast spell"], short = "/cast" },
	{ key = "use", label = L["Use item"], short = "/use" },
	{ key = "castsequence", label = L["Cast sequence"], short = "/castsequence" },
	{ key = "castrandom", label = L["Cast random"], short = "/castrandom" },
	{ key = "equip", label = L["Equip item"], short = "/equip" },
	{ key = "startattack", label = L["Start attack"], short = "/startattack" },
	{ key = "stopattack", label = L["Stop attack"], short = "/stopattack" },
	{ key = "stopcasting", label = L["Stop casting"], short = "/stopcasting" },
	{ key = "petattack", label = L["Pet attack"], short = "/petattack" },
	{ key = "petfollow", label = L["Pet follow"], short = "/petfollow" },
	{ key = "petassist", label = L["Pet assist"], short = "/petassist" },
	{ key = "petpassive", label = L["Pet passive"], short = "/petpassive" },
	{ key = "dismount", label = L["Dismount"], short = "/dismount" },
	{ key = "focus", label = L["Focus target"], short = "/focus" },
	{ key = "cleartarget", label = L["Clear target"], short = "/cleartarget" },
	{ key = "targetenemy", label = L["Target nearest enemy"], short = "/targetenemy" },
	{ key = "assist", label = L["Assist target"], short = "/assist" },
	{ key = "raw", label = L["Custom line"], short = "raw" },
}

local TARGETS = {
	{ key = "", label = L["Current target"], desc = "your current target" },
	{ key = "mouseover", label = L["Mouseover (@mouseover)"], desc = "the unit under your cursor" },
	{ key = "focus", label = L["Focus (@focus)"], desc = "your focus target" },
	{ key = "player", label = L["Self (@player)"], desc = "yourself" },
	{ key = "pet", label = L["Pet (@pet)"], desc = "your pet" },
	{ key = "targettarget", label = L["Target's target"], desc = "your target's target" },
	{ key = "focustarget", label = L["Focus's target"], desc = "your focus's target" },
	{ key = "mouseovertarget", label = L["Mouseover's target"], desc = "your mouseover's target" },
	{ key = "pettarget", label = L["Pet's target"], desc = "your pet's target" },
	{ key = "cursor", label = L["Cursor (@cursor)"], desc = "your cursor location" },
	{ key = "none", label = L["No unit (@none)"], desc = "no specific unit" },
}

local COND_BASIC = {
	{ "mod:shift", L["Shift"], L["True while Shift is held."] },
	{ "mod:ctrl", L["Ctrl"], L["True while Ctrl is held."] },
	{ "mod:alt", L["Alt"], L["True while Alt is held."] },
	{ "mod", L["Any mod"], L["True while Shift, Ctrl, or Alt is held."] },
	{ "nomod", L["No mod"], L["True when no modifier key is held."] },
	{ "combat", L["In combat"], L["True while you are in combat."] },
	{ "nocombat", L["Out of combat"], L["True while you are out of combat."] },
	{ "help", L["Friendly"], L["True when the target can be helped (ally)."] },
	{ "harm", L["Hostile"], L["True when the target can be attacked (enemy)."] },
	{ "nodead", L["Alive"], L["True when the target is alive."] },
	{ "dead", L["Dead"], L["True when the target is dead."] },
	{ "exists", L["Exists"], L["True when the target unit exists."] },
}

local COND_MORE = {
	{ "stealth", L["Stealthed"], L["True while stealthed."] },
	{ "nostealth", L["Not stealthed"], L["True while not stealthed."] },
	{ "mounted", L["Mounted"], L["True while mounted."] },
	{ "nomounted", L["Not mounted"], L["True while not mounted."] },
	{ "pet", L["Pet out"], L["True while you have an active pet."] },
	{ "nopet", L["No pet"], L["True while you have no pet."] },
	{ "channeling", L["Channeling"], L["True while channeling a spell."] },
	{ "group", L["In group"], L["True while in a party or raid."] },
	{ "group:party", L["In party"], L["True while in a party."] },
	{ "group:raid", L["In raid"], L["True while in a raid."] },
	{ "indoors", L["Indoors"], L["True while indoors."] },
	{ "outdoors", L["Outdoors"], L["True while outdoors."] },
	{ "swimming", L["Swimming"], L["True while swimming."] },
	{ "resting", L["Resting"], L["True while in a rested area."] },
	{ "stance:1", L["Stance 1"], L["True while in stance or form 1."] },
	{ "stance:2", L["Stance 2"], L["True while in stance or form 2."] },
	{ "stance:3", L["Stance 3"], L["True while in stance or form 3."] },
}

local COND_DESC = {
	["mod:shift"] = "Shift is held",
	["mod:ctrl"] = "Ctrl is held",
	["mod:alt"] = "Alt is held",
	["mod"] = "a modifier key is held",
	["nomod"] = "no modifier key is held",
	["combat"] = "in combat",
	["nocombat"] = "out of combat",
	["help"] = "target is friendly",
	["harm"] = "target is hostile",
	["nodead"] = "target is alive",
	["dead"] = "target is dead",
	["exists"] = "target exists",
	["stealth"] = "stealthed",
	["nostealth"] = "not stealthed",
	["mounted"] = "mounted",
	["nomounted"] = "not mounted",
	["pet"] = "pet is active",
	["nopet"] = "no pet is active",
	["channeling"] = "channeling",
	["group"] = "in a group",
	["group:party"] = "in a party",
	["group:raid"] = "in a raid",
	["indoors"] = "indoors",
	["outdoors"] = "outdoors",
	["swimming"] = "swimming",
	["resting"] = "resting",
	["stance:1"] = "in stance 1",
	["stance:2"] = "in stance 2",
	["stance:3"] = "in stance 3",
}

local TEMPLATES = {
	{
		id = "cast_attack",
		title = L["Cast + Start Attack"],
		desc = L["Casts your spell and immediately begins auto-attacking."],
		name = "AttackCast",
		showtip = true,
		cmds = {
			{ kind = "cast", action = "" },
			{ kind = "startattack" },
		},
	},
	{
		id = "mouseover_heal",
		title = L["Mouseover Heal (with fallback)"],
		desc = L["Heals mouseover ally if alive, otherwise heals your target."],
		name = "MouseHeal",
		showtip = true,
		cmds = {
			{ kind = "cast", target = "mouseover", conds = { "help", "nodead" }, fallbackTarget = true, action = "" },
		},
	},
	{
		id = "mouseover_harm",
		title = L["Mouseover Enemy Spell"],
		desc = L["Casts on mouseover enemy if alive, otherwise current target."],
		name = "MouseHarm",
		showtip = true,
		cmds = {
			{ kind = "cast", target = "mouseover", conds = { "harm", "nodead" }, fallbackTarget = true, action = "" },
		},
	},
	{
		id = "mod_swap",
		title = L["Modifier Spell Swap (Shift)"],
		desc = L["Casts one spell while holding Shift, another normally."],
		name = "ModSwap",
		showtip = true,
		cmds = {
			{ kind = "cast", conds = { "mod:shift" }, action = "", fallback = "" },
		},
	},
	{
		id = "focus_cc",
		title = L["Stop Casting + Focus Spell"],
		desc = L["Cancels current cast and hits focus (or target) immediately."],
		name = "FocusCast",
		showtip = true,
		cmds = {
			{ kind = "stopcasting" },
			{ kind = "cast", target = "focus", conds = { "harm", "nodead" }, fallbackTarget = true, action = "" },
		},
	},
	{
		id = "trinket_cast",
		title = L["Use Item / Trinket + Spell"],
		desc = L["Activates an on-use item or trinket together with a spell."],
		name = "BurstCast",
		showtip = true,
		cmds = {
			{ kind = "use", action = "" },
			{ kind = "cast", action = "" },
		},
	},
	{
		id = "sequence",
		title = L["Cast Sequence (Reset Target/Combat)"],
		desc = L["Steps through spells one press at a time, resetting cleanly."],
		name = "Sequence",
		showtip = true,
		cmds = {
			{ kind = "castsequence", steps = { "", "" }, reset = { target = true, combat = true } },
		},
	},
	{
		id = "pet_attack",
		title = L["Pet Attack + Spell"],
		desc = L["Sends your pet to attack your target while you cast."],
		name = "PetCast",
		showtip = true,
		cmds = {
			{ kind = "petattack" },
			{ kind = "cast", action = "" },
		},
	},
	{
		id = "target_enemy",
		title = L["Target Nearest Enemy + Cast"],
		desc = L["Grabs the nearest enemy if you have no living target."],
		name = "AutoTarget",
		showtip = true,
		cmds = {
			{ kind = "targetenemy", conds = { "noexists" } },
			{ kind = "targetenemy", conds = { "dead" } },
			{ kind = "cast", action = "" },
		},
	},
	{
		id = "equip_swap",
		title = L["Equip Item / Weapon"],
		desc = L["Equips a chosen bag item when clicked."],
		name = "EquipItem",
		showtip = true,
		cmds = {
			{ kind = "equip", action = "" },
		},
	},
}

local NEEDS_ACTION = { cast = true, use = true, equip = true }
local NEEDS_STEPS = { castsequence = true, castrandom = true }

local root, hub
local parts = {}
local macroRows, pickRows, cmdBlocks = {}, {}, {}
local iconPop, iconCatch, iconCells = nil, nil, {}
local book, spellRanks, bagItems = {}, {}, {}
local macroFilter, pickFilter, iconFilter = "", "", ""
local pickTab = "spells"
local iconTab = "all"
local customBody
local noteText, noteKind
local selectedIndex
local activeCmdIdx = 1
local draft

local function maxAccount()
	return (MacroConsts and MacroConsts.MAX_ACCOUNT_MACROS) or MAX_ACCOUNT_MACROS or 120
end

local function maxCharacter()
	return (MacroConsts and MacroConsts.MAX_CHARACTER_MACROS) or MAX_CHARACTER_MACROS or 30
end

local function combat()
	return InCombatLockdown and InCombatLockdown() and true or false
end

local function trim(s)
	return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function wipe(t)
	for i = #t, 1, -1 do t[i] = nil end
	for k in pairs(t) do t[k] = nil end
	return t
end

local function newCommand(kind)
	return {
		kind = kind or "cast",
		target = "",
		conds = {},
		action = "",
		rank = 0,
		steps = { "" },
		reset = {},
		fallback = "",
		fallbackTarget = false,
		raw = nil,
	}
end

local function cloneCommand(src)
	local c = newCommand(src.kind)
	c.target = src.target or ""
	for i = 1, #(src.conds or {}) do c.conds[i] = src.conds[i] end
	c.action = src.action or ""
	c.rank = src.rank or 0
	c.steps = {}
	for i = 1, #(src.steps or {}) do c.steps[i] = src.steps[i] end
	if #c.steps == 0 then c.steps[1] = "" end
	for k, v in pairs(src.reset or {}) do c.reset[k] = v end
	c.fallback = src.fallback or ""
	c.fallbackTarget = src.fallbackTarget and true or false
	c.raw = src.raw
	return c
end

local function newDraft(perChar)
	local scopeChar = perChar
	if scopeChar == nil then scopeChar = prefGet("scope", "char") == "char" end
	return {
		name = "",
		icon = ICON_Q,
		perChar = scopeChar and true or false,
		showtip = prefGet("showtip", true) and true or false,
		cmds = { newCommand("cast") },
	}
end

draft = newDraft()

local function hasCond(cmd, token)
	for i = 1, #(cmd.conds or {}) do if cmd.conds[i] == token then return i end end
end

local function toggleCond(cmd, token)
	local i = hasCond(cmd, token)
	if i then table.remove(cmd.conds, i) else cmd.conds[#cmd.conds + 1] = token end
end

local function actionText(cmd)
	local name = trim(cmd.action)
	if name == "" then return "" end
	if cmd.kind == "cast" and cmd.rank and cmd.rank > 0 then
		return name .. "(Rank " .. cmd.rank .. ")"
	end
	return name
end

local function clause(cmd)
	local bits = {}
	if cmd.target and cmd.target ~= "" then bits[#bits + 1] = "@" .. cmd.target end
	for i = 1, #(cmd.conds or {}) do bits[#bits + 1] = cmd.conds[i] end
	local head = ""
	if #bits > 0 then head = "[" .. table.concat(bits, ",") .. "]" end
	if cmd.fallbackTarget and head ~= "" then head = head .. "[]" end
	local act = actionText(cmd)
	local fb = trim(cmd.fallback or "")
	if head ~= "" and act ~= "" then
		if fb ~= "" then return head .. " " .. act .. "; " .. fb end
		return head .. " " .. act
	end
	if head ~= "" and act == "" and not NEEDS_ACTION[cmd.kind] and not NEEDS_STEPS[cmd.kind] then
		return head
	end
	if fb ~= "" and act ~= "" then return act .. "; " .. fb end
	return act
end

local function sequencePayload(cmd)
	local names = {}
	for i = 1, #(cmd.steps or {}) do
		local n = trim(cmd.steps[i])
		if n ~= "" then names[#names + 1] = n end
	end
	if #names == 0 then
		local a = actionText(cmd)
		if a ~= "" then names[1] = a end
	end
	local r = cmd.reset or {}
	local keys = {}
	if r.target then keys[#keys + 1] = "target" end
	if r.combat then keys[#keys + 1] = "combat" end
	if r.shift then keys[#keys + 1] = "shift" end
	if r.ctrl then keys[#keys + 1] = "ctrl" end
	if r.alt then keys[#keys + 1] = "alt" end
	if r.seconds and r.seconds > 0 then keys[#keys + 1] = tostring(r.seconds) end
	local body = table.concat(names, ", ")
	if #keys > 0 then
		if body ~= "" then return "reset=" .. table.concat(keys, "/") .. " " .. body end
		return "reset=" .. table.concat(keys, "/")
	end
	return body
end

function M.Assemble(d)
	d = d or draft
	if customBody ~= nil then return customBody end
	local lines = {}
	if d.showtip then lines[#lines + 1] = "#showtooltip" end
	for i = 1, #d.cmds do
		local c = d.cmds[i]
		if c.kind == "raw" then
			if trim(c.raw or "") ~= "" then lines[#lines + 1] = trim(c.raw) end
		else
			local payload
			if NEEDS_STEPS[c.kind] then
				payload = sequencePayload(c)
				local bits = {}
				if c.target and c.target ~= "" then bits[#bits + 1] = "@" .. c.target end
				for n = 1, #(c.conds or {}) do bits[#bits + 1] = c.conds[n] end
				local head = ""
				if #bits > 0 then
					head = "[" .. table.concat(bits, ",") .. "]"
					if c.fallbackTarget then head = head .. "[]" end
					head = head .. " "
				end
				if payload ~= "" or head ~= "" then
					lines[#lines + 1] = "/" .. c.kind .. " " .. head .. payload
				else
					lines[#lines + 1] = "/" .. c.kind
				end
			else
				payload = clause(c)
				if payload ~= "" then
					lines[#lines + 1] = "/" .. c.kind .. " " .. payload
				else
					lines[#lines + 1] = "/" .. c.kind
				end
			end
		end
	end
	return table.concat(lines, "\n")
end

local function parseConds(s)
	local target, conds, fallbackTarget = "", {}, false
	if not s or s == "" then return target, conds, fallbackTarget end
	if s:find("[]", 1, true) then fallbackTarget = true end
	for chunk in s:gmatch("%[([^%]]*)%]") do
		if chunk ~= "" then
			for token in chunk:gmatch("[^,]+") do
				token = trim(token)
				if token:sub(1, 1) == "@" then
					target = token:sub(2)
				elseif token:sub(1, 7):lower() == "target=" then
					target = token:sub(8)
				elseif token ~= "" then
					conds[#conds + 1] = token
				end
			end
		end
	end
	return target, conds, fallbackTarget
end

local function parseLine(line)
	line = trim(line)
	if line == "" then return nil end
	local low = line:lower()
	if low == "#showtooltip" or low:match("^#showtooltip%s+") then return { showtip = true } end
	if low == "#show" or low:match("^#show%s+") then return { showtip = true } end
	local cmd, rest = line:match("^/(%S+)%s*(.*)$")
	if not cmd then return { kind = "raw", raw = line } end
	cmd = cmd:lower()
	local c = newCommand(cmd)
	if NEEDS_STEPS[cmd] then
		local rest2 = rest
		local condPart, tail = rest2:match("^(%b[])%s*(.*)$")
		if condPart then
			local fullHead = condPart
			local rem = tail
			while rem and rem:sub(1, 1) == "[" do
				local nextB, nextTail = rem:match("^(%b[])%s*(.*)$")
				if not nextB then break end
				fullHead = fullHead .. nextB
				rem = nextTail
			end
			c.target, c.conds, c.fallbackTarget = parseConds(fullHead)
			rest2 = trim(rem or "")
		end
		local resetSpec, payload = rest2:match("^reset=([%w/%._]+)%s*(.*)$")
		if not resetSpec then payload = rest2 end
		if resetSpec then
			for tok in resetSpec:gmatch("[^/]+") do
				local lt = tok:lower()
				if lt == "target" then c.reset.target = true
				elseif lt == "combat" then c.reset.combat = true
				elseif lt == "shift" then c.reset.shift = true
				elseif lt == "ctrl" then c.reset.ctrl = true
				elseif lt == "alt" then c.reset.alt = true
				else
					local n = tonumber(lt)
					if n then c.reset.seconds = n end
				end
			end
		end
		c.steps = {}
		for name in (payload or ""):gmatch("[^,]+") do
			c.steps[#c.steps + 1] = trim(name)
		end
		if #c.steps == 0 then c.steps[1] = "" end
		return c
	end
	local known
	for i = 1, #KINDS do if KINDS[i].key == cmd then known = true; break end end
	if not known or cmd == "raw" then c.kind = "raw"; c.raw = line; return c end
	local after = rest
	if rest:sub(1, 1) == "[" then
		local fullHead = ""
		local rem = rest
		while rem and rem:sub(1, 1) == "[" do
			local b, t = rem:match("^(%b[])%s*(.*)$")
			if not b then break end
			fullHead = fullHead .. b
			rem = t
		end
		if fullHead ~= "" then
			c.target, c.conds, c.fallbackTarget = parseConds(fullHead)
			after = rem or ""
		end
	end
	local act, fb = after:match("^(.-);%s*(.*)$")
	if act then c.action, c.fallback = trim(act), trim(fb) else c.action = trim(after) end
	local rank = c.action:match("%(Rank%s*(%d+)%)$")
	if rank then
		c.rank = tonumber(rank)
		c.action = c.action:gsub("%s*%(Rank%s*%d+%)$", "")
	end
	return c
end

function M.Parse(body, base)
	local d = base or newDraft()
	d.showtip = false
	d.cmds = {}
	for line in (body or ""):gmatch("[^\r\n]+") do
		local c = parseLine(line)
		if c then
			if c.showtip then d.showtip = true else d.cmds[#d.cmds + 1] = c end
		end
	end
	if #d.cmds == 0 then d.cmds[1] = newCommand("cast") end
	return d
end

function M.Shorten(body)
	local lines = {}
	for rawLine in (body or ""):gmatch("[^\r\n]+") do
		local line = trim(rawLine)
		if line ~= "" then
			line = line:gsub("(%[[^%]]*)target=([^,%]%s]+)", "%1@%2")
			line = line:gsub("%s*,%s*", ",")
			line = line:gsub("%s*;%s*", ";")
			line = line:gsub("%s*%[%s*", "[")
			line = line:gsub("^(/%S+)%[", "%1 [")
			line = line:gsub("%s*%]%s*", "]")
			line = line:gsub("%]([^%[%s;])", "] %1")
			line = line:gsub("  +", " ")
			if line:lower():match("^#showtooltip%s+") then
				line = "#showtooltip"
			end
			lines[#lines + 1] = trim(line)
		end
	end
	return table.concat(lines, "\n")
end

local function describeConds(cmd)
	local bits = {}
	for i = 1, #(cmd.conds or {}) do
		local tok = cmd.conds[i]
		bits[#bits + 1] = COND_DESC[tok] or tok
	end
	return bits
end

local function targetPhrase(targetKey)
	if not targetKey or targetKey == "" then return "current target" end
	for i = 1, #TARGETS do
		if TARGETS[i].key == targetKey then return TARGETS[i].desc or targetKey end
	end
	return targetKey
end

function M.Explain(dOrBody)
	local d = type(dOrBody) == "string" and M.Parse(dOrBody, newDraft()) or (dOrBody or draft)
	local partsOut = {}
	if d.showtip then
		partsOut[#partsOut + 1] = L["Shows dynamic icon & tooltip."]
	end
	for i = 1, #d.cmds do
		local c = d.cmds[i]
		if c.kind == "raw" then
			if trim(c.raw or "") ~= "" then
				partsOut[#partsOut + 1] = format(L["Runs %s."], trim(c.raw))
			end
		elseif NEEDS_STEPS[c.kind] then
			local steps = {}
			for s = 1, #(c.steps or {}) do
				local st = trim(c.steps[s])
				if st ~= "" then steps[#steps + 1] = st end
			end
			local listStr = #steps > 0 and table.concat(steps, " -> ") or L["(add steps)"]
			local rBits = {}
			local r = c.reset or {}
			if r.target then rBits[#rBits + 1] = L["target changes"] end
			if r.combat then rBits[#rBits + 1] = L["combat ends/starts"] end
			if r.shift then rBits[#rBits + 1] = "Shift" end
			if r.ctrl then rBits[#rBits + 1] = "Ctrl" end
			if r.alt then rBits[#rBits + 1] = "Alt" end
			if r.seconds and r.seconds > 0 then rBits[#rBits + 1] = format(L["%ds"], r.seconds) end
			local resetNote = #rBits > 0 and (" (" .. format(L["resets on %s"], table.concat(rBits, ", ")) .. ")") or ""
			if c.kind == "castsequence" then
				partsOut[#partsOut + 1] = format(L["Steps through: %s%s."], listStr, resetNote)
			else
				partsOut[#partsOut + 1] = format(L["Randomly casts: %s."], listStr)
			end
		elseif NEEDS_ACTION[c.kind] then
			local act = actionText(c)
			if act ~= "" then
				local verb = c.kind == "use" and L["Uses"] or (c.kind == "equip" and L["Equips"] or L["Casts"])
				local tgt = targetPhrase(c.target)
				local conds = describeConds(c)
				local condStr = #conds > 0 and (" " .. format(L["when %s"], table.concat(conds, ", "))) or ""
				local fb = trim(c.fallback or "")
				local fbStr = ""
				if fb ~= "" then
					fbStr = "; " .. format(L["otherwise %s"], fb)
				elseif c.fallbackTarget and c.target ~= "" then
					fbStr = ", " .. L["or falls back to current target"]
				end
				local onStr = c.kind == "cast" and (" " .. format(L["on %s"], tgt)) or ""
				partsOut[#partsOut + 1] = format("%s %s%s%s%s.", verb, act, onStr, condStr, fbStr)
			end
		else
			local conds = describeConds(c)
			local condStr = #conds > 0 and (" " .. format(L["when %s"], table.concat(conds, ", "))) or ""
			partsOut[#partsOut + 1] = format("/%s%s.", c.kind, condStr)
		end
	end
	if #partsOut == 0 then
		return L["Pick a spell, item, or template on the left to start building."]
	end
	return table.concat(partsOut, " ")
end

function M.Validate(d, body)
	local errors, warnings = {}, {}
	body = body or M.Assemble(d)
	local len = #body
	if combat() then
		errors[#errors + 1] = L["Macros cannot be saved in combat."]
	end
	if len > MAX_BODY then
		errors[#errors + 1] = format(L["Too long: %d / %d characters."], len, MAX_BODY)
	elseif len >= WARN_AT then
		warnings[#warnings + 1] = L["Close to the 255-character limit."]
	end
	for line in body:gmatch("[^\r\n]+") do
		local depth = 0
		local bad = false
		for i = 1, #line do
			local ch = line:sub(i, i)
			if ch == "[" then depth = depth + 1
			elseif ch == "]" then depth = depth - 1; if depth < 0 then bad = true; break end end
		end
		if bad or depth ~= 0 then
			errors[#errors + 1] = L["Unmatched [ ] brackets in macro text."]
			break
		end
	end
	local parsed = customBody ~= nil and M.Parse(body, newDraft()) or d
	local castCount, hasSeq = 0, false
	for i = 1, #(parsed.cmds or {}) do
		local k = parsed.cmds[i].kind
		if k == "cast" and trim(parsed.cmds[i].action) ~= "" then castCount = castCount + 1 end
		if k == "castsequence" then hasSeq = true end
	end
	if hasSeq then
		warnings[#warnings + 1] = L["Castsequence advances one step per button press; it does not auto-cast."]
	elseif castCount > 1 then
		warnings[#warnings + 1] = L["Multiple /cast lines only cast the first spell on the GCD; use Cast sequence or Modifier conditions instead."]
	end
	return errors, warnings
end

local function setIcon(tex, icon)
	if type(icon) == "number" then
		tex:SetTexture(icon)
	elseif type(icon) == "string" and icon ~= "" then
		if icon:find("^%d+$") then
			tex:SetTexture(tonumber(icon))
		elseif icon:find("[\\/]") then
			tex:SetTexture(icon)
		else
			tex:SetTexture("Interface\\Icons\\" .. icon)
		end
	else
		tex:SetTexture(ICON_Q)
	end
end

local function iconValue(icon)
	if type(icon) == "number" then return icon end
	if type(icon) == "string" and icon:find("^%d+$") then return tonumber(icon) end
	return icon or ICON_Q
end

------------------------------------------------------------------------
-- Spellbook & Bag / Equipped Items
------------------------------------------------------------------------
local function parseRankNum(sub)
	if type(sub) ~= "string" then return nil end
	local r = sub:match("Rank%s*(%d+)") or sub:match("(%d+)")
	return r and tonumber(r) or nil
end

local function addSpellEntry(list, seen, ranksByName, name, sub, icon, id, passive, isPet)
	if not name or name == "" or passive then return end
	local r = parseRankNum(sub)
	if r then
		local t = ranksByName[name]
		if not t then t = {}; ranksByName[name] = t end
		local exists = false
		for i = 1, #t do if t[i] == r then exists = true; break end end
		if not exists then t[#t + 1] = r end
	end
	local rec = seen[name]
	if not rec then
		rec = { name = name, sub = sub, icon = icon, id = id, isPet = isPet and true or false }
		seen[name] = rec
		list[#list + 1] = rec
	else
		local curR = parseRankNum(rec.sub) or 0
		if (r or 0) >= curR then
			if icon then rec.icon = icon end
			if id then rec.id = id end
			if sub and sub ~= "" then rec.sub = sub end
		end
	end
end

function M.ReadBook()
	local list, seen, ranksByName = {}, {}, {}
	local SB = rawget(_G, "C_SpellBook")
	local E = rawget(_G, "Enum")
	if type(SB) == "table" and SB.GetNumSpellBookSkillLines and SB.GetSpellBookItemInfo then
		local banks = type(E) == "table" and E.SpellBookSpellBank or nil
		local future = type(E) == "table" and E.SpellBookItemType and E.SpellBookItemType.FutureSpell or nil
		local okN, n = pcall(SB.GetNumSpellBookSkillLines)
		for line = 1, (okN and tonumber(n)) or 0 do
			local ok, info = pcall(SB.GetSpellBookSkillLineInfo, line)
			if ok and type(info) == "table" and not info.shouldHide then
				local off, cnt = tonumber(info.itemIndexOffset), tonumber(info.numSpellBookItems)
				if off and cnt then
					for slot = off + 1, off + cnt do
						local okI, item = pcall(SB.GetSpellBookItemInfo, slot, banks and banks.Player or 0)
						if okI and type(item) == "table" then
							if future == nil or item.itemType ~= future then
								addSpellEntry(list, seen, ranksByName, item.name, item.subName, item.iconID, item.spellID, item.isPassive, false)
							end
						end
					end
				end
			end
		end
		if banks and banks.Pet and SB.HasPetSpells then
			local okP, np = pcall(SB.HasPetSpells)
			for slot = 1, (okP and tonumber(np)) or 0 do
				local okI, item = pcall(SB.GetSpellBookItemInfo, slot, banks.Pet)
				if okI and type(item) == "table" then
					addSpellEntry(list, seen, ranksByName, item.name, item.subName, item.iconID, item.spellID, item.isPassive, true)
				end
			end
		end
	elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
		local function scanBook(bookType, startSlot, endSlot, isPet)
			for i = startSlot, endSlot do
				local skip = false
				local id
				if GetSpellBookItemInfo then
					local okB, sType, sID = pcall(GetSpellBookItemInfo, i, bookType)
					if okB then
						if sType == "FUTURESPELL" then skip = true end
						if type(sID) == "number" then id = sID end
					end
				end
				if not skip then
					local okN, name, sub = pcall(GetSpellBookItemName, i, bookType)
					local icon
					if GetSpellBookItemTexture then
						local okI, tex = pcall(GetSpellBookItemTexture, i, bookType)
						if okI then icon = tex end
					end
					local passive = false
					if IsPassiveSpell then
						local okP, isP = pcall(IsPassiveSpell, i, bookType)
						if okP and isP == true then passive = true end
					end
					if okN then addSpellEntry(list, seen, ranksByName, name, sub, icon, id, passive, isPet) end
				end
			end
		end
		local playerBook = BOOKTYPE_SPELL or "spell"
		local okT, tabs = pcall(GetNumSpellTabs)
		for t = 1, (okT and tonumber(tabs)) or 0 do
			local ok, _, _, offset, num = pcall(GetSpellTabInfo, t)
			offset, num = tonumber(offset), tonumber(num)
			if ok and offset and num then
				scanBook(playerBook, offset + 1, offset + num, false)
			end
		end
		if HasPetSpells then
			local okP, np = pcall(HasPetSpells)
			if okP and tonumber(np) and tonumber(np) > 0 then
				scanBook(BOOKTYPE_PET or "pet", 1, tonumber(np), true)
			end
		end
	end
	for _, rlist in pairs(ranksByName) do table.sort(rlist) end
	table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
	return list, ranksByName
end

local function itemInfo(itemID)
	if not itemID then return nil end
	local name, icon
	if C_Item and C_Item.GetItemInfo then
		local ok, n, _, _, _, _, _, _, _, _, tex = pcall(C_Item.GetItemInfo, itemID)
		if ok and n then name, icon = n, tex end
	end
	if not name and GetItemInfo then
		local ok, n, _, _, _, _, _, _, _, _, tex = pcall(GetItemInfo, itemID)
		if ok and n then name, icon = n, tex end
	end
	if not name and ns.Compat and ns.Compat.GetItemName then
		name = ns.Compat.GetItemName(itemID)
	end
	if not name and ns.Compat and ns.Compat.RequestItem then
		ns.Compat.RequestItem(itemID)
	end
	if not icon and ns.Compat and ns.Compat.ItemIcon then
		icon = ns.Compat.ItemIcon(itemID)
	end
	local usable = false
	if C_Item and C_Item.GetItemSpell then
		local ok, sp = pcall(C_Item.GetItemSpell, itemID)
		if ok and sp ~= nil then usable = true end
	elseif GetItemSpell then
		local ok, sp = pcall(GetItemSpell, itemID)
		if ok and sp ~= nil then usable = true end
	end
	local equippable = false
	if C_Item and C_Item.IsEquippableItem then
		local ok, eq = pcall(C_Item.IsEquippableItem, itemID)
		if ok and eq == true then equippable = true end
	elseif IsEquippableItem then
		local ok, eq = pcall(IsEquippableItem, itemID)
		if ok and eq == true then equippable = true end
	end
	return name, icon, usable, equippable
end

function M.ReadItems()
	local list, seen = {}, {}
	local function add(id, iconHint, nameHint, count, equipped)
		if not id or seen[id] then return end
		seen[id] = true
		local name, icon, usable, equippable = itemInfo(id)
		name = name or nameHint
		if not name or name == "" then return end
		icon = icon or iconHint or ICON_Q
		list[#list + 1] = {
			id = id,
			name = name,
			icon = icon,
			count = count or 1,
			equipped = equipped and true or false,
			usable = usable,
			equippable = equippable or equipped,
		}
	end
	if GetInventoryItemID then
		for slot = 1, 19 do
			local ok, id = pcall(GetInventoryItemID, "player", slot)
			if ok and id then
				local tex = GetInventoryItemTexture and select(2, pcall(GetInventoryItemTexture, "player", slot)) or nil
				add(id, tex, nil, 1, true)
			end
		end
	end
	local C = rawget(_G, "C_Container")
	local maxBag = NUM_BAG_SLOTS or 4
	if C and C.GetContainerNumSlots and C.GetContainerItemInfo then
		for bag = 0, maxBag do
			local okN, slots = pcall(C.GetContainerNumSlots, bag)
			for slot = 1, (okN and tonumber(slots)) or 0 do
				local okI, info = pcall(C.GetContainerItemInfo, bag, slot)
				if okI and type(info) == "table" and info.itemID then
					add(info.itemID, info.iconFileID, info.itemName, info.stackCount, false)
				end
			end
		end
	elseif GetContainerNumSlots and GetContainerItemInfo then
		for bag = 0, maxBag do
			local okN, slots = pcall(GetContainerNumSlots, bag)
			for slot = 1, (okN and tonumber(slots)) or 0 do
				local okI, tex, count, _, _, _, _, link, _, _, itemID = pcall(GetContainerItemInfo, bag, slot)
				if okI and itemID then
					local nameFromLink = type(link) == "string" and link:match("%[(.-)%]") or nil
					add(itemID, tex, nameFromLink, count, false)
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.usable ~= b.usable then return a.usable end
		if a.equipped ~= b.equipped then return a.equipped end
		return a.name:lower() < b.name:lower()
	end)
	return list
end

------------------------------------------------------------------------
-- Game macros
------------------------------------------------------------------------
local function slotCounts()
	local ok, acc, ch = pcall(GetNumMacros)
	if not ok then return 0, 0 end
	return tonumber(acc) or 0, tonumber(ch) or 0
end

function M.ListMacros(perChar)
	local acc, ch = slotCounts()
	local out = {}
	local base, n
	if perChar then
		base, n = maxAccount(), ch
	else
		base, n = 0, acc
	end
	for i = 1, n do
		local idx = base + i
		local ok, name, icon, body = pcall(GetMacroInfo, idx)
		if ok and name then
			out[#out + 1] = { index = idx, name = name, icon = icon, body = body }
		end
	end
	return out, n, perChar and maxCharacter() or maxAccount()
end

local function findIndexByName(name)
	if not (name and GetMacroIndexByName) then return nil end
	local ok, i = pcall(GetMacroIndexByName, name)
	i = ok and tonumber(i) or nil
	return (i and i > 0) and i or nil
end

------------------------------------------------------------------------
-- UI helpers & state mutations
------------------------------------------------------------------------
local relayout

local function setNote(text, kind)
	noteText, noteKind = text, kind
	if parts.Note and relayout then relayout() end
end

local function bodyNow()
	return M.Assemble(draft)
end

local function touch(keepCustom)
	if not keepCustom then customBody = nil end
	if relayout then relayout() end
end

local function activeCommand()
	if not draft or #draft.cmds == 0 then return nil end
	if activeCmdIdx < 1 or activeCmdIdx > #draft.cmds then activeCmdIdx = 1 end
	return draft.cmds[activeCmdIdx]
end

local function focusFirstEmptyCmd()
	for i = 1, #draft.cmds do
		local c = draft.cmds[i]
		if NEEDS_ACTION[c.kind] and trim(c.action) == "" then activeCmdIdx = i; return end
		if NEEDS_STEPS[c.kind] then
			for s = 1, #(c.steps or {}) do
				if trim(c.steps[s]) == "" then activeCmdIdx = i; return end
			end
		end
	end
end

local function pickSpell(sp)
	if not sp then return end
	if customBody ~= nil then
		draft = M.Parse(customBody, draft)
		customBody = nil
	end
	local cmd = activeCommand()
	if not (cmd and (NEEDS_ACTION[cmd.kind] or NEEDS_STEPS[cmd.kind])) then
		cmd = nil
		for i = 1, #draft.cmds do
			if NEEDS_ACTION[draft.cmds[i].kind] or NEEDS_STEPS[draft.cmds[i].kind] then
				cmd = draft.cmds[i]
				activeCmdIdx = i
				break
			end
		end
		if not cmd then
			cmd = newCommand("cast")
			draft.cmds[#draft.cmds + 1] = cmd
			activeCmdIdx = #draft.cmds
		end
	end
	if cmd.kind == "use" or cmd.kind == "equip" then
		cmd.kind = "cast"
	end
	if NEEDS_STEPS[cmd.kind] then
		local steps = cmd.steps
		local placed
		for i = 1, #steps do
			if trim(steps[i]) == "" then steps[i] = sp.name; placed = true; break end
		end
		if not placed then steps[#steps + 1] = sp.name end
	else
		cmd.action = sp.name
		cmd.rank = 0
	end
	if (not draft.name or trim(draft.name) == "") and selectedIndex == nil then
		draft.name = sp.name:sub(1, NAME_MAX)
	end
	if draft.icon == ICON_Q and sp.icon and not draft.showtip then
		draft.icon = sp.icon
	end
	setNote(nil)
	touch()
end

local function pickItem(item)
	if not item then return end
	if customBody ~= nil then
		draft = M.Parse(customBody, draft)
		customBody = nil
	end
	local cmd = activeCommand()
	if cmd and NEEDS_STEPS[cmd.kind] then
		local steps = cmd.steps
		local placed
		for i = 1, #steps do
			if trim(steps[i]) == "" then steps[i] = item.name; placed = true; break end
		end
		if not placed then steps[#steps + 1] = item.name end
	elseif cmd and (cmd.kind == "use" or cmd.kind == "equip") then
		cmd.action = item.name
	elseif cmd and cmd.kind == "cast" and trim(cmd.action) == "" then
		cmd.kind = item.usable and "use" or "equip"
		cmd.action = item.name
	else
		cmd = newCommand(item.usable and "use" or "equip")
		cmd.action = item.name
		draft.cmds[#draft.cmds + 1] = cmd
		activeCmdIdx = #draft.cmds
	end
	if (not draft.name or trim(draft.name) == "") and selectedIndex == nil then
		draft.name = item.name:sub(1, NAME_MAX)
	end
	if draft.icon == ICON_Q and item.icon and not draft.showtip then
		draft.icon = item.icon
	end
	setNote(nil)
	touch()
end

local function applyTemplate(tpl)
	if not tpl then return end
	selectedIndex = nil
	customBody = nil
	local keepScope = draft and draft.perChar
	draft = newDraft(keepScope)
	draft.name = (tpl.name or "Macro"):sub(1, NAME_MAX)
	draft.showtip = tpl.showtip and true or false
	draft.cmds = {}
	for i = 1, #tpl.cmds do
		draft.cmds[i] = cloneCommand(tpl.cmds[i])
	end
	activeCmdIdx = 1
	focusFirstEmptyCmd()
	if parts.Name then parts.Name:SetText(draft.name) end
	setNote(L["Template loaded. Pick a spell or item on the left to fill empty slots."], "ok")
	touch()
end

local function editBox(parent, opts)
	opts = opts or {}
	local e = CreateFrame("EditBox", nil, parent)
	e:SetAutoFocus(false)
	e:SetHeight(opts.height or 26)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetTextInsets(8, 8, opts.multi and 6 or 0, opts.multi and 6 or 0)
	if opts.letters then e:SetMaxLetters(opts.letters) end
	if opts.numeric then e:SetNumeric(true) end
	if opts.multi then e:SetMultiLine(true) end
	Theme.Skin(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true); if opts.onFocus then opts.onFocus() end end)
	e:SetScript("OnEditFocusLost", function(self) Theme.SetFocused(self, false) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self)
		if not self:IsMultiLine() then self:ClearFocus() end
		if opts.onEnter then opts.onEnter(self) end
	end)
	if opts.onChange then
		e:SetScript("OnTextChanged", function(self, user)
			if user then opts.onChange(self:GetText() or "") end
		end)
	end
	return e
end

local function menuButton(parent, getLabel, items)
	local b = W.Button(parent, getLabel(), function(self)
		local list = type(items) == "function" and items() or items
		W.ShowMenu(self, list, { point = "TOPLEFT", relPoint = "BOTTOMLEFT" })
	end, { compact = true, height = 22 })
	b.psGetLabel = getLabel
	return b
end

local function kindLabel(key)
	for i = 1, #KINDS do if KINDS[i].key == key then return KINDS[i].label end end
	return key
end

local function targetLabel(key)
	for i = 1, #TARGETS do if TARGETS[i].key == key then return TARGETS[i].label end end
	return key ~= "" and key or L["Current target"]
end

------------------------------------------------------------------------
-- Searchable Icon picker
------------------------------------------------------------------------
local iconAll, iconFiltered, iconOff = {}, {}, 0
local ICON_COLS, ICON_ROWS = 9, 6

local function collectIcons()
	wipe(iconAll)
	local seen = {}
	local function add(v, kind, searchName)
		if v == nil or v == "" then return end
		if type(v) == "string" and v:find("^%d+$") then v = tonumber(v) end
		local rec = seen[v]
		if rec then
			if searchName and searchName ~= "" then
				rec.search = rec.search .. " " .. searchName:lower()
			end
			return
		end
		local label = type(v) == "string" and v:lower() or ""
		if searchName and searchName ~= "" then label = label .. " " .. searchName:lower() end
		rec = { icon = v, kind = kind, search = label }
		seen[v] = rec
		iconAll[#iconAll + 1] = rec
	end
	add(ICON_Q, "book", "question mark auto dynamic")
	for i = 1, #book do if book[i].icon then add(book[i].icon, "book", book[i].name) end end
	for i = 1, #bagItems do if bagItems[i].icon then add(bagItems[i].icon, "items", bagItems[i].name) end end
	local function fill(fn, kind)
		if type(fn) ~= "function" then return end
		local t = {}
		pcall(fn, t)
		for i = 1, #t do add(t[i], kind) end
	end
	fill(rawget(_G, "GetLooseMacroIcons"), "spells")
	fill(rawget(_G, "GetMacroIcons"), "spells")
	fill(rawget(_G, "GetLooseMacroItemIcons"), "items")
	fill(rawget(_G, "GetMacroItemIcons"), "items")
end

local function filterIcons()
	wipe(iconFiltered)
	local q = trim(iconFilter):lower()
	for i = 1, #iconAll do
		local rec = iconAll[i]
		local matchTab = iconTab == "all" or rec.kind == iconTab or (iconTab == "spells" and rec.kind == "book")
		if matchTab and (q == "" or rec.search:find(q, 1, true)) then
			iconFiltered[#iconFiltered + 1] = rec
			if #iconFiltered >= 1200 then break end
		end
	end
end

local function hideIconPop()
	if iconPop then iconPop:Hide() end
	if iconCatch then iconCatch:Hide() end
end

local function paintIconGrid()
	if not iconPop then return end
	local pageSize = ICON_COLS * ICON_ROWS
	local totalPages = max(1, math.ceil(#iconFiltered / pageSize))
	local maxOff = max(0, math.ceil(#iconFiltered / ICON_COLS) - ICON_ROWS)
	if iconOff > maxOff then iconOff = maxOff end
	if iconOff < 0 then iconOff = 0 end
	local start = iconOff * ICON_COLS
	local curPage = floor(iconOff / ICON_ROWS) + 1
	if iconPop.Page then
		iconPop.Page:SetText(format("%d / %d", min(curPage, totalPages), totalPages))
	end
	for i, cell in ipairs(iconCells) do
		local rec = iconFiltered[start + i]
		if rec then
			setIcon(cell.Tex, rec.icon)
			cell.psRec = rec
			local sel = iconValue(draft.icon) == iconValue(rec.icon)
			if cell.Sel then cell.Sel:SetShown(sel) end
			cell:Show()
		else
			cell:Hide()
		end
	end
	if iconPop.Empty then
		iconPop.Empty:SetShown(#iconFiltered == 0)
	end
end

local function showIconPop()
	collectIcons()
	filterIcons()
	iconOff = 0
	if not iconPop then
		iconCatch = CreateFrame("Button", "NolvusMacroIconCatch", UIParent)
		iconCatch:SetAllPoints(UIParent)
		iconCatch:SetFrameStrata("FULLSCREEN_DIALOG")
		iconCatch:EnableMouse(true)
		iconCatch:SetScript("OnClick", hideIconPop)

		iconPop = CreateFrame("Frame", "NolvusMacroIcons", UIParent)
		iconPop:SetFrameStrata("FULLSCREEN_DIALOG")
		iconPop:SetFrameLevel(20)
		local popW = ICON_COLS * (ICON_CELL + 4) + 20
		local popH = ICON_ROWS * (ICON_CELL + 4) + 104
		iconPop:SetSize(popW, popH)
		Theme.Skin(iconPop, "window")
		iconPop:EnableMouseWheel(true)
		iconPop:SetScript("OnMouseWheel", function(_, delta)
			iconOff = iconOff - delta * 2
			paintIconGrid()
		end)

		iconPop.Title = W.Text(iconPop, "label", "text")
		iconPop.Title:SetPoint("TOPLEFT", iconPop, "TOPLEFT", 10, -10)
		iconPop.Title:SetText(L["Pick an icon"])

		iconPop.Close = W.IconButton(iconPop, "close", 20, L["Close"], hideIconPop, 12)
		iconPop.Close:SetPoint("TOPRIGHT", iconPop, "TOPRIGHT", -8, -8)

		iconPop.Search = W.SearchBox(iconPop, L["Search icons or spell names"], function(text)
			iconFilter = text or ""
			iconOff = 0
			filterIcons()
			paintIconGrid()
		end)
		iconPop.Search:SetPoint("TOPLEFT", iconPop, "TOPLEFT", 10, -32)
		iconPop.Search:SetPoint("TOPRIGHT", iconPop, "TOPRIGHT", -10, -32)

		iconPop.tabs = {}
		local tx = 10
		for _, spec in ipairs({
			{ "all", L["All"] },
			{ "book", L["My spells"] },
			{ "spells", L["Spells"] },
			{ "items", L["Items"] },
		}) do
			local b = CreateFrame("Button", nil, iconPop)
			b:SetHeight(20)
			b.psFill = W.Fill(b, "panel")
			W.Hover(b)
			b.Label = W.Text(b, "small", "text")
			b.Label:SetPoint("CENTER")
			b.Label:SetText(spec[2])
			b:SetWidth(max(44, floor((b.Label:GetStringWidth() or 0) + 14 + 0.5)))
			b:SetPoint("TOPLEFT", iconPop, "TOPLEFT", tx, -68)
			tx = tx + b:GetWidth() + 4
			b.psKey = spec[1]
			b:SetScript("OnClick", function(self)
				iconTab = self.psKey
				iconOff = 0
				for _, tb in ipairs(iconPop.tabs) do
					local on = tb.psKey == iconTab
					W.Color(tb.Label, on and "onAccent" or "text")
					if on then
						local r, g, bb = Theme.Accent()
						tb.psFill:SetVertexColor(r, g, bb, 1)
					else
						W.Color(tb.psFill, "panel")
					end
				end
				filterIcons()
				paintIconGrid()
			end)
			iconPop.tabs[#iconPop.tabs + 1] = b
		end

		iconPop.Next = W.Button(iconPop, ">", function() iconOff = iconOff + ICON_ROWS; paintIconGrid() end, { compact = true, height = 20 })
		iconPop.Prev = W.Button(iconPop, "<", function() iconOff = iconOff - ICON_ROWS; paintIconGrid() end, { compact = true, height = 20 })
		iconPop.Page = W.Text(iconPop, "small", "textMuted")
		iconPop.Next:SetPoint("TOPRIGHT", iconPop, "TOPRIGHT", -10, -68)
		iconPop.Page:SetPoint("RIGHT", iconPop.Next, "LEFT", -6, 0)
		iconPop.Prev:SetPoint("RIGHT", iconPop.Page, "LEFT", -6, 0)

		iconPop.Empty = W.Text(iconPop, "note", "textMuted")
		iconPop.Empty:SetPoint("CENTER", iconPop, "CENTER", 0, -24)
		iconPop.Empty:SetText(L["No icons match."])
		iconPop.Empty:Hide()

		for i = 1, ICON_COLS * ICON_ROWS do
			local cell = CreateFrame("Button", nil, iconPop)
			cell:SetSize(ICON_CELL, ICON_CELL)
			local col = (i - 1) % ICON_COLS
			local row = floor((i - 1) / ICON_COLS)
			cell:SetPoint("TOPLEFT", iconPop, "TOPLEFT", 10 + col * (ICON_CELL + 4), -(96 + row * (ICON_CELL + 4)))
			cell.Tex = cell:CreateTexture(nil, "ARTWORK")
			cell.Tex:SetAllPoints(cell)
			cell.Sel = cell:CreateTexture(nil, "OVERLAY")
			cell.Sel:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
			cell.Sel:SetBlendMode("ADD")
			cell.Sel:SetAllPoints(cell)
			cell.Sel:Hide()
			W.Hover(cell)
			cell:SetScript("OnEnter", function(self)
				if self.psRec then
					local label = type(self.psRec.icon) == "string" and self.psRec.icon or tostring(self.psRec.icon)
					W.Tooltip(self, "ANCHOR_RIGHT", label)
				end
			end)
			cell:SetScript("OnLeave", W.HideTip)
			cell:SetScript("OnClick", function(self)
				if self.psRec then
					draft.icon = self.psRec.icon
					hideIconPop()
					touch()
				end
			end)
			iconCells[i] = cell
		end
	end
	for _, tb in ipairs(iconPop.tabs) do
		local on = tb.psKey == iconTab
		W.Color(tb.Label, on and "onAccent" or "text")
		if on then
			local r, g, bb = Theme.Accent()
			tb.psFill:SetVertexColor(r, g, bb, 1)
		else
			W.Color(tb.psFill, "panel")
		end
	end
	iconPop:ClearAllPoints()
	iconPop:SetPoint("TOPLEFT", parts.Icon, "BOTTOMLEFT", 0, -4)
	iconCatch:Show()
	iconPop:Show()
	paintIconGrid()
end

------------------------------------------------------------------------
-- Save / Load / Duplicate / Pickup / Delete
------------------------------------------------------------------------
local function loadMacro(rec, perChar)
	selectedIndex = rec and rec.index or nil
	customBody = nil
	activeCmdIdx = 1
	if rec then
		draft = M.Parse(rec.body or "")
		draft.name = rec.name or ""
		draft.icon = rec.icon or ICON_Q
		local accMax = maxAccount()
		draft.perChar = rec.index and rec.index > accMax or false
	else
		local scope = perChar
		if scope == nil and draft then scope = draft.perChar end
		draft = newDraft(scope)
	end
	if parts.Name then parts.Name:SetText(draft.name or "") end
	setNote(nil)
	touch()
end

local function createNewCopy()
	if combat() then setNote(L["Macros cannot be saved in combat."], "danger"); return end
	local base = trim(draft.name or "")
	if base == "" then base = "Macro" end
	local name = base:sub(1, NAME_MAX)
	if findIndexByName(name) then
		for n = 2, 99 do
			local suf = tostring(n)
			local cand = base:sub(1, NAME_MAX - #suf) .. suf
			if not findIndexByName(cand) then name = cand; break end
		end
	end
	local body = bodyNow()
	if #body > MAX_BODY then setNote(format(L["Too long: %d / %d"], #body, MAX_BODY), "danger"); return end
	local acc, ch = slotCounts()
	local accMax, chMax = maxAccount(), maxCharacter()
	local used = draft.perChar and ch or acc
	local cap = draft.perChar and chMax or accMax
	if used >= cap then setNote(L["No free slots in this list."], "danger"); return end
	local icon = iconValue(draft.icon or ICON_Q)
	local ok, index = pcall(CreateMacro, name, icon, body, draft.perChar and true or false)
	if not ok or not tonumber(index) then setNote(L["The game did not save it."], "danger"); return end
	selectedIndex = tonumber(index)
	draft.name = name
	if parts.Name then parts.Name:SetText(name) end
	setNote(L["Saved as new copy."], "ok")
	touch(customBody ~= nil)
end

local function saveMacro()
	if combat() then setNote(L["Macros cannot be saved in combat."], "danger"); return end
	local name = trim(draft.name or "")
	if name == "" then setNote(L["Enter a name."], "danger"); return end
	name = name:sub(1, NAME_MAX)
	local body = bodyNow()
	if #body > MAX_BODY then setNote(format(L["Too long: %d / %d"], #body, MAX_BODY), "danger"); return end
	local acc, ch = slotCounts()
	local accMax, chMax = maxAccount(), maxCharacter()
	local icon = iconValue(draft.icon or ICON_Q)
	if selectedIndex then
		local ok = pcall(EditMacro, selectedIndex, name, icon, body)
		if not ok then setNote(L["The game did not save it."], "danger"); return end
		setNote(L["Updated."], "ok")
		touch(customBody ~= nil)
		return
	end
	local existing = findIndexByName(name)
	if existing then setNote(L["A macro with this name already exists."], "danger"); return end
	local used = draft.perChar and ch or acc
	local cap = draft.perChar and chMax or accMax
	if used >= cap then setNote(L["No free slots in this list."], "danger"); return end
	local ok, index = pcall(CreateMacro, name, icon, body, draft.perChar and true or false)
	if not ok or not tonumber(index) then setNote(L["The game did not save it."], "danger"); return end
	selectedIndex = tonumber(index)
	setNote(L["Saved."], "ok")
	touch(customBody ~= nil)
end

local function pickupMacro(idx)
	idx = idx or selectedIndex
	if combat() then setNote(L["Macros cannot be saved in combat."], "danger"); return end
	if not idx then setNote(L["Save this macro first."], "danger"); return end
	if ClearCursor then pcall(ClearCursor) end
	local ok = pcall(PickupMacro, idx)
	if ok then setNote(L["On your cursor. Drop it on an action bar."], "ok") else setNote(L["The game did not save it."], "danger") end
end

local function deleteMacro()
	if combat() then setNote(L["Macros cannot be saved in combat."], "danger"); return end
	if not selectedIndex or not DeleteMacro then return end
	pcall(DeleteMacro, selectedIndex)
	loadMacro(nil)
	setNote(L["Deleted."], "ok")
end

------------------------------------------------------------------------
-- Widget builders
------------------------------------------------------------------------
local function chip(parent, text, onClick, tip)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(22)
	b.psFill = W.Fill(b, "panel")
	W.Hover(b)
	b.Label = W.Text(b, "small", "text")
	b.Label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Label:SetText(text)
	b:SetWidth(max(36, floor((b.Label:GetStringWidth() or 0) + 14 + 0.5)))
	b:SetScript("OnClick", onClick)
	if tip then
		b.psTip = tip
		b:SetScript("OnEnter", W.SimpleTip)
		b:SetScript("OnLeave", W.HideTip)
	end
	b.psOn = false
	function b:SetOn(on)
		self.psOn = on and true or false
		W.Color(self.Label, on and "onAccent" or "text")
		if self.psFill then
			if on then
				local r, g, bb = Theme.Accent()
				self.psFill:SetVertexColor(r, g, bb, 1)
			else
				W.Color(self.psFill, "panel")
			end
		end
	end
	return b
end

local function rowBtn(parent)
	local r = CreateFrame("Button", nil, parent)
	r:SetHeight(ROW_H)
	r.psBg = W.Fill(r, "panel")
	r.psBg:Hide()
	W.Hover(r)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(20, 20)
	r.Icon:SetPoint("LEFT", r, "LEFT", 6, 0)
	r.Tag = W.Text(r, "small", "textMuted")
	r.Tag:SetPoint("RIGHT", r, "RIGHT", -6, 0)
	r.Tag:SetJustifyH("RIGHT")
	r.Label = W.Text(r, "small", "text")
	r.Label:SetPoint("LEFT", r.Icon, "RIGHT", 7, 0)
	r.Label:SetPoint("RIGHT", r.Tag, "LEFT", -6, 0)
	r.Label:SetJustifyH("LEFT")
	r.Label:SetWordWrap(false)
	return r
end

function M.Build(parent, shell)
	if root then return root end
	hub = shell
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)
	root:HookScript("OnSizeChanged", function()
		if root:IsVisible() and relayout then relayout() end
	end)

	parts.Left = CreateFrame("Frame", nil, root)
	parts.Right = CreateFrame("Frame", nil, root)
	parts.Split = W.Divider(root, true, 0.7)

	-- Left top: Saved Game Macros
	parts.MacroPane = CreateFrame("Frame", nil, parts.Left)
	parts.MacroH = W.SectionHeader(parts.MacroPane, { plain = true })
	parts.MacroH.Text:SetText(L["Your macros"])
	parts.SlotCount = W.Text(parts.MacroPane, "small", "textMuted")
	parts.SlotCount:SetJustifyH("RIGHT")
	parts.ScopeAcc = chip(parts.MacroPane, L["Account"], function()
		prefSet("scope", "account")
		if draft.perChar or selectedIndex then loadMacro(nil, false) else draft.perChar = false; touch() end
	end, L["Shared across all characters on your account."])
	parts.ScopeChar = chip(parts.MacroPane, L["Character"], function()
		prefSet("scope", "char")
		if not draft.perChar or selectedIndex then loadMacro(nil, true) else draft.perChar = true; touch() end
	end, L["Saved only for this character."])
	parts.New = W.Button(parts.MacroPane, L["+ New"], function() loadMacro(nil) end, { compact = true, height = 22 })
	parts.MacroSearch = W.SearchBox(parts.MacroPane, L["Filter macros"], function(text)
		macroFilter = text or ""
		if relayout then relayout() end
	end)
	parts.MacroScroll = W.Scroll(parts.MacroPane)
	parts.MacroEmpty = W.Text(parts.MacroScroll.Child, "note", "textMuted")
	parts.MacroEmpty:SetWordWrap(true)
	parts.MacroEmpty:SetText(L["No macros in this list yet."])

	-- Left bottom: Spells / Items / Templates
	parts.PickPane = CreateFrame("Frame", nil, parts.Left)
	parts.PickDiv = W.Divider(parts.PickPane, false, 0.7)
	parts.TabSpells = chip(parts.PickPane, L["Spells"], function() pickTab = "spells"; touch(customBody ~= nil) end)
	parts.TabItems = chip(parts.PickPane, L["Items"], function() pickTab = "items"; touch(customBody ~= nil) end)
	parts.TabTpls = chip(parts.PickPane, L["Templates"], function() pickTab = "templates"; touch(customBody ~= nil) end)
	parts.PickSearch = W.SearchBox(parts.PickPane, L["Search spells"], function(text)
		pickFilter = text or ""
		if relayout then relayout() end
	end)
	parts.UsableOnly = chip(parts.PickPane, L["Usable only"], function()
		local nextVal = not prefGet("usableOnly", true)
		prefSet("usableOnly", nextVal)
		touch(customBody ~= nil)
	end, L["Show only usable or equippable items from your bags and gear."])
	parts.PickScroll = W.Scroll(parts.PickPane)
	parts.PickEmpty = W.Text(parts.PickScroll.Child, "note", "textMuted")
	parts.PickEmpty:SetWordWrap(true)

	-- Right top: Identity Header
	parts.Header = CreateFrame("Frame", nil, parts.Right)
	parts.Icon = CreateFrame("Button", nil, parts.Header)
	parts.Icon:SetSize(38, 38)
	parts.Icon:RegisterForDrag("LeftButton")
	W.Hover(parts.Icon)
	parts.Icon.Tex = parts.Icon:CreateTexture(nil, "ARTWORK")
	parts.Icon.Tex:SetAllPoints(parts.Icon)
	parts.Icon:SetScript("OnClick", showIconPop)
	parts.Icon:SetScript("OnDragStart", function()
		if selectedIndex then pickupMacro(selectedIndex) end
	end)
	parts.Icon:SetScript("OnEnter", function(self)
		self.psTip = selectedIndex and L["Click to change icon, or drag onto an action bar."] or L["Click to pick an icon."]
		W.SimpleTip(self)
	end)
	parts.Icon:SetScript("OnLeave", W.HideTip)

	parts.NameL = W.Text(parts.Header, "small", "textMuted")
	parts.NameL:SetText(L["Macro name"])
	parts.NameCount = W.Text(parts.Header, "small", "textMuted")
	parts.NameCount:SetJustifyH("RIGHT")
	parts.Name = editBox(parts.Header, { letters = NAME_MAX, height = 26, onChange = function(t)
		draft.name = t
		if relayout then relayout() end
	end })
	parts.Tip = chip(parts.Header, L["#showtooltip"], function()
		if customBody ~= nil then
			draft = M.Parse(customBody, draft)
			customBody = nil
		end
		draft.showtip = not draft.showtip
		prefSet("showtip", draft.showtip)
		touch()
	end, L["Auto-updates the button icon and tooltip from your macro conditions."])
	parts.Status = W.Text(parts.Header, "small", "textMuted")
	parts.Status:SetJustifyH("RIGHT")
	parts.HeaderDiv = W.Divider(parts.Header, false, 0.7)

	-- Right middle: Scrollable Command Cards
	parts.CmdScroll = W.Scroll(parts.Right)
	parts.CmdContent = parts.CmdScroll.Child
	parts.AddCmd = W.Button(parts.CmdContent, L["+ Add command"], function()
		if customBody ~= nil then
			draft = M.Parse(customBody, draft)
			customBody = nil
		end
		draft.cmds[#draft.cmds + 1] = newCommand("cast")
		activeCmdIdx = #draft.cmds
		touch()
	end, { compact = true, height = 24 })

	-- Right bottom: Pinned Live Preview, Explainer, Validation & Save Bar
	parts.Footer = CreateFrame("Frame", nil, parts.Right)
	parts.FooterDiv = W.Divider(parts.Footer, false, 0.7)
	parts.PreviewL = W.Text(parts.Footer, "label", "text")
	parts.PreviewL:SetText(L["Macro output"])
	parts.Shorten = W.Button(parts.Footer, L["Shorten"], function()
		local compacted = M.Shorten(bodyNow())
		draft = M.Parse(compacted, draft)
		customBody = nil
		setNote(L["Shortened macro text."], "ok")
		touch()
	end, { compact = true, height = 20 })
	parts.Shorten.psTip = L["Compacts target= to @ and trims extra spaces."]
	parts.Shorten:SetScript("OnEnter", W.SimpleTip)
	parts.Shorten:SetScript("OnLeave", W.HideTip)
	parts.Count = W.Text(parts.Footer, "small", "textMuted")
	parts.Count:SetJustifyH("RIGHT")

	parts.PreviewScroll = W.Scroll(parts.Footer)
	parts.PreviewBoxBg = W.Fill(parts.PreviewScroll, "inputBg")
	parts.PreviewScroll:EnableMouse(true)
	parts.PreviewScroll:SetScript("OnMouseDown", function() if parts.Preview then parts.Preview:SetFocus() end end)
	parts.Preview = CreateFrame("EditBox", nil, parts.PreviewScroll.Child)
	parts.Preview:SetPoint("TOPLEFT", parts.PreviewScroll.Child, "TOPLEFT", 0, 0)
	parts.Preview:SetAutoFocus(false)
	parts.Preview:SetMultiLine(true)
	parts.Preview:SetMaxLetters(0)
	Theme.Font(parts.Preview, "label")
	W.Color(parts.Preview, "text")
	parts.Preview:SetTextInsets(8, 8, 6, 6)
	parts.Preview:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	parts.Preview:SetScript("OnTextChanged", function(self, user)
		if user then
			customBody = self:GetText() or ""
			touch(true)
		end
	end)

	parts.Explain = W.Text(parts.Footer, "small", "textDim")
	parts.Explain:SetWordWrap(true)
	parts.Explain:SetJustifyH("LEFT")

	parts.Note = W.Text(parts.Footer, "small", "textMuted")
	parts.Note:SetWordWrap(true)
	parts.Note:SetJustifyH("LEFT")

	parts.Save = W.Button(parts.Footer, L["Save"], saveMacro, { primary = true, compact = true, height = 26 })
	parts.SaveCopy = W.Button(parts.Footer, L["Save as copy"], createNewCopy, { compact = true, height = 26 })
	parts.Pick = W.Button(parts.Footer, L["Drag to bar"], function() pickupMacro() end, { compact = true, height = 26 })
	parts.Del = W.Button(parts.Footer, L["Delete"], nil, { compact = true, height = 26, danger = true })
	parts.Del.psSetText = W.SetButtonText
	W.Confirm(parts.Del, L["Delete"], deleteMacro)

	return root
end

local function ensureMacroRows(n)
	for i = #macroRows + 1, n do
		local r = rowBtn(parts.MacroScroll.Child)
		r:RegisterForDrag("LeftButton")
		r:SetScript("OnClick", function(self)
			if self.psRec then loadMacro(self.psRec) end
		end)
		r:SetScript("OnDragStart", function(self)
			if self.psRec then pickupMacro(self.psRec.index) end
		end)
		r:SetScript("OnEnter", function(self)
			if self.psRec then
				local snippet = trim((self.psRec.body or ""):gsub("\n", "  "))
				if #snippet > 120 then snippet = snippet:sub(1, 117) .. "..." end
				W.Tooltip(self, "ANCHOR_RIGHT", self.psRec.name, { snippet ~= "" and snippet or L["(empty)"], L["Click to edit · Drag onto an action bar"] })
			end
		end)
		r:SetScript("OnLeave", W.HideTip)
		macroRows[i] = r
	end
end

local function ensurePickRows(n)
	for i = #pickRows + 1, n do
		local r = rowBtn(parts.PickScroll.Child)
		r:SetScript("OnClick", function(self)
			if self.psSpell then pickSpell(self.psSpell)
			elseif self.psItem then pickItem(self.psItem)
			elseif self.psTpl then applyTemplate(self.psTpl) end
		end)
		r:SetScript("OnEnter", function(self)
			if self.psSpell then
				if self.psSpell.id and W.SpellTip then
					W.SpellTip(self, self.psSpell.id)
				else
					W.Tooltip(self, "ANCHOR_RIGHT", self.psSpell.name, { self.psSpell.sub })
				end
			elseif self.psItem then
				if self.psItem.id and W.ItemTip then
					W.ItemTip(self, self.psItem.id)
				else
					W.Tooltip(self, "ANCHOR_RIGHT", self.psItem.name)
				end
			elseif self.psTpl then
				W.Tooltip(self, "ANCHOR_RIGHT", self.psTpl.title, { self.psTpl.desc })
			end
		end)
		r:SetScript("OnLeave", W.HideTip)
		pickRows[i] = r
	end
end

local function condChips(block, list)
	if not block.chips then block.chips = {} end
	for i = 1, #list do
		local token, label, tip = list[i][1], list[i][2], list[i][3]
		local c = block.chips[token]
		if not c then
			c = chip(block, label, function()
				if customBody ~= nil then
					draft = M.Parse(customBody, draft)
					customBody = nil
				end
				activeCmdIdx = block.psIdx or activeCmdIdx
				toggleCond(block.psCmd, token)
				touch()
			end, tip)
			block.chips[token] = c
		end
	end
end

local function ensureSteps(block, n)
	for i = #block.steps + 1, n do
		local idx = i
		local row = CreateFrame("Frame", nil, block)
		row:SetHeight(24)
		row.Box = editBox(row, { height = 22, onFocus = function() activeCmdIdx = block.psIdx or activeCmdIdx end, onChange = function(t)
			if customBody ~= nil then customBody = nil end
			if block.psCmd then block.psCmd.steps[idx] = t end
			touch()
		end })
		row.Up = W.Button(row, "^", function()
			if block.psCmd and idx > 1 then
				local s = block.psCmd.steps
				s[idx], s[idx - 1] = s[idx - 1], s[idx]
				touch()
			end
		end, { compact = true, height = 20 })
		row.Down = W.Button(row, "v", function()
			if block.psCmd and idx < #block.psCmd.steps then
				local s = block.psCmd.steps
				s[idx], s[idx + 1] = s[idx + 1], s[idx]
				touch()
			end
		end, { compact = true, height = 20 })
		row.Del = W.Button(row, "x", function()
			if block.psCmd then
				table.remove(block.psCmd.steps, idx)
				if #block.psCmd.steps == 0 then block.psCmd.steps[1] = "" end
				touch()
			end
		end, { compact = true, height = 20, danger = true })
		block.steps[i] = row
	end
end

local function ensureCmdBlocks(n)
	for i = #cmdBlocks + 1, n do
		local b = CreateFrame("Frame", nil, parts.CmdContent)
		b.Bg = W.Fill(b, "panel")
		b.AccentBar = b:CreateTexture(nil, "ARTWORK")
		b.AccentBar:SetTexture("Interface\\Buttons\\WHITE8X8")
		b.AccentBar:SetWidth(3)
		b.AccentBar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		b.AccentBar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
		b:EnableMouse(true)
		b:SetScript("OnMouseDown", function(self)
			if self.psIdx and activeCmdIdx ~= self.psIdx then
				activeCmdIdx = self.psIdx
				if relayout then relayout() end
			end
		end)

		b.Title = W.Text(b, "small", "textMuted")
		b.Kind = menuButton(b, function() return kindLabel(b.psCmd and b.psCmd.kind or "cast") end, function()
			local items = {}
			for k = 1, #KINDS do
				local kind = KINDS[k]
				items[#items + 1] = {
					text = kind.label,
					checked = b.psCmd and b.psCmd.kind == kind.key,
					onClick = function()
						if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
						activeCmdIdx = b.psIdx or activeCmdIdx
						b.psCmd.kind = kind.key
						touch()
					end,
				}
			end
			return items
		end)

		b.Up = W.Button(b, "^", function()
			local idx = b.psIdx
			if idx and idx > 1 then
				if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
				draft.cmds[idx], draft.cmds[idx - 1] = draft.cmds[idx - 1], draft.cmds[idx]
				activeCmdIdx = idx - 1
				touch()
			end
		end, { compact = true, height = 20 })
		b.Down = W.Button(b, "v", function()
			local idx = b.psIdx
			if idx and idx < #draft.cmds then
				if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
				draft.cmds[idx], draft.cmds[idx + 1] = draft.cmds[idx + 1], draft.cmds[idx]
				activeCmdIdx = idx + 1
				touch()
			end
		end, { compact = true, height = 20 })
		b.Remove = W.Button(b, L["Remove"], function()
			local idx = b.psIdx
			if idx then
				if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
				table.remove(draft.cmds, idx)
				if #draft.cmds == 0 then draft.cmds[1] = newCommand("cast") end
				activeCmdIdx = min(idx, #draft.cmds)
				touch()
			end
		end, { compact = true, height = 20, danger = true })

		b.TargetL = W.Text(b, "small", "textMuted")
		b.TargetL:SetText(L["Aim at"])
		b.Target = menuButton(b, function() return targetLabel(b.psCmd and b.psCmd.target or "") end, function()
			local items = {}
			for k = 1, #TARGETS do
				local t = TARGETS[k]
				items[#items + 1] = {
					text = t.label,
					checked = b.psCmd and b.psCmd.target == t.key,
					onClick = function()
						if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
						activeCmdIdx = b.psIdx or activeCmdIdx
						b.psCmd.target = t.key
						touch()
					end,
				}
			end
			return items
		end)
		b.FbTarget = chip(b, L["[] Fallback"], function()
			if b.psCmd then
				if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
				activeCmdIdx = b.psIdx or activeCmdIdx
				b.psCmd.fallbackTarget = not b.psCmd.fallbackTarget
				touch()
			end
		end, L["Adds [] so if the unit condition fails, it falls back to your normal target."])

		b.CondL = W.Text(b, "small", "textMuted")
		b.CondL:SetText(L["Conditions"])
		b.More = W.Link(b, L["More"], function()
			prefSet("moreConds", not prefGet("moreConds", false))
			touch(customBody ~= nil)
		end)
		condChips(b, COND_BASIC)
		condChips(b, COND_MORE)

		b.ActionL = W.Text(b, "small", "textMuted")
		b.ActionL:SetText(L["Spell or item"])
		b.Action = editBox(b, { height = 24, onFocus = function() activeCmdIdx = b.psIdx or activeCmdIdx end, onChange = function(t)
			if customBody ~= nil then customBody = nil end
			if b.psCmd then
				if b.psCmd.kind == "raw" then b.psCmd.raw = t else b.psCmd.action = t end
			end
			touch()
		end })
		b.Rank = menuButton(b, function()
			local r = b.psCmd and b.psCmd.rank or 0
			return r > 0 and format(L["Rank %d"], r) or L["Highest"]
		end, function()
			local cmd = b.psCmd
			local items = { { text = L["Highest"], checked = (cmd.rank or 0) == 0, onClick = function() cmd.rank = 0; touch() end } }
			local known = spellRanks[trim(cmd.action)]
			if known and #known > 0 then
				for _, r in ipairs(known) do
					items[#items + 1] = { text = format(L["Rank %d"], r), checked = cmd.rank == r, onClick = function() cmd.rank = r; touch() end }
				end
			else
				for r = 1, 12 do
					items[#items + 1] = { text = format(L["Rank %d"], r), checked = cmd.rank == r, onClick = function() cmd.rank = r; touch() end }
				end
			end
			return items
		end)

		b.FbL = W.Text(b, "small", "textMuted")
		b.FbL:SetText(L["Otherwise (; cast)"])
		b.Fallback = editBox(b, { height = 24, onFocus = function() activeCmdIdx = b.psIdx or activeCmdIdx end, onChange = function(t)
			if customBody ~= nil then customBody = nil end
			if b.psCmd then b.psCmd.fallback = t end
			touch()
		end })

		b.StepL = W.Text(b, "small", "textMuted")
		b.StepL:SetText(L["Sequence steps"])
		b.AddStep = W.Button(b, L["+ Step"], function()
			if b.psCmd then
				if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
				activeCmdIdx = b.psIdx or activeCmdIdx
				b.psCmd.steps[#b.psCmd.steps + 1] = ""
				touch()
			end
		end, { compact = true, height = 20 })
		b.steps = {}

		b.ResetL = W.Text(b, "small", "textMuted")
		b.ResetL:SetText(L["Reset when"])
		b.reset = {}
		local function resetChip(key, label, tip)
			b.reset[key] = chip(b, label, function()
				if not b.psCmd then return end
				if customBody ~= nil then draft = M.Parse(customBody, draft); customBody = nil end
				activeCmdIdx = b.psIdx or activeCmdIdx
				b.psCmd.reset[key] = not b.psCmd.reset[key]
				touch()
			end, tip)
		end
		resetChip("target", L["Target changes"], L["Resets sequence back to step 1 when you change targets."])
		resetChip("combat", L["Combat"], L["Resets sequence when entering or leaving combat."])
		resetChip("shift", L["Shift"], L["Resets sequence when pressed with Shift."])
		resetChip("ctrl", L["Ctrl"], L["Resets sequence when pressed with Ctrl."])
		resetChip("alt", L["Alt"], L["Resets sequence when pressed with Alt."])
		b.SecL = W.Text(b, "small", "textMuted")
		b.SecL:SetText(L["After sec"])
		b.Seconds = editBox(b, { numeric = true, height = 22, letters = 3, onFocus = function() activeCmdIdx = b.psIdx or activeCmdIdx end, onChange = function(t)
			if not b.psCmd then return end
			if customBody ~= nil then customBody = nil end
			b.psCmd.reset.seconds = tonumber(t)
			touch()
		end })

		cmdBlocks[i] = b
	end
end

local function place(region, x, y, w)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", region:GetParent(), "TOPLEFT", x, -y)
	if w then region:SetWidth(w) end
end

local function flowChips(items, x, y, width, gap)
	gap = gap or 4
	local cx, cy, rowH = x, y, 0
	for i = 1, #items do
		local c = items[i]
		if c and c:IsShown() then
			local cw = c:GetWidth() or 40
			if cx > x and cx + cw > x + width then
				cx = x
				cy = cy + rowH + gap
				rowH = 0
			end
			place(c, cx, cy)
			cx = cx + cw + gap
			rowH = max(rowH, c:GetHeight() or 22)
		end
	end
	return cy + (rowH > 0 and (rowH + gap) or 0)
end

local function filteredMacros()
	local macros, used, cap = M.ListMacros(draft.perChar)
	local q = trim(macroFilter):lower()
	if q == "" then return macros, used, cap end
	local out = {}
	for i = 1, #macros do
		if macros[i].name:lower():find(q, 1, true) or (macros[i].body and macros[i].body:lower():find(q, 1, true)) then
			out[#out + 1] = macros[i]
		end
	end
	return out, used, cap
end

local function filteredSpells()
	local q = trim(pickFilter):lower()
	if q == "" then return book end
	local out = {}
	for i = 1, #book do
		local s = book[i]
		if s.name:lower():find(q, 1, true) or (s.sub and s.sub:lower():find(q, 1, true)) then
			out[#out + 1] = s
		end
	end
	return out
end

local function filteredItems()
	local q = trim(pickFilter):lower()
	local usableOnly = prefGet("usableOnly", true)
	local out = {}
	for i = 1, #bagItems do
		local it = bagItems[i]
		local okFilter = (not usableOnly) or it.usable or it.equippable
		if okFilter and (q == "" or it.name:lower():find(q, 1, true)) then
			out[#out + 1] = it
		end
	end
	return out
end

function relayout()
	if not root then return end
	local totalW = root:GetWidth() or 0
	local totalH = root:GetHeight() or 0
	if totalW <= 0 then
		totalW = hub and (hub:GetWidth() - (hub.psRail or 0) - (hub.psSidebar or SH.sidebar) - 2) or 878
	end
	if totalH <= 0 then
		totalH = hub and (hub:GetHeight() - 96) or 560
	end
	local pad = min(12, SH.pad)
	local leftW = max(LEFT_MIN, min(LEFT_MAX, floor(totalW * 0.31)))
	if totalW < 640 then leftW = max(180, floor(totalW * 0.38)) end
	local rightW = max(260, totalW - leftW - pad * 3)

	parts.Left:ClearAllPoints()
	parts.Left:SetPoint("TOPLEFT", root, "TOPLEFT", pad, -8)
	parts.Left:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", pad, 8)
	parts.Left:SetWidth(leftW)

	parts.Split:ClearAllPoints()
	parts.Split:SetPoint("TOPLEFT", parts.Left, "TOPRIGHT", floor(pad / 2), 0)
	parts.Split:SetPoint("BOTTOMLEFT", parts.Left, "BOTTOMRIGHT", floor(pad / 2), 0)

	parts.Right:ClearAllPoints()
	parts.Right:SetPoint("TOPLEFT", parts.Left, "TOPRIGHT", pad, -8)
	parts.Right:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -pad, 8)

	local leftH = max(360, totalH - 16)
	local macroPaneH = floor(leftH * 0.42)
	parts.MacroPane:ClearAllPoints()
	parts.MacroPane:SetPoint("TOPLEFT", parts.Left, "TOPLEFT", 0, 0)
	parts.MacroPane:SetPoint("TOPRIGHT", parts.Left, "TOPRIGHT", 0, 0)
	parts.MacroPane:SetHeight(macroPaneH)

	parts.PickPane:ClearAllPoints()
	parts.PickPane:SetPoint("TOPLEFT", parts.MacroPane, "BOTTOMLEFT", 0, -6)
	parts.PickPane:SetPoint("BOTTOMRIGHT", parts.Left, "BOTTOMRIGHT", 0, 0)

	local ly = 0
	place(parts.MacroH, 0, ly, leftW - 60)
	parts.SlotCount:ClearAllPoints()
	parts.SlotCount:SetPoint("RIGHT", parts.MacroPane, "TOPRIGHT", 0, -14)
	ly = ly + 26
	place(parts.ScopeAcc, 0, ly)
	place(parts.ScopeChar, (parts.ScopeAcc:GetWidth() or 60) + 4, ly)
	parts.ScopeAcc:SetOn(not draft.perChar)
	parts.ScopeChar:SetOn(draft.perChar and true or false)
	place(parts.New, leftW - (parts.New:GetWidth() or 56), ly)
	ly = ly + 26
	place(parts.MacroSearch, 0, ly, leftW)
	ly = ly + 34

	parts.MacroScroll:ClearAllPoints()
	parts.MacroScroll:SetPoint("TOPLEFT", parts.MacroPane, "TOPLEFT", 0, -ly)
	parts.MacroScroll:SetPoint("BOTTOMRIGHT", parts.MacroPane, "BOTTOMRIGHT", 0, 0)

	local macros, used, cap = filteredMacros()
	parts.SlotCount:SetText(format("%d / %d", used, cap))
	local mInnerW = leftW - 14
	parts.MacroScroll.Child:SetWidth(mInnerW)
	ensureMacroRows(#macros)
	local my = 2
	for i = 1, #macroRows do
		local r, rec = macroRows[i], macros[i]
		if rec then
			r.psRec = rec
			setIcon(r.Icon, rec.icon)
			r.Label:SetText(rec.name)
			r.Tag:SetText("")
			local isSel = selectedIndex == rec.index
			r.psBg:SetShown(isSel)
			W.Color(r.Label, isSel and "accent" or "text")
			place(r, 0, my, mInnerW)
			r:Show()
			my = my + ROW_H
		else
			r:Hide()
		end
	end
	if #macros == 0 then
		place(parts.MacroEmpty, 4, 6, mInnerW - 8)
		parts.MacroEmpty:Show()
		my = 32
	else
		parts.MacroEmpty:Hide()
	end
	W.SetScrollContent(parts.MacroScroll, my + 4, max(40, macroPaneH - ly))

	parts.PickDiv:ClearAllPoints()
	parts.PickDiv:SetPoint("TOPLEFT", parts.PickPane, "TOPLEFT", 0, 0)
	parts.PickDiv:SetPoint("TOPRIGHT", parts.PickPane, "TOPRIGHT", 0, 0)
	local py = 8
	place(parts.TabSpells, 0, py)
	local tx = (parts.TabSpells:GetWidth() or 50) + 4
	place(parts.TabItems, tx, py)
	tx = tx + (parts.TabItems:GetWidth() or 50) + 4
	place(parts.TabTpls, tx, py)
	parts.TabSpells:SetOn(pickTab == "spells")
	parts.TabItems:SetOn(pickTab == "items")
	parts.TabTpls:SetOn(pickTab == "templates")
	py = py + 26

	local showSearch = pickTab ~= "templates"
	parts.PickSearch:SetShown(showSearch)
	parts.UsableOnly:SetShown(pickTab == "items")
	if showSearch then
		W.SetSearchPlaceholder(parts.PickSearch, pickTab == "items" and L["Search bag & gear"] or L["Search spells"])
		if pickTab == "items" then
			local uW = parts.UsableOnly:GetWidth() or 78
			place(parts.PickSearch, 0, py, max(90, leftW - uW - 4))
			place(parts.UsableOnly, leftW - uW, py + 4)
			parts.UsableOnly:SetOn(prefGet("usableOnly", true))
		else
			place(parts.PickSearch, 0, py, leftW)
		end
		py = py + 34
	end

	parts.PickScroll:ClearAllPoints()
	parts.PickScroll:SetPoint("TOPLEFT", parts.PickPane, "TOPLEFT", 0, -py)
	parts.PickScroll:SetPoint("BOTTOMRIGHT", parts.PickPane, "BOTTOMRIGHT", 0, 0)

	local pInnerW = leftW - 14
	parts.PickScroll.Child:SetWidth(pInnerW)
	local pList = pickTab == "spells" and filteredSpells() or (pickTab == "items" and filteredItems() or TEMPLATES)
	ensurePickRows(#pList)
	local piy = 2
	for i = 1, #pickRows do
		local r = pickRows[i]
		local entry = pList[i]
		r.psSpell, r.psItem, r.psTpl = nil, nil, nil
		if entry then
			r.psBg:Hide()
			if pickTab == "spells" then
				r.psSpell = entry
				setIcon(r.Icon, entry.icon)
				r.Label:SetText(entry.name)
				local ranks = spellRanks[entry.name]
				r.Tag:SetText((ranks and #ranks > 1) and format("%dR", #ranks) or (entry.isPet and L["Pet"] or ""))
			elseif pickTab == "items" then
				r.psItem = entry
				setIcon(r.Icon, entry.icon)
				r.Label:SetText(entry.name)
				r.Tag:SetText(entry.equipped and L["Eq"] or (entry.usable and L["Use"] or ""))
			else
				r.psTpl = entry
				setIcon(r.Icon, ICON_Q)
				r.Label:SetText(entry.title)
				r.Tag:SetText("")
			end
			W.Color(r.Label, "text")
			place(r, 0, piy, pInnerW)
			r:Show()
			piy = piy + ROW_H
		else
			r:Hide()
		end
	end
	if #pList == 0 then
		parts.PickEmpty:SetText(pickTab == "items" and L["No matching items in bags or gear."] or L["No spells match."])
		place(parts.PickEmpty, 4, 6, pInnerW - 8)
		parts.PickEmpty:Show()
		piy = 32
	else
		parts.PickEmpty:Hide()
	end
	local pickViewH = max(60, (leftH - macroPaneH - 6) - py)
	W.SetScrollContent(parts.PickScroll, piy + 4, pickViewH)

	parts.Header:ClearAllPoints()
	parts.Header:SetPoint("TOPLEFT", parts.Right, "TOPLEFT", 0, 0)
	parts.Header:SetPoint("TOPRIGHT", parts.Right, "TOPRIGHT", 0, 0)
	parts.Header:SetHeight(HEADER_H)

	place(parts.Icon, 0, 4)
	setIcon(parts.Icon.Tex, draft.icon)
	place(parts.NameL, 48, 0)
	parts.NameCount:ClearAllPoints()
	parts.NameCount:SetPoint("TOPRIGHT", parts.Header, "TOPRIGHT", 0, 0)
	parts.NameCount:SetText(format("%d / %d", #trim(draft.name or ""), NAME_MAX))
	place(parts.Name, 48, 16, max(120, rightW - 48))
	if parts.Name:GetText() ~= (draft.name or "") and not parts.Name:HasFocus() then
		parts.Name:SetText(draft.name or "")
	end
	parts.Tip:SetOn(draft.showtip and true or false)
	place(parts.Tip, 48, 44)
	local scopeWord = draft.perChar and L["Character"] or L["Account"]
	parts.Status:SetText(selectedIndex and format(L["Editing %s #%d"], scopeWord, selectedIndex) or format(L["New %s macro"], scopeWord))
	parts.Status:ClearAllPoints()
	parts.Status:SetPoint("RIGHT", parts.Header, "RIGHT", 0, -21)
	parts.HeaderDiv:ClearAllPoints()
	parts.HeaderDiv:SetPoint("BOTTOMLEFT", parts.Header, "BOTTOMLEFT", 0, 0)
	parts.HeaderDiv:SetPoint("BOTTOMRIGHT", parts.Header, "BOTTOMRIGHT", 0, 0)

	parts.Footer:ClearAllPoints()
	parts.Footer:SetPoint("BOTTOMLEFT", parts.Right, "BOTTOMLEFT", 0, 0)
	parts.Footer:SetPoint("BOTTOMRIGHT", parts.Right, "BOTTOMRIGHT", 0, 0)
	parts.Footer:SetHeight(FOOTER_H)
	parts.FooterDiv:ClearAllPoints()
	parts.FooterDiv:SetPoint("TOPLEFT", parts.Footer, "TOPLEFT", 0, 0)
	parts.FooterDiv:SetPoint("TOPRIGHT", parts.Footer, "TOPRIGHT", 0, 0)

	local fy = 8
	place(parts.PreviewL, 0, fy)
	place(parts.Shorten, (parts.PreviewL:GetStringWidth() or 80) + 10, fy - 2)
	local body = bodyNow()
	local n = #body
	parts.Count:ClearAllPoints()
	parts.Count:SetPoint("TOPRIGHT", parts.Footer, "TOPRIGHT", 0, -fy)
	parts.Count:SetText(format("%d / %d", n, MAX_BODY))
	W.Color(parts.Count, n > MAX_BODY and "danger" or (n >= WARN_AT and "warning" or "textMuted"))
	fy = fy + 22

	parts.PreviewScroll:ClearAllPoints()
	parts.PreviewScroll:SetPoint("TOPLEFT", parts.Footer, "TOPLEFT", 0, -fy)
	parts.PreviewScroll:SetPoint("TOPRIGHT", parts.Footer, "TOPRIGHT", 0, -fy)
	parts.PreviewScroll:SetHeight(74)
	parts.PreviewScroll.Child:SetWidth(rightW - 14)
	parts.Preview:SetWidth(rightW - 14)
	if not parts.Preview:HasFocus() then parts.Preview:SetText(body) end
	local pLines = 1
	for _ in body:gmatch("\n") do pLines = pLines + 1 end
	local pH = max(72, pLines * 16 + 16)
	parts.Preview:SetHeight(pH)
	W.SetScrollContent(parts.PreviewScroll, pH, 74)
	fy = fy + 80

	parts.Explain:SetWidth(rightW)
	parts.Explain:SetText(M.Explain(customBody ~= nil and body or draft))
	place(parts.Explain, 0, fy, rightW)
	fy = fy + min(30, max(16, (parts.Explain:GetStringHeight() or 16) + 2))

	local errs, warns = M.Validate(draft, body)
	if noteText then
		parts.Note:SetText(noteText)
		W.Color(parts.Note, noteKind == "danger" and "danger" or (noteKind == "ok" and "accent" or "textMuted"))
	elseif #errs > 0 then
		parts.Note:SetText(errs[1])
		W.Color(parts.Note, "danger")
	elseif #warns > 0 then
		parts.Note:SetText(warns[1])
		W.Color(parts.Note, "warning")
	else
		parts.Note:SetText("")
	end
	place(parts.Note, 0, fy, rightW)

	local by = FOOTER_H - 28
	W.SetButtonText(parts.Save, selectedIndex and L["Update"] or L["Save"])
	local canWrite = not combat() and n <= MAX_BODY and trim(draft.name) ~= ""
	if canWrite then parts.Save:Enable() else parts.Save:Disable() end
	if canWrite and selectedIndex then parts.SaveCopy:Show(); parts.SaveCopy:Enable() else parts.SaveCopy:Hide() end
	if selectedIndex and not combat() then parts.Pick:Enable() else parts.Pick:Disable() end
	if selectedIndex and not combat() then parts.Del:Enable() else parts.Del:Disable() end

	place(parts.Save, 0, by)
	local ax = (parts.Save:GetWidth() or 70) + 6
	if parts.SaveCopy:IsShown() then
		place(parts.SaveCopy, ax, by)
		ax = ax + (parts.SaveCopy:GetWidth() or 86) + 6
	end
	place(parts.Pick, ax, by)
	place(parts.Del, rightW - (parts.Del:GetWidth() or 68), by)

	parts.CmdScroll:ClearAllPoints()
	parts.CmdScroll:SetPoint("TOPLEFT", parts.Header, "BOTTOMLEFT", 0, -6)
	parts.CmdScroll:SetPoint("BOTTOMRIGHT", parts.Footer, "TOPRIGHT", 0, 6)

	local cmdW = rightW - 14
	parts.CmdContent:SetWidth(cmdW)
	if activeCmdIdx > #draft.cmds then activeCmdIdx = #draft.cmds end
	ensureCmdBlocks(#draft.cmds)
	local cy = 4
	local moreConds = prefGet("moreConds", false)
	for i = 1, #cmdBlocks do
		local b, cmd = cmdBlocks[i], draft.cmds[i]
		if not cmd then
			b:Hide()
		else
			b.psCmd = cmd
			b.psIdx = i
			b:Show()
			place(b, 0, cy, cmdW)
			local isActive = (i == activeCmdIdx)
			if isActive then
				local r, g, bb = Theme.Accent()
				b.AccentBar:SetVertexColor(r, g, bb, 1)
				b.AccentBar:Show()
			else
				b.AccentBar:Hide()
			end
			b.Title:SetText(format("#%d", i))
			local iy = 8
			place(b.Title, 10, iy + 4)
			W.SetButtonText(b.Kind, kindLabel(cmd.kind))
			place(b.Kind, 34, iy)

			local rx = cmdW - 8
			b.Remove:SetShown(#draft.cmds > 1 or cmd.kind ~= "cast" or trim(cmd.action) ~= "")
			if b.Remove:IsShown() then
				rx = rx - (b.Remove:GetWidth() or 60)
				place(b.Remove, rx, iy)
				rx = rx - 4
			end
			b.Down:SetShown(#draft.cmds > 1)
			b.Up:SetShown(#draft.cmds > 1)
			if #draft.cmds > 1 then
				if i < #draft.cmds then b.Down:Enable() else b.Down:Disable() end
				if i > 1 then b.Up:Enable() else b.Up:Disable() end
				rx = rx - (b.Down:GetWidth() or 22)
				place(b.Down, rx, iy)
				rx = rx - 4 - (b.Up:GetWidth() or 22)
				place(b.Up, rx, iy)
			end
			iy = iy + 28

			local showTarget = cmd.kind ~= "raw"
			b.TargetL:SetShown(showTarget)
			b.Target:SetShown(showTarget)
			b.FbTarget:SetShown(showTarget and cmd.target ~= "")
			if showTarget then
				W.SetButtonText(b.Target, targetLabel(cmd.target))
				place(b.TargetL, 10, iy + 3)
				local txp = 10 + (b.TargetL:GetStringWidth() or 40) + 8
				place(b.Target, txp, iy)
				if b.FbTarget:IsShown() then
					b.FbTarget:SetOn(cmd.fallbackTarget and true or false)
					place(b.FbTarget, txp + (b.Target:GetWidth() or 100) + 6, iy)
				end
				iy = iy + 26
			end

			b.CondL:SetShown(showTarget)
			b.More:SetShown(showTarget)
			if showTarget then
				place(b.CondL, 10, iy)
				W.SetLinkText(b.More, moreConds and L["Less"] or L["More"])
				place(b.More, 10 + (b.CondL:GetStringWidth() or 56) + 8, iy - 2)
				iy = iy + 18
				local chips = {}
				for _, pair in ipairs(COND_BASIC) do
					local c = b.chips[pair[1]]
					c:Show()
					c:SetOn(hasCond(cmd, pair[1]) ~= nil)
					chips[#chips + 1] = c
				end
				for _, pair in ipairs(COND_MORE) do
					local c = b.chips[pair[1]]
					if moreConds or hasCond(cmd, pair[1]) then
						c:Show()
						c:SetOn(hasCond(cmd, pair[1]) ~= nil)
						chips[#chips + 1] = c
					else
						c:Hide()
					end
				end
				iy = flowChips(chips, 10, iy, cmdW - 20)
			else
				for _, c in pairs(b.chips) do c:Hide() end
			end

			local seq = NEEDS_STEPS[cmd.kind]
			local actShown = NEEDS_ACTION[cmd.kind] or cmd.kind == "raw"
			b.ActionL:SetShown(actShown)
			b.Action:SetShown(actShown)
			b.Rank:SetShown(cmd.kind == "cast")
			b.FbL:SetShown(NEEDS_ACTION[cmd.kind] and true or false)
			b.Fallback:SetShown(NEEDS_ACTION[cmd.kind] and true or false)
			b.StepL:SetShown(seq and true or false)
			b.AddStep:SetShown(seq and true or false)
			b.ResetL:SetShown(seq and cmd.kind == "castsequence")
			for _, c in pairs(b.reset) do c:SetShown(seq and cmd.kind == "castsequence") end
			b.SecL:SetShown(seq and cmd.kind == "castsequence")
			b.Seconds:SetShown(seq and cmd.kind == "castsequence")
			for s = 1, #b.steps do b.steps[s]:Hide() end

			if actShown then
				b.ActionL:SetText(cmd.kind == "raw" and L["Slash command line"] or (cmd.kind == "cast" and L["Spell name"] or L["Item name"]))
				place(b.ActionL, 10, iy)
				iy = iy + 15
				local actW = cmd.kind == "cast" and (cmdW - 20 - 82) or (cmdW - 20)
				place(b.Action, 10, iy, actW)
				if not b.Action:HasFocus() then
					b.Action:SetText(cmd.kind == "raw" and (cmd.raw or "") or (cmd.action or ""))
				end
				if cmd.kind == "cast" then
					W.SetButtonText(b.Rank, (cmd.rank or 0) > 0 and format(L["Rank %d"], cmd.rank) or L["Highest"])
					place(b.Rank, 10 + actW + 6, iy + 1)
				end
				iy = iy + 28
				if NEEDS_ACTION[cmd.kind] then
					place(b.FbL, 10, iy)
					iy = iy + 15
					place(b.Fallback, 10, iy, cmdW - 20)
					if not b.Fallback:HasFocus() then b.Fallback:SetText(cmd.fallback or "") end
					iy = iy + 28
				end
			end

			if seq then
				place(b.StepL, 10, iy + 2)
				place(b.AddStep, cmdW - (b.AddStep:GetWidth() or 60) - 10, iy)
				iy = iy + 24
				ensureSteps(b, #cmd.steps)
				for s = 1, #cmd.steps do
					local sr = b.steps[s]
					place(sr, 10, iy, cmdW - 20)
					sr:Show()
					sr.Del:ClearAllPoints(); sr.Del:SetPoint("RIGHT", sr, "RIGHT", 0, 0)
					sr.Down:ClearAllPoints(); sr.Down:SetPoint("RIGHT", sr.Del, "LEFT", -3, 0)
					sr.Up:ClearAllPoints(); sr.Up:SetPoint("RIGHT", sr.Down, "LEFT", -3, 0)
					if s > 1 then sr.Up:Enable() else sr.Up:Disable() end
					if s < #cmd.steps then sr.Down:Enable() else sr.Down:Disable() end
					sr.Box:ClearAllPoints()
					sr.Box:SetPoint("TOPLEFT", sr, "TOPLEFT", 0, 0)
					sr.Box:SetPoint("RIGHT", sr.Up, "LEFT", -6, 0)
					if not sr.Box:HasFocus() then sr.Box:SetText(cmd.steps[s] or "") end
					iy = iy + 26
				end
				if cmd.kind == "castsequence" then
					place(b.ResetL, 10, iy)
					iy = iy + 16
					local rchips = { b.reset.target, b.reset.combat, b.reset.shift, b.reset.ctrl, b.reset.alt }
					b.reset.target:SetOn(cmd.reset.target and true or false)
					b.reset.combat:SetOn(cmd.reset.combat and true or false)
					b.reset.shift:SetOn(cmd.reset.shift and true or false)
					b.reset.ctrl:SetOn(cmd.reset.ctrl and true or false)
					b.reset.alt:SetOn(cmd.reset.alt and true or false)
					iy = flowChips(rchips, 10, iy, cmdW - 20)
					place(b.SecL, 10, iy + 3)
					place(b.Seconds, 10 + (b.SecL:GetStringWidth() or 64) + 8, iy, 48)
					if not b.Seconds:HasFocus() then
						b.Seconds:SetText(cmd.reset.seconds and tostring(cmd.reset.seconds) or "")
					end
					iy = iy + 26
				end
			end

			b:SetHeight(iy + 6)
			cy = cy + iy + 12
		end
	end
	place(parts.AddCmd, 0, cy)
	cy = cy + 30
	local cmdViewH = max(80, totalH - HEADER_H - FOOTER_H - 28)
	W.SetScrollContent(parts.CmdScroll, cy + 8, cmdViewH)
end

function M.Render()
	if not root then return end
	book, spellRanks = M.ReadBook()
	bagItems = M.ReadItems()
	if hub then W.ShellTitle(hub, L["Nolvus Macros"], L["Build macros from your spells, items, and templates, then save to a game slot."]) end
	relayout()
end

function M.Show()
	if UI.ShowPicker then UI.ShowPicker() end
	local P = UI.Picker
	if P and P.ShowSection then P.ShowSection(KEY) end
end

local function visible() return root and root:IsVisible() end
for _, e in ipairs({ "UPDATE_MACROS", "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
	ns.RegisterEvent(e, function() if visible() then M.Render() end end)
end

ns.On("SHOW_MACROS", M.Show)
if ns.RegisterCommand then
	ns.RegisterCommand("macros", function() ns.Fire("SHOW_MACROS") end, L["Open Nolvus Macros"])
end

if UI.RegisterSection then
	UI.RegisterSection({
		key = KEY, label = L["Nolvus Macros"], icon = "icon-use", order = 88, foot = true,
		build = M.Build, render = M.Render,
	})
end
