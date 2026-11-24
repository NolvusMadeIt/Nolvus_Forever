local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local SH = W.SHELL
local format, floor, max, min, ipairs, pairs = string.format, math.floor, math.max, math.min, ipairs, pairs

-- Nolvus Macros: an in-game builder for spell macros. Pick spells from the
-- spellbook, add conditions, build sequences, and save into a real game slot.

local M = {}
UI.Macros = M

local KEY = "Macros"
local MAX_BODY, WARN_AT, NAME_MAX = 255, 220, 16
local ICON_Q = 134400
local COL_SPELL, ROW_H, ICON_CELL = 220, 24, 32

local KINDS = {
	{ key = "cast", label = L["Cast"] },
	{ key = "use", label = L["Use"] },
	{ key = "castsequence", label = L["Sequence"] },
	{ key = "castrandom", label = L["Random"] },
	{ key = "startattack", label = L["Start attack"] },
	{ key = "stopattack", label = L["Stop attack"] },
	{ key = "stopcasting", label = L["Stop casting"] },
	{ key = "focus", label = L["Focus"] },
	{ key = "cleartarget", label = L["Clear target"] },
	{ key = "targetenemy", label = L["Target nearest enemy"] },
	{ key = "equip", label = L["Equip"] },
}

local TARGETS = {
	{ key = "", label = L["Current target"] },
	{ key = "player", label = L["Your character"] },
	{ key = "focus", label = L["Your focus"] },
	{ key = "mouseover", label = L["Mouseover"] },
	{ key = "pet", label = L["Your pet"] },
	{ key = "targettarget", label = L["Your target's target"] },
	{ key = "focustarget", label = L["Your focus's target"] },
	{ key = "mouseovertarget", label = L["Your mouseover's target"] },
	{ key = "pettarget", label = L["Your pet's target"] },
	{ key = "cursor", label = L["Cursor"] },
	{ key = "none", label = L["No unit"] },
}

local COND_BASIC = {
	{ "mod:shift", L["Shift"] },
	{ "mod:ctrl", L["Ctrl"] },
	{ "mod:alt", L["Alt"] },
	{ "mod", L["Any modifier"] },
	{ "nomod", L["No modifier"] },
	{ "combat", L["In combat"] },
	{ "nocombat", L["Out of combat"] },
	{ "help", L["Friendly"] },
	{ "harm", L["Hostile"] },
	{ "nodead", L["Alive"] },
	{ "dead", L["Dead"] },
	{ "exists", L["Exists"] },
}

local COND_MORE = {
	{ "stealth", L["Stealthed"] },
	{ "mounted", L["Mounted"] },
	{ "pet", L["Pet out"] },
	{ "indoors", L["Indoors"] },
	{ "outdoors", L["Outdoors"] },
	{ "swimming", L["Swimming"] },
	{ "resting", L["Resting"] },
	{ "channeling", L["Channeling"] },
	{ "group", L["In a group"] },
}

local NEEDS_ACTION = { cast = true, use = true, equip = true }
local NEEDS_STEPS = { castsequence = true, castrandom = true }

local root, hub, scroll, content
local parts = {}
local macroRows, spellRows, cmdBlocks, stepRows = {}, {}, {}, {}
local iconPop, iconCatch, iconCells = nil, nil, {}
local book, bookFilter = {}, ""
local moreConds = false
local customBody
local noteText, noteKind
local selectedIndex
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

local function newDraft()
	return {
		name = "",
		icon = ICON_Q,
		perChar = true,
		showtip = true,
		cmds = { newCommand("cast") },
	}
end

draft = newDraft()

local function hasCond(cmd, token)
	for i = 1, #cmd.conds do if cmd.conds[i] == token then return i end end
end

local function toggleCond(cmd, token)
	local i = hasCond(cmd, token)
	if i then table.remove(cmd.conds, i) else cmd.conds[#cmd.conds + 1] = token end
end

local function actionText(cmd)
	local name = trim(cmd.action)
	if name == "" then return "" end
	if cmd.rank and cmd.rank > 0 then return name .. "(Rank " .. cmd.rank .. ")" end
	return name
end

local function clause(cmd)
	local bits = {}
	if cmd.target and cmd.target ~= "" then bits[#bits + 1] = "@" .. cmd.target end
	for i = 1, #cmd.conds do bits[#bits + 1] = cmd.conds[i] end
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
	if #keys > 0 then return "reset=" .. table.concat(keys, "/") .. " " .. body end
	return body
end

function M.Assemble(d)
	d = d or draft
	if customBody then return customBody end
	local lines = {}
	if d.showtip then lines[#lines + 1] = "#showtooltip" end
	for i = 1, #d.cmds do
		local c = d.cmds[i]
		if c.kind == "raw" and trim(c.raw or "") ~= "" then
			lines[#lines + 1] = c.raw
		else
			local payload
			if NEEDS_STEPS[c.kind] then
				payload = sequencePayload(c)
				local bits = {}
				if c.target and c.target ~= "" then bits[#bits + 1] = "@" .. c.target end
				for n = 1, #c.conds do bits[#bits + 1] = c.conds[n] end
				local head = #bits > 0 and ("[" .. table.concat(bits, ",") .. "] ") or ""
				lines[#lines + 1] = "/" .. c.kind .. " " .. head .. payload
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
				elseif token:sub(1, 7) == "target=" then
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
	if line:sub(1, 12):lower() == "#showtooltip" then return { showtip = true } end
	if line:sub(1, 5):lower() == "#show" then return { showtip = true } end
	local cmd, rest = line:match("^/(%S+)%s*(.*)$")
	if not cmd then return { kind = "raw", raw = line } end
	cmd = cmd:lower()
	local c = newCommand(cmd)
	if NEEDS_STEPS[cmd] then
		local rest2 = rest
		local condPart = rest2:match("^(%[.-%])")
		if condPart then
			c.target, c.conds, c.fallbackTarget = parseConds(condPart)
			rest2 = trim(rest2:sub(#condPart + 1))
		end
		local resetSpec, payload = rest2:match("^reset=([%w/%._]+)%s+(.*)$")
		if not payload then payload = rest2 end
		if resetSpec then
			for tok in resetSpec:gmatch("[^/]+") do
				if tok == "target" then c.reset.target = true
				elseif tok == "combat" then c.reset.combat = true
				elseif tok == "shift" then c.reset.shift = true
				elseif tok == "ctrl" then c.reset.ctrl = true
				elseif tok == "alt" then c.reset.alt = true
				else
					local n = tonumber(tok)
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
	for i = 1, #KINDS do if KINDS[i].key == cmd then known = true end end
	if not known then c.kind = "raw"; c.raw = line; return c end
	local condPart = rest:match("^(%[.*%])")
	local after = rest
	if condPart then
		-- first clause conditions only go up to the last ] before the action
		local head, tail = rest:match("^(%[.*%])%s*(.*)$")
		if head then
			c.target, c.conds, c.fallbackTarget = parseConds(head)
			after = tail or ""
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
-- Spellbook
------------------------------------------------------------------------
local function addSpell(list, seen, name, sub, icon, id, passive)
	if not name or name == "" or seen[name] or passive then return end
	seen[name] = true
	list[#list + 1] = { name = name, sub = sub, icon = icon, id = id }
end

function M.ReadBook()
	local list, seen = {}, {}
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
								addSpell(list, seen, item.name, item.subName, item.iconID, item.spellID, item.isPassive)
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
					addSpell(list, seen, item.name, item.subName, item.iconID, item.spellID, item.isPassive)
				end
			end
		end
	elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
		local book = BOOKTYPE_SPELL or "spell"
		local okT, tabs = pcall(GetNumSpellTabs)
		for t = 1, (okT and tonumber(tabs)) or 0 do
			local ok, _, _, offset, num = pcall(GetSpellTabInfo, t)
			offset, num = tonumber(offset), tonumber(num)
			if ok and offset and num then
				for i = offset + 1, offset + num do
					local okN, name, sub = pcall(GetSpellBookItemName, i, book)
					local icon
					if GetSpellBookItemTexture then
						local okI, tex = pcall(GetSpellBookItemTexture, i, book)
						if okI then icon = tex end
					end
					local passive = IsPassiveSpell and select(1, pcall(IsPassiveSpell, i, book))
					if okN then addSpell(list, seen, name, sub, icon, nil, passive == true) end
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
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
-- UI helpers
------------------------------------------------------------------------
local relayout

local function setNote(text, kind)
	noteText, noteKind = text, kind
	if parts.Note then
		parts.Note:SetText(text or "")
		W.Color(parts.Note, kind == "danger" and "danger" or (kind == "ok" and "accent" or "textMuted"))
		if relayout then relayout() end
	end
end

local function bodyNow()
	return M.Assemble(draft)
end

local function touch(keepCustom)
	if not keepCustom then customBody = nil end
	if relayout then relayout() end
end

local function pickSpell(sp)
	if not sp then return end
	local cmd = draft.cmds[1]
	for i = 1, #draft.cmds do
		if NEEDS_ACTION[draft.cmds[i].kind] or NEEDS_STEPS[draft.cmds[i].kind] then cmd = draft.cmds[i]; break end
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
		local rank = sp.sub and sp.sub:match("Rank%s*(%d+)")
		cmd.rank = rank and tonumber(rank) or 0
	end
	if (not draft.name or draft.name == "") and selectedIndex == nil then
		draft.name = sp.name:sub(1, NAME_MAX)
		if parts.Name then parts.Name:SetText(draft.name) end
	end
	if draft.icon == ICON_Q and sp.icon and not draft.showtip then
		draft.icon = sp.icon
	end
	touch()
end

local function editBox(parent, opts)
	opts = opts or {}
	local e = CreateFrame("EditBox", nil, parent)
	e:SetAutoFocus(false)
	e:SetHeight(opts.height or 28)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetTextInsets(8, 8, opts.multi and 6 or 0, opts.multi and 6 or 0)
	if opts.letters then e:SetMaxLetters(opts.letters) end
	if opts.numeric then e:SetNumeric(true) end
	if opts.multi then e:SetMultiLine(true) end
	Theme.Skin(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true) end)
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
	end, { compact = true, height = 24 })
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
-- Icon picker
------------------------------------------------------------------------
local iconList, iconOff = {}, 0
local ICON_COLS, ICON_ROWS = 8, 6

local function collectIcons()
	wipe(iconList)
	local seen = {}
	local function add(v)
		if v == nil or v == "" then return end
		if type(v) == "string" and v:find("^%d+$") then v = tonumber(v) end
		if seen[v] then return end
		seen[v] = true
		iconList[#iconList + 1] = v
	end
	add(ICON_Q)
	for i = 1, #book do if book[i].icon then add(book[i].icon) end end
	local function fill(fn)
		if type(fn) ~= "function" then return end
		local t = {}
		pcall(fn, t)
		for i = 1, #t do add(t[i]) end
	end
	fill(rawget(_G, "GetLooseMacroIcons"))
	fill(rawget(_G, "GetMacroIcons"))
	fill(rawget(_G, "GetLooseMacroItemIcons"))
	fill(rawget(_G, "GetMacroItemIcons"))
	if #iconList > 800 then
		for i = #iconList, 801, -1 do iconList[i] = nil end
	end
end

local function hideIconPop()
	if iconPop then iconPop:Hide() end
	if iconCatch then iconCatch:Hide() end
end

local function paintIconGrid()
	if not iconPop then return end
	local maxOff = max(0, math.ceil(#iconList / ICON_COLS) - ICON_ROWS)
	if iconOff > maxOff then iconOff = maxOff end
	if iconOff < 0 then iconOff = 0 end
	local start = iconOff * ICON_COLS
	for i, cell in ipairs(iconCells) do
		local icon = iconList[start + i]
		if icon then
			setIcon(cell.Tex, icon)
			cell.psIcon = icon
			cell:Show()
		else
			cell:Hide()
		end
	end
end

local function showIconPop()
	collectIcons()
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
		iconPop:SetSize(ICON_COLS * (ICON_CELL + 4) + 16, ICON_ROWS * (ICON_CELL + 4) + 48)
		W.Fill(iconPop, "bg")
		iconPop.Title = W.Text(iconPop, "label", "text")
		iconPop.Title:SetPoint("TOPLEFT", iconPop, "TOPLEFT", 8, -8)
		iconPop.Title:SetText(L["Pick an icon"])
		iconPop.Prev = W.Button(iconPop, "<", function() iconOff = iconOff - ICON_ROWS; paintIconGrid() end, { compact = true, height = 20 })
		iconPop.Next = W.Button(iconPop, ">", function() iconOff = iconOff + ICON_ROWS; paintIconGrid() end, { compact = true, height = 20 })
		iconPop.Next:SetPoint("TOPRIGHT", iconPop, "TOPRIGHT", -8, -6)
		iconPop.Prev:SetPoint("RIGHT", iconPop.Next, "LEFT", -4, 0)
		for i = 1, ICON_COLS * ICON_ROWS do
			local cell = CreateFrame("Button", nil, iconPop)
			cell:SetSize(ICON_CELL, ICON_CELL)
			local col = (i - 1) % ICON_COLS
			local row = floor((i - 1) / ICON_COLS)
			cell:SetPoint("TOPLEFT", iconPop, "TOPLEFT", 8 + col * (ICON_CELL + 4), -(32 + row * (ICON_CELL + 4)))
			cell.Tex = cell:CreateTexture(nil, "ARTWORK")
			cell.Tex:SetAllPoints(cell)
			W.Hover(cell)
			cell:SetScript("OnClick", function(self)
				if self.psIcon then
					draft.icon = self.psIcon
					hideIconPop()
					touch()
				end
			end)
			iconCells[i] = cell
		end
	end
	iconPop:ClearAllPoints()
	iconPop:SetPoint("TOPLEFT", parts.Icon, "BOTTOMLEFT", 0, -4)
	iconCatch:Show()
	iconPop:Show()
	paintIconGrid()
end

------------------------------------------------------------------------
-- Save / load
------------------------------------------------------------------------
local function loadMacro(rec, perChar)
	selectedIndex = rec and rec.index or nil
	customBody = nil
	if rec then
		draft = M.Parse(rec.body or "")
		draft.name = rec.name or ""
		draft.icon = rec.icon or ICON_Q
		local accMax = maxAccount()
		draft.perChar = rec.index and rec.index > accMax or false
	else
		local scope = perChar
		if scope == nil and draft then scope = draft.perChar end
		draft = newDraft()
		if scope ~= nil then draft.perChar = scope and true or false end
	end
	if parts.Name then parts.Name:SetText(draft.name or "") end
	setNote(nil)
	touch()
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
		touch()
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
	touch()
end

local function pickupMacro()
	if combat() then setNote(L["Macros cannot be saved in combat."], "danger"); return end
	if not selectedIndex then setNote(L["Save this macro first."], "danger"); return end
	if ClearCursor then pcall(ClearCursor) end
	local ok = pcall(PickupMacro, selectedIndex)
	if ok then setNote(L["On your cursor. Drop it on an action bar."], "ok") else setNote(L["The game did not save it."], "danger") end
end

local function deleteMacro()
	if combat() then setNote(L["Macros cannot be saved in combat."], "danger"); return end
	if not selectedIndex or not DeleteMacro then return end
	pcall(DeleteMacro, selectedIndex)
	loadMacro(nil)
	setNote(nil)
end

------------------------------------------------------------------------
-- Build
------------------------------------------------------------------------
local function chip(parent, text, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(22)
	b.psFill = W.Fill(b, "panel")
	W.Hover(b)
	b.Label = W.Text(b, "small", "text")
	b.Label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Label:SetText(text)
	b:SetWidth(max(36, floor((b.Label:GetStringWidth() or 0) + 16 + 0.5)))
	b:SetScript("OnClick", onClick)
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
	W.Hover(r)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(18, 18)
	r.Icon:SetPoint("LEFT", r, "LEFT", 4, 0)
	r.Label = W.Text(r, "small", "text")
	r.Label:SetPoint("LEFT", r.Icon, "RIGHT", 6, 0)
	r.Label:SetPoint("RIGHT", r, "RIGHT", -4, 0)
	r.Label:SetJustifyH("LEFT")
	r.Label:SetWordWrap(false)
	return r
end

function M.Build(parent, shell)
	if root then return root end
	hub = shell
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)

	scroll = W.Scroll(root)
	scroll:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 0)
	content = scroll.Child

	parts.Left = CreateFrame("Frame", nil, content)
	parts.Right = CreateFrame("Frame", nil, content)

	parts.MacroH = W.SectionHeader(parts.Left, { plain = true })
	parts.MacroH.Text:SetText(L["Your macros"])
	parts.ScopeAcc = chip(parts.Left, L["Account"], function()
		if draft.perChar or selectedIndex then loadMacro(nil, false) else draft.perChar = false; touch() end
	end)
	parts.ScopeChar = chip(parts.Left, L["Character"], function()
		if not draft.perChar or selectedIndex then loadMacro(nil, true) else draft.perChar = true; touch() end
	end)
	parts.New = W.Button(parts.Left, L["New macro"], function() loadMacro(nil) end, { compact = true, height = 22 })
	parts.MacroEmpty = W.Text(parts.Left, "note", "textMuted")
	parts.MacroEmpty:SetWordWrap(true)
	parts.MacroEmpty:SetText(L["No macros in this list yet."])

	parts.SpellH = W.SectionHeader(parts.Left, { plain = true })
	parts.SpellH.Text:SetText(L["Your spells"])
	parts.Search = W.SearchBox(parts.Left, L["Search spells"], function(text)
		bookFilter = text or ""
		touch(true)
	end)
	parts.SpellEmpty = W.Text(parts.Left, "note", "textMuted")
	parts.SpellEmpty:SetWordWrap(true)
	parts.SpellEmpty:SetText(L["No spells match."])

	parts.NameL = W.Text(parts.Right, "label", "textMuted")
	parts.NameL:SetText(L["Name"])
	parts.Name = editBox(parts.Right, { letters = NAME_MAX, onChange = function(t) draft.name = t; customBody = customBody end })
	parts.Icon = CreateFrame("Button", nil, parts.Right)
	parts.Icon:SetSize(32, 32)
	W.Hover(parts.Icon)
	parts.Icon.Tex = parts.Icon:CreateTexture(nil, "ARTWORK")
	parts.Icon.Tex:SetAllPoints(parts.Icon)
	parts.Icon:SetScript("OnClick", showIconPop)
	parts.Icon:SetScript("OnEnter", function(self)
		self.psTip = L["Pick an icon"]
		if W.SimpleTip then W.SimpleTip(self) end
	end)
	parts.Icon:SetScript("OnLeave", W.HideTip)

	parts.Tip = chip(parts.Right, L["Show tooltip"], function()
		draft.showtip = not draft.showtip
		touch()
	end)

	parts.CmdH = W.SectionHeader(parts.Right, { plain = true })
	parts.CmdH.Text:SetText(L["Command"])
	parts.AddCmd = W.Button(parts.Right, L["Add command"], function()
		draft.cmds[#draft.cmds + 1] = newCommand("cast")
		touch()
	end, { compact = true, height = 22 })

	parts.PreviewH = W.SectionHeader(parts.Right, { plain = true })
	parts.PreviewH.Text:SetText(L["Preview"])
	parts.Count = W.Text(parts.Right, "small", "textMuted")
	parts.Preview = editBox(parts.Right, { multi = true, height = 90, onChange = function(t)
		customBody = t
		touch(true)
	end })
	parts.Note = W.Text(parts.Right, "note", "textMuted")
	parts.Note:SetWordWrap(true)
	parts.Save = W.Button(parts.Right, L["Save"], saveMacro, { primary = true, compact = true, height = 26 })
	parts.Pick = W.Button(parts.Right, L["Pick up"], pickupMacro, { compact = true, height = 26 })
	parts.Del = W.Button(parts.Right, L["Delete"], nil, { compact = true, height = 26, danger = true })
	parts.Del.psSetText = W.SetButtonText
	W.Confirm(parts.Del, L["Delete this macro?"], deleteMacro)

	return root
end

local function ensureMacroRows(n)
	for i = #macroRows + 1, n do
		local r = rowBtn(parts.Left)
		r:SetScript("OnClick", function(self)
			if self.psRec then loadMacro(self.psRec) end
		end)
		macroRows[i] = r
	end
end

local function ensureSpellRows(n)
	for i = #spellRows + 1, n do
		local r = rowBtn(parts.Left)
		r:SetScript("OnClick", function(self)
			if self.psSpell then pickSpell(self.psSpell) end
		end)
		spellRows[i] = r
	end
end

local function condChips(block, list)
	if not block.chips then block.chips = {} end
	for i = 1, #list do
		local token, label = list[i][1], list[i][2]
		local c = block.chips[token]
		if not c then
			c = chip(block, label, function()
				toggleCond(block.psCmd, token)
				touch()
			end)
			block.chips[token] = c
		end
	end
end

local function ensureCmdBlocks(n)
	for i = #cmdBlocks + 1, n do
		local b = CreateFrame("Frame", nil, parts.Right)
		W.Fill(b, "panel")
		b.Kind = menuButton(b, function() return kindLabel(b.psCmd and b.psCmd.kind or "cast") end, function()
			local items = {}
			for k = 1, #KINDS do
				local kind = KINDS[k]
				items[#items + 1] = { text = kind.label, checked = b.psCmd and b.psCmd.kind == kind.key, onClick = function()
					b.psCmd.kind = kind.key
					touch()
				end }
			end
			return items
		end)
		b.TargetL = W.Text(b, "small", "textMuted")
		b.TargetL:SetText(L["Aim at"])
		b.Target = menuButton(b, function() return targetLabel(b.psCmd and b.psCmd.target or "") end, function()
			local items = {}
			for k = 1, #TARGETS do
				local t = TARGETS[k]
				items[#items + 1] = { text = t.label, checked = b.psCmd and b.psCmd.target == t.key, onClick = function()
					b.psCmd.target = t.key
					touch()
				end }
			end
			return items
		end)
		b.CondL = W.Text(b, "small", "textMuted")
		b.CondL:SetText(L["Conditions"])
		b.More = W.Link(b, L["More conditions"], function() moreConds = not moreConds; touch(true) end)
		condChips(b, COND_BASIC)
		condChips(b, COND_MORE)
		b.ActionL = W.Text(b, "small", "textMuted")
		b.ActionL:SetText(L["Spell or item"])
		b.Action = editBox(b, { onChange = function(t) if b.psCmd then b.psCmd.action = t end; touch(true) end })
		b.Rank = menuButton(b, function()
			local r = b.psCmd and b.psCmd.rank or 0
			return r > 0 and format(L["Rank %d"], r) or L["Highest"]
		end, function()
			local items = { { text = L["Highest"], checked = (b.psCmd.rank or 0) == 0, onClick = function() b.psCmd.rank = 0; touch() end } }
			for r = 1, 10 do
				items[#items + 1] = { text = format(L["Rank %d"], r), checked = b.psCmd.rank == r, onClick = function() b.psCmd.rank = r; touch() end }
			end
			return items
		end)
		b.FbL = W.Text(b, "small", "textMuted")
		b.FbL:SetText(L["Fallback spell"])
		b.Fallback = editBox(b, { onChange = function(t) if b.psCmd then b.psCmd.fallback = t end; touch(true) end })
		b.FbTarget = chip(b, L["Then current target"], function()
			if b.psCmd then b.psCmd.fallbackTarget = not b.psCmd.fallbackTarget; touch() end
		end)
		b.StepL = W.Text(b, "small", "textMuted")
		b.StepL:SetText(L["Steps"])
		b.AddStep = W.Button(b, L["Add step"], function()
			if b.psCmd then b.psCmd.steps[#b.psCmd.steps + 1] = ""; touch() end
		end, { compact = true, height = 20 })
		b.steps = {}
		b.ResetL = W.Text(b, "small", "textMuted")
		b.ResetL:SetText(L["Reset when"])
		b.reset = {}
		local function resetChip(key, label)
			b.reset[key] = chip(b, label, function()
				if not b.psCmd then return end
				b.psCmd.reset[key] = not b.psCmd.reset[key]
				touch()
			end)
		end
		resetChip("target", L["Target changes"])
		resetChip("combat", L["Combat starts"])
		resetChip("shift", L["Shift"])
		resetChip("ctrl", L["Ctrl"])
		resetChip("alt", L["Alt"])
		b.SecL = W.Text(b, "small", "textMuted")
		b.SecL:SetText(L["After seconds"])
		b.Seconds = editBox(b, { numeric = true, height = 22, letters = 3, onChange = function(t)
			if not b.psCmd then return end
			b.psCmd.reset.seconds = tonumber(t)
			touch(true)
		end })
		b.Remove = W.Button(b, L["Remove"], function()
			for n = 1, #draft.cmds do
				if draft.cmds[n] == b.psCmd then table.remove(draft.cmds, n); break end
			end
			if #draft.cmds == 0 then draft.cmds[1] = newCommand("cast") end
			touch()
		end, { compact = true, height = 20, danger = true })
		cmdBlocks[i] = b
	end
end

local function ensureSteps(block, n)
	for i = #block.steps + 1, n do
		local idx = i
		local e = editBox(block, { height = 22, onChange = function(t)
			if block.psCmd then block.psCmd.steps[idx] = t end
			touch(true)
		end })
		block.steps[i] = e
	end
end

local function place(region, x, y, w)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", region:GetParent(), "TOPLEFT", x, -y)
	if w then region:SetWidth(w) end
end

local function flowChips(parent, items, x, y, width, gap)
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

local function filteredBook()
	local q = bookFilter:lower()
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

function relayout()
	if not root then return end
	local width = hub and (hub:GetWidth() - (hub.psRail or 0) - (hub.psSidebar or SH.sidebar) - 2) or 0
	if width <= 0 then width = 878 end
	width = width - SH.pad * 2
	local pad = SH.pad
	local leftW = min(COL_SPELL, floor(width * 0.32))
	if width < 640 then leftW = width end
	local rightW = width < 640 and width or (width - leftW - 16)
	local stacked = width < 640

	content:SetWidth(width + pad * 2)
	parts.Left:SetWidth(leftW)
	parts.Right:SetWidth(rightW)
	place(parts.Left, pad, 8, leftW)
	if stacked then
		-- height filled later
	else
		parts.Right:ClearAllPoints()
		parts.Right:SetPoint("TOPLEFT", parts.Left, "TOPRIGHT", 16, 0)
	end

	-- macros
	local y = 0
	place(parts.MacroH, 0, y, leftW)
	y = y + 28
	place(parts.ScopeAcc, 0, y)
	place(parts.ScopeChar, (parts.ScopeAcc:GetWidth() or 60) + 6, y)
	parts.ScopeAcc:SetOn(not draft.perChar)
	parts.ScopeChar:SetOn(draft.perChar and true or false)
	place(parts.New, leftW - (parts.New:GetWidth() or 80), y)
	y = y + 28
	local macros, used, cap = M.ListMacros(draft.perChar)
	ensureMacroRows(#macros)
	for i = 1, #macroRows do
		local r, rec = macroRows[i], macros[i]
		if rec then
			r.psRec = rec
			setIcon(r.Icon, rec.icon)
			r.Label:SetText(rec.name)
			W.Color(r.Label, selectedIndex == rec.index and "accent" or "text")
			place(r, 0, y, leftW)
			r:Show()
			y = y + ROW_H
		else
			r:Hide()
		end
	end
	if #macros == 0 then
		place(parts.MacroEmpty, 0, y, leftW)
		parts.MacroEmpty:Show()
		y = y + (parts.MacroEmpty:GetStringHeight() or 16) + 8
	else
		parts.MacroEmpty:Hide()
	end
	y = y + 8
	place(parts.SpellH, 0, y, leftW)
	y = y + 28
	place(parts.Search, 0, y, leftW)
	y = y + 36
	local shown = filteredBook()
	ensureSpellRows(max(#shown, 1))
	local spellStart, shownN = y, 0
	for i = 1, #spellRows do
		local r, sp = spellRows[i], shown[i]
		if sp then
			r.psSpell = sp
			setIcon(r.Icon, sp.icon)
			r.Label:SetText(sp.sub and sp.sub ~= "" and (sp.name .. "  " .. sp.sub) or sp.name)
			place(r, 0, y, leftW)
			r:Show()
			y = y + ROW_H
			shownN = shownN + 1
		else
			r:Hide()
		end
	end
	if shownN == 0 then
		place(parts.SpellEmpty, 0, y, leftW)
		parts.SpellEmpty:Show()
		y = y + (parts.SpellEmpty:GetStringHeight() or 16) + 8
	else
		parts.SpellEmpty:Hide()
	end
	local leftH = y + 8
	parts.Left:SetHeight(leftH)

	-- builder
	y = 0
	place(parts.NameL, 0, y)
	y = y + 16
	place(parts.Icon, 0, y)
	setIcon(parts.Icon.Tex, draft.icon)
	place(parts.Name, 40, y + 2, rightW - 40)
	if parts.Name:GetText() ~= (draft.name or "") and not parts.Name:HasFocus() then
		parts.Name:SetText(draft.name or "")
	end
	y = y + 40
	parts.Tip:SetOn(draft.showtip and true or false)
	place(parts.Tip, 0, y)
	y = y + 30
	place(parts.CmdH, 0, y, rightW - (parts.AddCmd:GetWidth() or 80) - 8)
	place(parts.AddCmd, rightW - (parts.AddCmd:GetWidth() or 80), y + 2)
	y = y + 28

	ensureCmdBlocks(#draft.cmds)
	for i = 1, #cmdBlocks do
		local b, cmd = cmdBlocks[i], draft.cmds[i]
		if not cmd then b:Hide() else
			b.psCmd = cmd
			b:Show()
			place(b, 0, y, rightW)
			local iy = 8
			W.SetButtonText(b.Kind, kindLabel(cmd.kind))
			place(b.Kind, 8, iy)
			place(b.Remove, rightW - (b.Remove:GetWidth() or 60) - 8, iy)
			b.Remove:SetShown(#draft.cmds > 1 or cmd.kind ~= "cast" or trim(cmd.action) ~= "")
			iy = iy + 28
			local needsAct = NEEDS_ACTION[cmd.kind] or NEEDS_STEPS[cmd.kind] or cmd.kind == "raw"
			local showTarget = cmd.kind ~= "raw"
			b.TargetL:SetShown(showTarget)
			b.Target:SetShown(showTarget)
			if showTarget then
				W.SetButtonText(b.Target, targetLabel(cmd.target))
				place(b.TargetL, 8, iy)
				place(b.Target, 8 + (b.TargetL:GetStringWidth() or 40) + 8, iy - 2)
				iy = iy + 26
			end
			b.CondL:SetShown(showTarget)
			b.More:SetShown(showTarget)
			local condY = iy
			if showTarget then
				place(b.CondL, 8, iy)
				place(b.More, 8 + (b.CondL:GetStringWidth() or 50) + 8, iy)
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
					if moreConds then
						c:Show()
						c:SetOn(hasCond(cmd, pair[1]) ~= nil)
						chips[#chips + 1] = c
					else
						if hasCond(cmd, pair[1]) then
							c:Show()
							c:SetOn(true)
							chips[#chips + 1] = c
						else
							c:Hide()
						end
					end
				end
				iy = flowChips(b, chips, 8, iy, rightW - 16)
			else
				for _, c in pairs(b.chips) do c:Hide() end
			end

			local seq = NEEDS_STEPS[cmd.kind]
			b.ActionL:SetShown(NEEDS_ACTION[cmd.kind] or cmd.kind == "raw")
			b.Action:SetShown(NEEDS_ACTION[cmd.kind] or cmd.kind == "raw")
			b.Rank:SetShown(cmd.kind == "cast")
			b.FbL:SetShown(NEEDS_ACTION[cmd.kind])
			b.Fallback:SetShown(NEEDS_ACTION[cmd.kind])
			b.FbTarget:SetShown(NEEDS_ACTION[cmd.kind] and cmd.target ~= "")
			b.StepL:SetShown(seq)
			b.AddStep:SetShown(seq)
			b.ResetL:SetShown(seq and cmd.kind == "castsequence")
			for _, c in pairs(b.reset) do c:SetShown(seq and cmd.kind == "castsequence") end
			b.SecL:SetShown(seq and cmd.kind == "castsequence")
			b.Seconds:SetShown(seq and cmd.kind == "castsequence")
			for s = 1, #b.steps do b.steps[s]:SetShown(false) end

			if NEEDS_ACTION[cmd.kind] or cmd.kind == "raw" then
				place(b.ActionL, 8, iy)
				iy = iy + 16
				local actW = cmd.kind == "cast" and (rightW - 16 - 80) or (rightW - 16)
				place(b.Action, 8, iy, actW)
				if not b.Action:HasFocus() then b.Action:SetText(cmd.kind == "raw" and (cmd.raw or "") or (cmd.action or "")) end
				if cmd.kind == "cast" then
					W.SetButtonText(b.Rank, (cmd.rank or 0) > 0 and format(L["Rank %d"], cmd.rank) or L["Highest"])
					place(b.Rank, 8 + actW + 6, iy)
				end
				iy = iy + 30
				if NEEDS_ACTION[cmd.kind] then
					place(b.FbL, 8, iy)
					iy = iy + 16
					place(b.Fallback, 8, iy, rightW - 16)
					if not b.Fallback:HasFocus() then b.Fallback:SetText(cmd.fallback or "") end
					iy = iy + 28
					if cmd.target ~= "" then
						b.FbTarget:SetOn(cmd.fallbackTarget and true or false)
						place(b.FbTarget, 8, iy)
						iy = iy + 26
					end
				end
			end
			if seq then
				place(b.StepL, 8, iy)
				place(b.AddStep, rightW - (b.AddStep:GetWidth() or 70) - 8, iy - 2)
				iy = iy + 22
				ensureSteps(b, #cmd.steps)
				for s = 1, #cmd.steps do
					local e = b.steps[s]
					place(e, 8, iy, rightW - 16)
					if not e:HasFocus() then e:SetText(cmd.steps[s] or "") end
					e:Show()
					iy = iy + 26
				end
				if cmd.kind == "castsequence" then
					place(b.ResetL, 8, iy)
					iy = iy + 18
					local rchips = { b.reset.target, b.reset.combat, b.reset.shift, b.reset.ctrl, b.reset.alt }
					b.reset.target:SetOn(cmd.reset.target and true or false)
					b.reset.combat:SetOn(cmd.reset.combat and true or false)
					b.reset.shift:SetOn(cmd.reset.shift and true or false)
					b.reset.ctrl:SetOn(cmd.reset.ctrl and true or false)
					b.reset.alt:SetOn(cmd.reset.alt and true or false)
					iy = flowChips(b, rchips, 8, iy, rightW - 16)
					place(b.SecL, 8, iy)
					place(b.Seconds, 8 + (b.SecL:GetStringWidth() or 80) + 8, iy - 2, 48)
					if not b.Seconds:HasFocus() then
						b.Seconds:SetText(cmd.reset.seconds and tostring(cmd.reset.seconds) or "")
					end
					iy = iy + 26
				end
			end
			b:SetHeight(iy + 8)
			y = y + iy + 16
		end
	end

	local body = bodyNow()
	local n = #body
	place(parts.PreviewH, 0, y, rightW - 80)
	parts.Count:SetText(format(L["%d / %d"], n, MAX_BODY))
	W.Color(parts.Count, n > MAX_BODY and "danger" or (n >= WARN_AT and "warning" or "textMuted"))
	place(parts.Count, rightW - 70, y + 8, 70)
	parts.Count:SetJustifyH("RIGHT")
	y = y + 28
	place(parts.Preview, 0, y, rightW)
	if not parts.Preview:HasFocus() then parts.Preview:SetText(body) end
	y = y + 98
	if n >= WARN_AT and n <= MAX_BODY and not noteText then
		-- keep existing notes first
	end
	if not noteText and n >= WARN_AT and n <= MAX_BODY then
		parts.Note:SetText(L["Close to the 255-character limit."])
		W.Color(parts.Note, "warning")
	elseif not noteText and n > MAX_BODY then
		parts.Note:SetText(format(L["Too long: %d / %d"], n, MAX_BODY))
		W.Color(parts.Note, "danger")
	else
		parts.Note:SetText(noteText or "")
		W.Color(parts.Note, noteKind == "danger" and "danger" or (noteKind == "ok" and "accent" or "textMuted"))
	end
	place(parts.Note, 0, y, rightW)
	local nh = (parts.Note:GetText() ~= "" and (parts.Note:GetStringHeight() or 16) + 8) or 0
	y = y + nh
	W.SetButtonText(parts.Save, selectedIndex and L["Update"] or L["Save"])
	local canWrite = not combat() and n <= MAX_BODY and trim(draft.name) ~= ""
	if canWrite then parts.Save:Enable() else parts.Save:Disable() end
	if selectedIndex and not combat() then parts.Pick:Enable() else parts.Pick:Disable() end
	if selectedIndex and not combat() then parts.Del:Enable() else parts.Del:Disable() end
	place(parts.Save, 0, y)
	place(parts.Pick, (parts.Save:GetWidth() or 70) + 8, y)
	place(parts.Del, rightW - (parts.Del:GetWidth() or 70), y)
	y = y + 36
	parts.Right:SetHeight(y)
	if stacked then
		parts.Right:ClearAllPoints()
		parts.Right:SetPoint("TOPLEFT", parts.Left, "BOTTOMLEFT", 0, -16)
	end
	local total = (stacked and (leftH + 16 + y) or max(leftH, y)) + 24
	W.SetScrollContent(scroll, total)
end

function M.Render()
	if not root then return end
	book = M.ReadBook()
	if hub then W.ShellTitle(hub, L["Nolvus Macros"], L["Build a macro from your spells and save it to a game slot."]) end
	relayout()
end

function M.Show()
	if UI.ShowPicker then UI.ShowPicker() end
	local P = UI.Picker
	if P and P.ShowSection then P.ShowSection(KEY) end
end

local function visible() return root and root:IsVisible() end
for _, e in ipairs({ "UPDATE_MACROS", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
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
