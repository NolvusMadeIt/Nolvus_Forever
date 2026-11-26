-- Nolvus Guides Studio Writer (3.0): the 2.x writer window, loaded on demand by Nolvus_Guides.
local NG = NolvusGuides
if not (NG and NG.Legacy) then return end
local ns = NG.Legacy
local L, Theme, W, UI = ns.L, ns.Theme, ns.Widgets, ns.UI
local SV = UI and UI.Studio
if not SV then return end
local format, floor, max, min, tostring, tonumber, type = string.format, math.floor, math.max, math.min, tostring, tonumber, type
local ipairs, pairs, unpack = ipairs, pairs, unpack
local tinsert, tremove, concat = table.insert, table.remove, table.concat

local function S() return ns.Studio end
local function G() return S().Grammar end

---------------------------------------------------------------------------
-- The model
---------------------------------------------------------------------------

local VM = {}
SV.VM = VM

local function trim(s) return (s:match("^%s*(.-)%s*$")) end
local function restOf(t) return t:match("^%S+%s*(.-)%s*$") or "" end
local function quote(s)
	s = tostring(s):gsub("[\r\n]+", " ")
	return '"' .. s:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end
local function isQ(w) return type(w) == "string" and w:sub(1, 1) == '"' end
local function unq(w)
	if not isQ(w) then return w end
	return (w:sub(2, -2):gsub("\\(.)", "%1"))
end
local function oneLine(s) return trim((tostring(s or ""):gsub("[\r\n]+", " "))) end
VM.Quote = quote

local MAIN = {
	accept = "quest", turnin = "quest", complete = "quest", abandon = "quest",
	kill = "npc", talk = "npc", vendor = "npc", train = "train",
	collect = "item", use = "item", destroy = "item", buy = "item",
	interact = "object", ["goto"] = "coord", explore = "coord",
	learn = "spell", cast = "spell", craft = "spell", achieve = "achievement",
	level = "level", money = "money", wait = "seconds", task = "text", skill = "skill", rep = "rep",
}
VM.MAIN = MAIN
local MAIN_NEEDED = { quest = true, item = true, object = true, spell = true, achievement = true, level = true,
	money = true, seconds = true, text = true, skill = true, rep = true, coord = true }
VM.MAIN_NEEDED = MAIN_NEEDED
local MAIN_NEEDED_VERB = { kill = true, talk = true }

local function positional(verb, w)
	local g = G()
	local a = w[1]
	local a1 = a and not isQ(a) and not g.MOD_WORDS[a:lower()] and a or nil
	local mk = MAIN[verb]
	if mk == "quest" or mk == "item" or mk == "object" or mk == "spell" or mk == "achievement"
		or mk == "level" or mk == "money" or mk == "seconds" or verb == "talk" then
		return a1 and 1 or 0
	elseif verb == "kill" then
		return (isQ(a) or a1) and 1 or 0
	elseif mk == "coord" then
		return (a1 and g.coord(a1)) and 1 or 0
	elseif verb == "train" then
		if a1 and (a1:lower() == "class" or tonumber(a1)) then return 1 end
		if a and (isQ(a) or a1) then
			local r = w[2]
			if r and not isQ(r) and not g.NUMBER_MODS[r:lower()] and not r:find("^[x@]") and r:lower() ~= "optional" then return 2 end
			return 1
		end
		return 0
	elseif verb == "vendor" then
		return tonumber(a1) and 1 or 0
	elseif verb == "task" then
		return isQ(a) and 1 or #w
	elseif verb == "skill" or verb == "rep" then
		return min(2, #w)
	end
	return 0
end

function VM.Parts(verb, w)
	local g = G()
	local parts = {}
	local n = positional(verb, w)
	if n > 0 then parts[1] = { k = "main", w = { unpack(w, 1, n) } } end
	local i = n + 1
	while i <= #w do
		local v = w[i]
		local low = v:lower()
		local k, take = "other", 1
		if isQ(v) then k = "name"
		elseif low:find("^x%d+$") then k = "count"
		elseif v:sub(1, 1) == "@" then k = "at"; take = (v == "@" and w[i + 1]) and 2 or 1
		elseif low == "quest" then k = "quest"; take = 2
		elseif g.NUMBER_MODS[low] then k = low; take = 2
		elseif low == "xp" or low == "money" then take = 2
		elseif low == "choose" or low == "reward" then
			local j = i + 1
			while w[j] do
				local more = w[j]:find(",$")
				j = j + 1
				if not more then break end
			end
			take = j - i
		elseif low == "optional" or low == "direct" or low == "nearest" then k = low
		elseif low == "group" then take = tonumber(w[i + 1] or "") and 2 or 1
		elseif low == "only" then
			local j = i + 1
			while w[j] and not isQ(w[j]) and g.condWord(w[j]) do j = j + 1 end
			take = j - i
		end
		take = max(1, min(take, #w - i + 1))
		parts[#parts + 1] = { k = k, w = { unpack(w, i, i + take - 1) } }
		i = i + take
	end
	return parts
end

local function flat(parts)
	local out = {}
	for _, p in ipairs(parts) do for _, x in ipairs(p.w) do out[#out + 1] = x end end
	return out
end

local function classify(raw, inStep)
	local g = G()
	local line = raw:gsub("\r$", "")
	local t = trim(line)
	local e = { raw = raw, inStep = inStep or nil }
	if t == "" then
		e.kind = "blank"
	elseif t:sub(1, 1) == "#" then
		e.kind, e.text = "comment", trim(t:sub(2))
	else
		local kw = t:match("^(%S+)"):lower()
		if kw == "step" then
			e.kind, e.title = "step", g.unquote(restOf(t))
		elseif not inStep then
			if g.HEADER[kw] then e.kind, e.kw, e.value = "head", kw, restOf(t) else e.kind, e.kw = "raw", kw end
		elseif kw == "tip" or kw == "note" then
			e.kind, e.text = kw, restOf(t)
		elseif g.VERBS[kw] then
			local words, note = g.rawWords(t)
			if words then
				tremove(words, 1)
				e.kind, e.verb, e.note = "goal", kw, note
				e.parts = VM.Parts(kw, words)
			else
				e.kind, e.kw = "raw", kw
			end
		else
			e.kind, e.kw = "raw", kw
		end
	end
	return e
end
VM.Classify = classify

local function isGap(e) return e.kind == "blank" or e.kind == "comment" end

function VM.Parse(text)
	text = text or ""
	local doc = { head = {}, steps = {} }
	if text == "" then return doc end
	local lines = {}
	for l in (text .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = l end
	if lines[#lines] == "" then lines[#lines] = nil; doc.nl = true end
	local step
	for _, l in ipairs(lines) do
		local e = classify(l, step ~= nil)
		if e.kind == "step" then
			local from = step and step.body or doc.head
			local pre = {}
			while #from > 0 and isGap(from[#from]) do tinsert(pre, 1, tremove(from)) end
			step = { line = e, pre = pre, body = {} }
			doc.steps[#doc.steps + 1] = step
		else
			local into = step and step.body or doc.head
			into[#into + 1] = e
		end
	end
	return doc
end

function VM.Render(e)
	local k = e.kind
	local ind = e.inStep and "  " or ""
	if k == "head" then
		local v = oneLine(e.value)
		return e.kw .. (v ~= "" and (" " .. v) or "")
	elseif k == "step" then
		local t = oneLine(e.title)
		return "step" .. (t ~= "" and (" " .. t) or "")
	elseif k == "tip" or k == "note" then
		return "  " .. k .. " " .. oneLine(e.text)
	elseif k == "comment" then
		return ind .. "# " .. oneLine(e.text)
	elseif k == "goal" then
		local w = flat(e.parts)
		local s = "  " .. e.verb .. (#w > 0 and (" " .. concat(w, " ")) or "")
		local n = e.note and oneLine(e.note) or ""
		if n ~= "" then s = s .. " -- " .. n end
		return s
	elseif k == "blank" then
		return ""
	end
	local t = oneLine(e.text or e.raw)
	if e.inStep and t ~= "" then t = "  " .. t end
	return t
end

function VM.Text(doc, want)
	local out, at = {}, nil
	local off = 0
	local function put(e)
		if e.pending then return end
		if e == want then at = off end
		out[#out + 1] = e.dirty and VM.Render(e) or e.raw
		off = off + #out[#out] + 1
	end
	for _, e in ipairs(doc.head) do put(e) end
	for _, st in ipairs(doc.steps) do
		if not st.pending then
			for _, e in ipairs(st.pre) do put(e) end
			put(st.line)
			for _, e in ipairs(st.body) do put(e) end
		end
	end
	local s = concat(out, "\n")
	if doc.nl and #out > 0 then s = s .. "\n" end
	return s, at
end

function VM.Entry(doc, si, ri)
	if si == 0 then return doc.head[ri] end
	local st = doc.steps[si]
	if not st then return nil end
	if not ri then return st.line end
	return st.body[ri]
end

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copy(x) end
	return t
end
VM.Copy = copy

function VM.Find(e, k)
	for i, p in ipairs(e.parts or {}) do if p.k == k then return p, i end end
end

VM.FIELD = { quest = true, map = true, npc = true }
local FLAGS = { optional = true }
local function isMore(pk) return pk == "other" or pk == "direct" or pk == "nearest" or (G().NUMBER_MODS[pk] and not VM.FIELD[pk]) end

function VM.Get(e, k)
	if k == "note" then return e.note or "" end
	if k == "coord" then
		if MAIN[e.verb] == "coord" then return VM.Get(e, "main") end
		local p = VM.Find(e, "at")
		if not p then return "" end
		return (p.w[2] or p.w[1]:sub(2))
	end
	if k == "more" then
		local w = {}
		for _, p in ipairs(e.parts or {}) do
			if isMore(p.k) then for _, x in ipairs(p.w) do w[#w + 1] = x end end
		end
		return concat(w, " ")
	end
	local p = VM.Find(e, k)
	if FLAGS[k] then return p ~= nil end
	if not p then return "" end
	if k == "main" then
		if #p.w == 1 then return unq(p.w[1]) end
		return concat(p.w, " ")
	elseif k == "name" then return unq(p.w[1])
	elseif k == "count" then return p.w[1]:sub(2)
	end
	return p.w[2] or ""
end

local function normCoord(v)
	local x, y = tostring(v):match("^%s*@?%s*([%d%.]+)%s*[,%s]%s*([%d%.]+)%s*$")
	if x then return x .. "," .. y end
	return trim(tostring(v))
end
VM.NormCoord = normCoord

function VM.Set(e, k, v)
	if type(v) == "string" then v = oneLine(v) end
	local empty = v == nil or v == false or v == ""
	if k == "note" then
		e.note = not empty and v or nil
		e.dirty = true
		return
	end
	local words
	if k == "coord" then
		if MAIN[e.verb] == "coord" then return VM.Set(e, "main", v) end
		k = "at"
		words = not empty and { "@" .. normCoord(v) } or nil
	elseif empty then
		words = nil
	elseif k == "main" then
		local mk = MAIN[e.verb]
		if mk == "text" or (e.verb == "kill" and not tonumber(v)) then words = { quote(v) }
		elseif mk == "coord" then words = { normCoord(v) }
		elseif mk == "train" or mk == "skill" or mk == "rep" then words = G().rawWords(v) or { quote(v) }
		else words = { (v:gsub("%s+", "")) } end
	elseif k == "name" then words = { quote(v) }
	elseif k == "count" then words = { "x" .. (tostring(v):gsub("^x", "")) }
	elseif FLAGS[k] then words = { k }
	elseif k == "more" then words = G().rawWords(v) or { v }
	else words = { k, (tostring(v):gsub("%s+", "")) } end
	if k == "more" then
		for i = #e.parts, 1, -1 do if isMore(e.parts[i].k) then tremove(e.parts, i) end end
		if words and #words > 0 then e.parts[#e.parts + 1] = { k = "other", w = words } end
	else
		local p, i = VM.Find(e, k)
		if not words then
			if p then tremove(e.parts, i) end
		elseif p then
			p.w = words
		elseif k == "main" then
			tinsert(e.parts, 1, { k = k, w = words })
		else
			e.parts[#e.parts + 1] = { k = k, w = words }
		end
	end
	e.parts = VM.Parts(e.verb, flat(e.parts))
	e.dirty = true
end

function VM.SetVerb(e, verb)
	if not G().VERBS[verb] or e.verb == verb then return end
	if MAIN[e.verb] ~= MAIN[verb] then
		local p, i = VM.Find(e, "main")
		if p then tremove(e.parts, i) end
	end
	e.verb = verb
	e.parts = VM.Parts(verb, flat(e.parts))
	e.dirty = true
end

function VM.Allowed(e, k)
	local v = e and e.verb
	if not v then return false, L["Pick a goal first."] end
	local mk = MAIN[v]
	if k == "main" then
		if not mk then return false, format(L["%s takes no id: its place name goes in Name shown."], v) end
		return true
	elseif k == "name" then
		if v == "money" or v == "task" or v == "skill" or v == "rep" or v == "level" then return false, format(L["%s shows its own text: no name."], v) end
		local p = VM.Find(e, "main")
		if v == "kill" and p and isQ(p.w[1]) then return false, L["This kill is by name already."] end
		return true
	elseif k == "map" then
		if VM.Get(e, "coord") == "" then return false, L["Give it a place (x,y) first: map is the place's map."] end
		return true
	elseif k == "count" then
		if v == "kill" or v == "collect" or v == "buy" then return true end
		return false, L["Only kill, collect and buy goals count (x5)."]
	elseif k == "quest" then
		if mk == "quest" then return false, L["This goal's own id is its quest."] end
		return true
	elseif k == "npc" then
		if v == "accept" or v == "turnin" or v == "buy" then return true end
		return false, L["npc is read on accept, turn in and buy goals (who gives it, takes it in or sells it)."]
	end
	return true
end

function VM.Ready(e)
	local mk = MAIN[e.verb]
	if (mk and MAIN_NEEDED[mk]) or MAIN_NEEDED_VERB[e.verb] then
		if VM.Get(e, "main") == "" then return false end
	end
	if G().PLACE_VERBS[e.verb] and VM.Get(e, "name") == "" then return false end
	return true
end

VM.LISTS = { pro = true, con = true, reward = true }
function VM.Head(doc, kw)
	for i, e in ipairs(doc.head) do if e.kind == "head" and e.kw == kw then return e, i end end
end

local function rank(kw)
	for i, k in ipairs(G().FORMAT_ORDER) do if k == kw then return i end end
	return 900
end

function VM.AddHead(doc, kw, value)
	local e = { kind = "head", kw = kw, value = oneLine(value), dirty = true, raw = "" }
	local r = rank(kw)
	local at
	for i, h in ipairs(doc.head) do
		if h.kind == "head" and rank(h.kw) <= r then at = i end
	end
	if not at then
		at = 0
		for i, h in ipairs(doc.head) do
			if h.kind == "head" then break end
			at = i
		end
	end
	tinsert(doc.head, at + 1, e)
	return e
end

function VM.SetHead(doc, kw, value)
	value = oneLine(value)
	local e, i = VM.Head(doc, kw)
	if value == "" then
		if e then tremove(doc.head, i) end
		return
	end
	if e then e.value, e.dirty = value, true else VM.AddHead(doc, kw, value) end
end

function VM.NewStep(doc, after, title)
	local st = { line = { kind = "step", title = oneLine(title or ""), dirty = true, raw = "" }, pre = {}, body = {} }
	if #doc.head > 0 or #doc.steps > 0 then st.pre[1] = { kind = "blank", raw = "", dirty = true } end
	local at = min(#doc.steps, after or #doc.steps) + 1
	tinsert(doc.steps, at, st)
	return st, at
end

function VM.MoveStep(doc, i, dir)
	local j = i + dir
	if not (doc.steps[i] and doc.steps[j]) then return nil end
	doc.steps[i], doc.steps[j] = doc.steps[j], doc.steps[i]
	return j
end

function VM.RemoveStep(doc, i)
	if doc.steps[i] then tremove(doc.steps, i) end
end

local function bodySlot(st, ri)
	if ri and st.body[ri] then return ri + 1 end
	local n = #st.body
	while n > 0 and st.body[n].kind == "blank" do n = n - 1 end
	return n + 1
end

function VM.AddLine(st, ri, e)
	e.inStep, e.dirty, e.raw = true, true, e.raw or ""
	local at = bodySlot(st, ri)
	tinsert(st.body, at, e)
	return at
end

function VM.MoveLine(st, ri, dir)
	local j = ri + dir
	while st.body[j] and st.body[j].kind == "blank" do j = j + dir end
	if not (st.body[ri] and st.body[j]) then return nil end
	st.body[ri], st.body[j] = st.body[j], st.body[ri]
	return j
end

function VM.HasLine(st, kw)
	for _, e in ipairs(st.body) do if e.kind == "raw" and e.kw == kw then return true end end
	return false
end

local errCache = {}
local function errorsOf(text)
	local c = errCache[text]
	if c then return c end
	local def, errs = S().Compile(text)
	c = {}
	for _, msg in ipairs(def and {} or (errs or {})) do c[#c + 1] = { full = msg, key = (msg:gsub("^[^:]*%d+[^:]*:%s*", "")) } end
	errCache = { [text] = c }
	return c
end
VM.ErrorsOf = errorsOf

function VM.Valid(old, new)
	local before = {}
	for _, e in ipairs(errorsOf(old)) do before[e.key] = (before[e.key] or 0) + 1 end
	for _, e in ipairs(errorsOf(new)) do
		if (before[e.key] or 0) > 0 then
			before[e.key] = before[e.key] - 1
		else
			return false, e.full
		end
	end
	return true
end

---------------------------------------------------------------------------
-- The view: state, edits, selection
---------------------------------------------------------------------------

local V = { free = {}, used = {}, sel = { step = nil, row = nil } }
SV.Visual = V

local HEAD_PAD, CARD_GAP = 12, 18
local CARD_HEAD, CARD_FOOT = 40, 40
local CARD_PAD = 14
local GOAL_PAD, GOAL_GAP = 10, 10
local FS_LABEL, FS_TEXT = 11, 12
local LABEL_H, BOX_H, ROW_GAP = 16, 24, 12
local FIELD_H = LABEL_H + BOX_H + ROW_GAP
local ROW1 = FIELD_H + 1
local MIN_CARD = 360
local BTN_W = 100
function V.Metrics()
	local size = tonumber(SV.Pref and SV.Pref("size")) or 12
	FS_TEXT = max(10, min(16, size))
	FS_LABEL = max(10, FS_TEXT - 1)
	LABEL_H = FS_LABEL + 5
	BOX_H = max(24, FS_TEXT + 12)
	FIELD_H = LABEL_H + BOX_H + ROW_GAP
	ROW1 = FIELD_H + 1
	return { label = FS_LABEL, text = FS_TEXT, labelH = LABEL_H, boxH = BOX_H, fieldH = FIELD_H, minCard = MIN_CARD, buttons = BTN_W,
		cardPad = CARD_PAD, goalPad = GOAL_PAD, goalGap = GOAL_GAP, cardGap = CARD_GAP, perLine = 3 }
end

function V.CardWidth()
	local sw = V.scroll and V.scroll:GetWidth()
	return max(MIN_CARD, (V.psWidth or sw or 600) - 16)
end
function V.RowWidth() return V.CardWidth() - 2 * CARD_PAD end

local function fsize(fs, size)
	if not (fs and fs.GetFont) then return end
	local path, h, flags = fs:GetFont()
	if path and h ~= size then fs:SetFont(path, size, flags or "") end
end
local RO_WHY = L["Example Quest is read-only: File, New guide starts one of your own."]

local function hex(name) return Theme.Hex and Theme.Hex(name) or "ffffffff" end
local function col(name, s) return "|c" .. hex(name) .. tostring(s) .. "|r" end
local function active() return SV.Active() end

function V.Mode(b)
	if not b then return "code" end
	local v = b.view
	if type(v) == "table" and (v.mode == "visual" or v.mode == "code") then return v.mode end
	return SV.Pref("visualDefault") ~= false and "visual" or "code"
end

function V.On()
	local win = SV.Win()
	if not (win and win:IsShown()) then return false end
	local _, b = active()
	return b ~= nil and V.Mode(b) == "visual"
end

local function view(b)
	if type(b.view) ~= "table" then b.view = {} end
	return b.view
end

function V.SetMode(mode)
	local _, b = active()
	if not b then return SV.Status(L["Open or make a guide first (File, New guide)."], "warning") end
	view(b).mode = mode
	if mode == "visual" then V.Load(true) end
	SV.Layout()
	if mode == "visual" then V.FollowCursor() end
	V.PaintModeLink()
	SV.Remember()
	SV.RefreshSide()
	SV.Status(mode == "visual" and L["Visual mode: the guide as a form. The toolbar's Visual | Code (or View) shows the text."]
		or L["Code mode: the guide as text."], "textDim")
end

function V.Toggle()
	local _, b = active()
	V.SetMode(V.Mode(b) == "visual" and "code" or "visual")
end

function V.Load(force)
	local key, b = active()
	if not b then V.doc, V.key, V.text = nil, nil, nil; return end
	if not force and V.key == key and V.text == b.text and V.doc then return end
	local same = V.key == key and V.doc ~= nil
	V.doc = VM.Parse(b.text)
	V.key, V.text = key, b.text
	local v = view(b)
	local folded = type(v.collapsed) == "table" and v.collapsed or {}
	for i, st in ipairs(V.doc.steps) do st.collapsed = (folded[i] or folded[tostring(i)]) and true or nil end
	if not same then
		V.sel.step, V.sel.row = tonumber(v.card), nil
		V.psTop = tonumber(v.top)
		V.headOpen = v.headOpen ~= false
	end
	if V.sel.step and V.sel.step > 0 and not V.doc.steps[V.sel.step] then V.sel.step = #V.doc.steps > 0 and #V.doc.steps or nil end
end

function V.SaveView()
	local key, b = active()
	if not (b and V.doc and V.key == key) then return end
	local v = view(b)
	local folded
	for i, st in ipairs(V.doc.steps) do
		if st.collapsed and not st.pending then folded = folded or {}; folded[i] = true end
	end
	v.collapsed = folded
	v.card = V.sel.step
	v.headOpen = (V.headOpen == false) and false or nil
	if V.scroll and V.frame and V.frame:IsShown() then v.top = floor((V.scroll:GetVerticalScroll() or 0) + 0.5) end
end

local function readonly()
	local _, b = active()
	return b and b.readonly
end
V.ReadOnly = readonly

function V.Commit(fn, quiet)
	local _, b = active()
	if not (b and V.doc) then return false end
	if b.readonly then
		SV.Locked(b)
		V.Render()
		return false
	end
	local backup = copy(V.doc)
	fn(V.doc)
	local old = b.text
	local new = VM.Text(V.doc)
	if new == old then V.Render(); return true end
	local ok, why = VM.Valid(old, new)
	if not ok then
		V.doc = backup
		SV.Status(L["Not changed: "] .. tostring(why), "warning")
		V.Render()
		return false
	end
	V.text = new
	SV.ApplyText(new, V.CursorFor())
	V.SaveView()
	V.Render()
	if not quiet then SV.Status(L["Changed (Edit, Undo takes it back)."], "textDim") end
	return true
end

local function unpend(st)
	st.pending, st.line.pending = nil, nil
	for _, e in ipairs(st.pre) do e.pending = nil end
end

function V.TryPending(si, ri)
	local st = V.doc and V.doc.steps[si]
	local e = st and st.body[ri]
	if not (e and e.pending) then return end
	if not VM.Ready(e) then return V.Render() end
	local newStep = st.pending
	local ok = V.Commit(function(d)
		local s2 = d.steps[si]
		if s2.pending then unpend(s2) end
		s2.body[ri].pending = nil
	end, true)
	if ok then SV.Status(newStep and L["Step added with its first goal."] or format(L["%s goal added."], e.verb), "success") end
	return ok
end

function V.CursorFor()
	if not V.doc then return nil end
	local st = V.sel.step and V.sel.step > 0 and V.doc.steps[V.sel.step]
	if not st or st.pending then return nil end
	local target = st.line
	local r = V.sel.row and st.body[V.sel.row]
	if r and not r.pending then target = r end
	local _, at = VM.Text(V.doc, target)
	return at
end

function V.Select(si, ri, quiet)
	V.sel.step, V.sel.row = si, ri
	local at = V.CursorFor()
	if at then SV.SetCursor(at) end
	V.SaveView()
	if not quiet then V.Paint() end
	SV.RefreshSide()
end

function V.FollowCursor()
	if not V.doc then return end
	local _, b = active()
	local pos = SV.Cursor()
	local off, n = 0, 0
	for l in ((b and b.text or "") .. "\n"):gmatch("([^\n]*)\n") do
		if off > pos then break end
		local t = l:match("^%s*(%S+)")
		if t and t:lower() == "step" then n = n + 1 end
		off = off + #l + 1
	end
	if n > 0 then
		V.sel.step, V.sel.row = n, nil
		V.ScrollToCard(n)
	end
	V.Paint()
end

---------------------------------------------------------------------------
-- Controls: labelled boxes, dropdowns, checkboxes, small buttons
---------------------------------------------------------------------------

local function input(parent, label, hint)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(LABEL_H + BOX_H)
	f.Label = W.Text(f, "small", "textDim")
	f.Label:SetPoint("TOPLEFT", f, "TOPLEFT", 1, 0)
	f.Label:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, 0)
	f.Label:SetJustifyH("LEFT")
	f.Label:SetText(label or "")
	f.Box = CreateFrame("Frame", nil, f)
	f.Box:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.Box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	f.Box:SetHeight(BOX_H)
	Theme.Skin(f.Box, "editbox")
	local e = CreateFrame("EditBox", nil, f.Box)
	e:SetPoint("TOPLEFT", f.Box, "TOPLEFT", 6, -2)
	e:SetPoint("BOTTOMRIGHT", f.Box, "BOTTOMRIGHT", -6, 2)
	e:SetAutoFocus(false)
	e:SetMaxLetters(0)
	Theme.Font(e, "body")
	W.Color(e, "text")
	f.E = e
	f.Hint = W.Text(f.Box, "body", "textMuted")
	f.Hint:SetPoint("LEFT", f.Box, "LEFT", 7, 0)
	f.Hint:SetPoint("RIGHT", f.Box, "RIGHT", -6, 0)
	f.Hint:SetJustifyH("LEFT")
	f.Hint:SetWordWrap(false)
	f.Hint:SetText(hint or "")
	local function hintShown() f.Hint:SetShown(e:GetText() == "" and not f.psFocus) end
	e:SetScript("OnEditFocusGained", function()
		f.psFocus = true
		Theme.SetFocused(f.Box, true)
		hintShown()
	end)
	e:SetScript("OnEditFocusLost", function()
		f.psFocus = false
		Theme.SetFocused(f.Box, false)
		hintShown()
		e:SetCursorPosition(0)
		if f.psSkipLost then f.psSkipLost = nil return end
		if f.psCommit and e:GetText() ~= (f.psValue or "") then f.psCommit(f, e:GetText(), "lost") end
	end)
	e:SetScript("OnEnterPressed", function()
		f.psSkipLost = true
		if f.psCommit and e:GetText() ~= (f.psValue or "") then f.psCommit(f, e:GetText(), "enter") end
		e:ClearFocus()
	end)
	e:SetScript("OnEscapePressed", function()
		f.psSkipLost = true
		e:SetText(f.psValue or "")
		e:ClearFocus()
	end)
	e:SetScript("OnTextChanged", function(self, user)
		hintShown()
		if user and f.psOnType then f.psOnType(f, self:GetText()) end
	end)
	e:SetScript("OnTabPressed", function() e:ClearFocus() end)
	f.Box:EnableMouse(true)
	f.Box:SetScript("OnMouseDown", function() if f.psEnabled ~= false then e:SetFocus() end end)
	f.Box:SetScript("OnEnter", function(self)
		local lines = {}
		local v = f.psFocus and "" or (f.psValue or "")
		if v ~= "" then lines[#lines + 1] = { v, 1, 1, 1 } end
		local why = f.psWhy or f.psTip
		if why then lines[#lines + 1] = why end
		if #lines > 0 then W.Tooltip(self, "ANCHOR_TOP", f.Label:GetText() ~= "" and f.Label:GetText() or L["Value"], lines) end
	end)
	f.Box:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	return f
end
V.Input = input

local function combo(f, title, choices, onPick)
	local b = W.IconButton(f.Box, "chevron-down", 18, title, function(self)
		if f.psEnabled == false then return end
		local items = {}
		for _, c in ipairs(choices() or {}) do
			items[#items + 1] = { text = c.text, checked = tostring(c.value) == (f.psValue or ""), onClick = function() onPick(f, c.value) end }
		end
		if #items == 0 then items[1] = { text = L["Nothing in this guide yet: type it instead."], disabled = true } end
		SV.Menu(self, items)
	end, 9)
	b:SetPoint("RIGHT", f.Box, "RIGHT", -2, 0)
	f.E:SetPoint("BOTTOMRIGHT", f.Box, "BOTTOMRIGHT", -22, 2)
	f.Hint:SetPoint("RIGHT", f.Box, "RIGHT", -22, 0)
	f.Pick = b
	return f
end
V.Combo = combo

local function setInput(f, value, enabled, why)
	value = value or ""
	f.psValue = value
	if f.psFS ~= FS_TEXT or f.psBH ~= BOX_H then
		f.psFS, f.psBH = FS_TEXT, BOX_H
		f:SetHeight((f.psNoLabel and 0 or LABEL_H) + BOX_H)
		f.Box:SetHeight(BOX_H)
	end
	fsize(f.Label, FS_LABEL)
	fsize(f.E, FS_TEXT)
	fsize(f.Hint, FS_TEXT)
	if not f.psFocus then
		f.E:SetText(value)
		f.E:SetCursorPosition(0)
	end
	f.psEnabled = enabled ~= false
	f.psWhy = (enabled == false) and why or nil
	if enabled == false then f.E:Disable(); f.E:ClearFocus() else f.E:Enable() end
	f.E:EnableMouse(enabled ~= false)
	f:SetAlpha(enabled == false and 0.45 or 1)
	f.Hint:SetShown(f.E:GetText() == "" and not f.psFocus)
	if f.Pick then if enabled == false then f.Pick:Disable() else f.Pick:Enable() end end
	f:Show()
end
V.SetInput = setInput

local function setBtn(b, enabled, why)
	if enabled == false then b:Disable() else b:Enable() end
	b.psWhy = (enabled == false) and why or nil
	b.psTipLines = b.psWhy and { b.psWhy } or nil
	b:SetAlpha(enabled == false and 0.45 or 1)
	b:Show()
end

local function small(parent, icon, tip, onClick)
	local b = W.IconButton(parent, icon, 22, tip, onClick, 12)
	b.psTipAnchor = "ANCHOR_TOP"
	return b
end

local function dropdown(parent, label, onPick)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(LABEL_H + BOX_H)
	f.Label = W.Text(f, "small", "textDim")
	f.Label:SetPoint("TOPLEFT", f, "TOPLEFT", 1, 0)
	f.Label:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, 0)
	f.Label:SetJustifyH("LEFT")
	f.Label:SetText(label or "")
	f.B = W.Button(f, "", function(self)
		local items = {}
		for _, c in ipairs(f.psChoices or {}) do
			items[#items + 1] = { text = c.text, checked = c.value == f.psValue, onClick = function() onPick(f, c.value) end }
		end
		SV.Menu(self, items)
	end, { height = BOX_H })
	f.B:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.B:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	f.B:HookScript("OnEnter", function(self)
		local lines = { { f.B.Label:GetText() or "", 1, 1, 1 } }
		if f.psWhy then lines[2] = f.psWhy end
		W.Tooltip(self, "ANCHOR_TOP", f.Label:GetText(), lines)
	end)
	f.B:HookScript("OnLeave", function(self) W.HideTooltip(self) end)
	f.Arrow = W.Tex(f.B, "OVERLAY", "chevron-down", "textDim")
	f.Arrow:SetSize(9, 9)
	f.Arrow:SetPoint("RIGHT", f.B, "RIGHT", -7, 0)
	return f
end

local function setDrop(f, choices, value, enabled, why)
	f.psChoices, f.psValue = choices, value
	local text = (value and value ~= "") and tostring(value) or L["(none)"]
	for _, c in ipairs(choices) do if c.value == value then text = c.text end end
	if f.psBH ~= BOX_H then f.psBH = BOX_H; f:SetHeight(LABEL_H + BOX_H); f.B:SetHeight(BOX_H) end
	fsize(f.Label, FS_LABEL)
	fsize(f.B.Label, FS_TEXT)
	W.SetButtonText(f.B, text)
	f.B.Label:ClearAllPoints()
	f.B.Label:SetPoint("LEFT", f.B, "LEFT", 8, 0)
	f.B.Label:SetPoint("RIGHT", f.B, "RIGHT", -20, 0)
	f.B.Label:SetJustifyH("LEFT")
	setBtn(f.B, enabled, why)
	f.B.psTipLines = nil
	f.psWhy = (enabled == false) and why or nil
	f:SetAlpha(enabled == false and 0.45 or 1)
	f:Show()
end

local function check(parent, label, onClick)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(LABEL_H + BOX_H)
	f.C = W.Checkbox(f, function(self)
		if f.psEnabled == false then self:SetChecked(f.psValue) return end
		onClick(f, not f.psValue)
	end)
	f.C:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 2)
	f.T = W.Text(f, "body", "text")
	f.T:SetPoint("LEFT", f.C, "RIGHT", 4, 0)
	f.T:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	f.T:SetText(label)
	f.C:HookScript("OnEnter", function(self) W.Tooltip(self, "ANCHOR_TOP", label, { f.psWhy or f.psTip }) end)
	f.C:HookScript("OnLeave", function(self) W.HideTooltip(self) end)
	return f
end

local function setCheck(f, value, enabled, why)
	fsize(f.T, FS_TEXT)
	if f.psBH ~= BOX_H then f.psBH = BOX_H; f:SetHeight(LABEL_H + BOX_H) end
	f.psValue = value and true or false
	f.C:SetChecked(f.psValue)
	f.psEnabled = enabled ~= false
	f.psWhy = (enabled == false) and why or nil
	if enabled == false then f.C:Disable() else f.C:Enable() end
	f:SetAlpha(enabled == false and 0.45 or 1)
	f:Show()
end

local function lay(parent, y, specs, width, x0)
	local gap, fixed, flex, shown = 6, 0, 0, 0
	for _, s in ipairs(specs) do
		if s[1]:IsShown() then
			shown = shown + 1
			if s[2] > 0 then fixed = fixed + s[2] else flex = flex + 1 end
		end
	end
	local x = x0 or 8
	local rest = max(60, width - x - fixed - gap * max(0, shown - 1))
	for _, s in ipairs(specs) do
		local f = s[1]
		if f:IsShown() then
			local w = s[2] > 0 and s[2] or floor(rest / max(1, flex))
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
			f:SetWidth(w)
			x = x + w + gap
		end
	end
end

function V.Flow(items, width, x0, gap, perLine)
	gap = gap or 12
	x0 = x0 or 0
	perLine = perLine or 99
	local lines, line, used = {}, {}, x0
	for _, it in ipairs(items) do
		local need = it[2] + (#line > 0 and gap or 0)
		if #line > 0 and (used + need > width or #line >= perLine) then
			lines[#lines + 1] = line
			line, used, need = {}, x0, it[2]
		end
		line[#line + 1] = it
		used = used + need
	end
	if #line > 0 then lines[#lines + 1] = line end
	local out = {}
	for li, ln in ipairs(lines) do
		local total, nflex = 0, 0
		for i, it in ipairs(ln) do
			total = total + it[2] + (i > 1 and gap or 0)
			if it[3] then nflex = nflex + 1 end
		end
		local extra = max(0, width - x0 - total)
		local x = x0
		for _, it in ipairs(ln) do
			local w = it[2]
			if nflex > 0 and it[3] then w = w + floor(extra / nflex)
			elseif nflex == 0 and it == ln[#ln] then w = w + extra end
			out[it[1]] = { x, li, w }
			x = x + w + gap
		end
	end
	return out, #lines
end

function V.Search(kind, q, limit)
	limit = limit or 10
	q = trim(q or ""):lower()
	local out = {}
	if #q < 2 then return out end
	local D = (SV.IconPicker and SV.IconPicker.Data()) or ns.StudioData
	local blob = D and ((kind == "quest" and D.quests) or (kind == "npc" and D.npcs))
	local words = {}
	for wd in q:gmatch("%S+") do words[#words + 1] = wd end
	local function hit(name)
		local low = name:lower()
		for _, wd in ipairs(words) do if not low:find(wd, 1, true) then return false end end
		return true
	end
	local seen = {}
	if kind == "map" then
		for _, m in ipairs(S().MapList()) do
			if hit(m.name) then
				out[#out + 1] = { id = m.id, name = m.name }
				if #out >= limit then break end
			end
		end
		return out
	end
	if type(blob) == "string" then
		for id, name in ("\n" .. blob):gmatch("\n(%d+)\t([^\t\n]*)") do
			if name ~= "" and hit(name) then
				seen[id] = true
				out[#out + 1] = { id = tonumber(id), name = name }
				if #out >= limit then return out end
			end
		end
	end
	local C = ns.Codex
	if C and type(C.Each) == "function" then
		pcall(C.Each, kind, function(id, name)
			if type(name) == "string" and not seen[tostring(id)] and hit(name) then
				out[#out + 1] = { id = tonumber(id), name = name }
				if #out >= limit then return false end
			end
		end)
	end
	return out
end

local SEARCH = { quest = true, npc = true, item = true, object = true, map = true }
local function suggest(f, kind, pick)
	local text = f.E:GetText()
	if not SEARCH[kind] or text == "" or tonumber(text) then return end
	local tok = (V.psTok or 0) + 1
	V.psTok = tok
	ns.After(0.25, function()
		if V.psTok ~= tok or not f.psFocus then return end
		local list = V.Search(kind, f.E:GetText(), 10)
		local items = {}
		for _, r in ipairs(list) do
			items[#items + 1] = { text = format("%s  |cff9d9d9d%d|r", r.name, r.id), onClick = function() pick(f, r) end }
		end
		if #items == 0 then items[1] = { text = L["Nothing found: type the id instead."], disabled = true } end
		f.psList = list
		SV.Menu(f.Box, items)
	end)
end

---------------------------------------------------------------------------
-- Rows: one per line of a step (goal, tip, note, comment, other line)
---------------------------------------------------------------------------

local VERB_GROUPS = {
	{ L["Quests"], { "accept", "turnin", "complete", "abandon" } },
	{ L["Fight and items"], { "kill", "collect", "use", "destroy", "buy" } },
	{ L["NPCs and objects"], { "talk", "interact", "vendor", "train" } },
	{ L["Travel"], { "goto", "explore", "getfp", "fly", "sethome", "hearth", "enter", "die" } },
	{ L["Progress"], { "level", "skill", "learn", "cast", "craft", "rep", "achieve", "money", "wait", "task" } },
}
V.VERB_GROUPS = VERB_GROUPS
local VERB_LABEL = {
	accept = L["Accept quest"], turnin = L["Turn in quest"], complete = L["Complete quest"], abandon = L["Abandon quest"],
	kill = L["Kill"], collect = L["Collect item"], use = L["Use item"], destroy = L["Destroy item"], buy = L["Buy item"],
	talk = L["Talk to NPC"], interact = L["Click object"], vendor = L["Vendor"], train = L["Train"],
	["goto"] = L["Go to"], explore = L["Explore"], getfp = L["Get flight path"], fly = L["Fly to"], sethome = L["Set hearth"],
	hearth = L["Hearth"], enter = L["Enter"], die = L["Die and run back"],
	level = L["Reach level"], skill = L["Skill level"], learn = L["Learn spell"], cast = L["Cast spell"], craft = L["Craft"],
	rep = L["Reputation"], achieve = L["Achievement"], money = L["Have money"], wait = L["Wait"], task = L["Task"],
}
V.VERB_LABEL = VERB_LABEL
local MAIN_LABEL = {
	quest = { L["Quest (id or name)"], L["type a name to search, or the id"] },
	npc = { L["NPC (id or name)"], L["type a name to search, or the id"] },
	item = { L["Item (id or name)"], L["type a name to search, or the id"] },
	object = { L["Object (id or name)"], L["type a name to search, or the id"] },
	coord = { L["Place x,y (needed)"], L["e.g. 47.6,35.1"] },
	train = { L["Trainer id, class, or profession"], L["e.g. class, 1234 or Mining"] },
	spell = { L["Spell id"], L["e.g. 2580"] },
	achievement = { L["Achievement id"], L["e.g. 6"] },
	level = { L["Level"], L["e.g. 12 or 12.5"] },
	money = { L["Amount"], L["e.g. 1g50s, 7s or 25c"] },
	seconds = { L["Seconds"], L["1 to 3600"] },
	text = { L["What to do"], L["e.g. Equip the new sword"] },
	skill = { L["Skill and level"], L["e.g. Mining 75"] },
	rep = { L["Faction and standing"], L["e.g. \"Stormwind\" Friendly"] },
}
local verbList
local function verbChoices()
	if verbList then return verbList end
	verbList = {}
	for _, gp in ipairs(VERB_GROUPS) do
		for _, v in ipairs(gp[2]) do
			if G().VERBS[v] then verbList[#verbList + 1] = { value = v, text = VERB_LABEL[v] or v } end
		end
	end
	return verbList
end

local function guideIds(want)
	local out, seen = {}, {}
	local function add(id, kind)
		id = tonumber(id)
		if not id or seen[id] then return end
		seen[id] = true
		local nm = S().NameOf(kind, id)
		out[#out + 1] = { value = tostring(id), text = nm and format("%s  |cff9d9d9d%d|r", nm, id) or tostring(id) }
	end
	for _, st in ipairs((V.doc and V.doc.steps) or {}) do
		for _, e in ipairs(st.body) do
			if e.kind == "goal" and not e.pending then
				if want == "quest" and G().QUEST_VERBS[e.verb] then add(VM.Get(e, "main"), "quest")
				elseif want == "npc" then
					if MAIN[e.verb] == "npc" then add(VM.Get(e, "main"), "npc") end
					add(VM.Get(e, "npc"), "npc")
				end
			end
		end
	end
	return out
end
V.GuideIds = guideIds

local function guideMaps()
	local out, seen = {}, {}
	local function add(id, why)
		id = tonumber(id)
		if not id or seen[id] then return end
		seen[id] = true
		local nm = ns.Compat and ns.Compat.GetMapName and ns.Compat.GetMapName(id)
		out[#out + 1] = { value = tostring(id), text = format("%s  |cff9d9d9d%d%s|r", nm or L["map"], id, why and ("  " .. why) or "") }
	end
	local z = V.doc and VM.Head(V.doc, "zone")
	if z and z.value then
		local id = tonumber(z.value:match("^map%s+(%d+)$")) or (S().ZoneByName and S().ZoneByName(z.value))
		add(id, L["(the guide's zone)"])
	end
	for _, st in ipairs((V.doc and V.doc.steps) or {}) do
		for _, e in ipairs(st.body) do
			if e.kind == "goal" and not e.pending then add(VM.Get(e, "map")) end
		end
	end
	return out
end
V.GuideMaps = guideMaps

local function shown(parent, label)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(LABEL_H + BOX_H)
	f.Label = W.Text(f, "small", "textDim")
	f.Label:SetPoint("TOPLEFT", f, "TOPLEFT", 1, 0)
	f.Label:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, 0)
	f.Label:SetText(label)
	f.V = W.Text(f, "body", "textMuted")
	f.V:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 0)
	f.V:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 0)
	f.V:SetHeight(BOX_H)
	f.V:SetJustifyH("LEFT")
	f:EnableMouse(true)
	f:SetScript("OnEnter", function(self) if f.psFull then W.Tooltip(self, "ANCHOR_TOP", label, { { f.psFull, 1, 1, 1 } }) end end)
	f:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	return f
end

local GOAL_TOP = 26

local function rowFrame(parent)
	local r = CreateFrame("Button", nil, parent)
	r:RegisterForClicks("LeftButtonUp")
	r.Bg = r:CreateTexture(nil, "BACKGROUND")
	r.Bg:SetAllPoints(r)
	r.Bg:SetTexture(Theme.Media("white"))
	W.Painter(r.Bg, function(t) local cr, cg, cb, ca = Theme.Wash("hover"); t:SetVertexColor(cr, cg, cb, (ca or 1) * 0.55) end)
	r.Hi = r:CreateTexture(nil, "BACKGROUND", nil, 1)
	r.Hi:SetAllPoints(r)
	r.Hi:SetTexture(Theme.Media("white"))
	W.Painter(r.Hi, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	r.Hi:Hide()
	r.Rule = W.Divider(r)
	r.Rule:SetPoint("TOPLEFT", r, "TOPLEFT", GOAL_PAD, -GOAL_TOP)
	r.Rule:SetPoint("TOPRIGHT", r, "TOPRIGHT", -GOAL_PAD, -GOAL_TOP)
	r:SetScript("OnClick", function(self) V.Select(self.psStep, self.psRow) end)
	local function commitField(k)
		return function(f, value)
			local si, ri = r.psStep, r.psRow
			local e = VM.Entry(V.doc, si, ri)
			if not e then return end
			V.sel.step, V.sel.row = si, ri
			if e.pending then
				VM.Set(e, k, value)
				return V.TryPending(si, ri)
			end
			V.Commit(function(d) VM.Set(VM.Entry(d, si, ri), k, value) end)
		end
	end
	r.psCommitField = commitField
	local function searchBox(f, k, kindOf)
		f.psCommit = function(box, value)
			local kind = kindOf()
			local idPart = value:match("^(%d+)")
			if SEARCH[kind] and value ~= "" and not idPart and not (k == "main" and r.psVerb == "kill") then
				if box.psList and box.psList[1] then
					value = tostring(box.psList[1].id)
				else
					SV.Status(L["Pick a name from the list, or type the id."], "warning")
					return
				end
			end
			commitField(k)(box, value)
		end
		f.psOnType = function(box)
			suggest(box, kindOf(), function(_, hit)
				box.psSkipLost = true
				box.E:SetText(tostring(hit.id))
				box.E:ClearFocus()
				commitField(k)(box, tostring(hit.id))
			end)
		end
	end
	local function pickInto(k)
		return function(f, value)
			f.psSkipLost = true
			f.E:SetText(tostring(value))
			f.E:ClearFocus()
			commitField(k)(f, tostring(value))
		end
	end
	r.Kind = W.Text(r, "label", "accent")
	r.Kind:SetPoint("TOPLEFT", r, "TOPLEFT", GOAL_PAD, -6)
	r.Verb = dropdown(r, L["Goal type"], function(f, verb)
		local si, ri = r.psStep, r.psRow
		local e = VM.Entry(V.doc, si, ri)
		if not e then return end
		if e.pending then VM.SetVerb(e, verb); return V.TryPending(si, ri) end
		V.Commit(function(d) VM.SetVerb(VM.Entry(d, si, ri), verb) end)
	end)
	r.Main = input(r, "", "")
	searchBox(r.Main, "main", function() return MAIN[r.psVerb] end)
	r.Res = shown(r, L["Name found"])
	r.Shown = input(r, L["Name shown"], L["optional: how the step names it"])
	r.Shown.psCommit = commitField("name")
	r.Coord = input(r, L["Place x,y"], L["e.g. 47.6,35.1"])
	r.Coord.psCommit = commitField("coord")
	r.Map = combo(input(r, L["Map"], L["id, or type a zone name"]), L["Maps in this guide"], guideMaps, pickInto("map"))
	r.Map.psTip = L["The map the place is on: its id, or type a zone name and pick it."]
	searchBox(r.Map, "map", function() return "map" end)
	r.Count = input(r, L["How many"], L["e.g. 5"])
	r.Count.psCommit = commitField("count")
	r.Quest = combo(input(r, L["For quest objective"], L["quest id.objective, e.g. 783.1"]), L["Quests in this guide"], function() return guideIds("quest") end, pickInto("quest"))
	r.Quest.psTip = L["The quest objective this goal does: quest id, a dot, the objective's number (783.1)."]
	searchBox(r.Quest, "quest", function() return "quest" end)
	r.Npc = combo(input(r, L["From NPC"], L["id, or type a name"]), L["NPCs in this guide"], function() return guideIds("npc") end, pickInto("npc"))
	r.Npc.psTip = L["Who gives it, takes it in or sells it (npc id)."]
	searchBox(r.Npc, "npc", function() return "npc" end)
	r.Opt = check(r, L["Optional"], function(f, on) commitField("optional")(f, on) end)
	r.Opt.psTip = L["The player may skip it: the step does not wait for it."]
	r.Note = input(r, L["Goal note (-- note)"], L["a tip under the goal; BB codes and [icon=...] work"])
	r.Note.psCommit = commitField("note")
	r.More = input(r, L["Other options, as written"], L["e.g. direct, group 3, xp 450"])
	r.More.psTip = L["Modifiers the form has no box for, written as the guide format writes them."]
	r.More.psCommit = commitField("more")
	r.Text = input(r, "", "")
	r.Text.psCommit = function(f, value)
		local si, ri = r.psStep, r.psRow
		V.sel.step, V.sel.row = si, ri
		V.Commit(function(d)
			local list = si == 0 and d.head or d.steps[si].body
			local e = list[ri]
			if e.kind == "head" then e.value = value else e.text = value end
			e.dirty = true
			if e.kind ~= "raw" and trim(value) == "" then tremove(list, ri) end
		end)
	end
	r.Icon = small(r, "star", L["Icon: put a game icon (and its tooltip) in this text"], function() V.PickIcon(r) end)
	r.Up = small(r, "chevron-up", L["Move up"], function() V.MoveRow(r.psStep, r.psRow, -1) end)
	r.Down = small(r, "chevron-down", L["Move down"], function() V.MoveRow(r.psStep, r.psRow, 1) end)
	r.Del = small(r, "close", L["Remove"], function() V.RemoveRow(r.psStep, r.psRow) end)
	r.Del:SetPoint("TOPRIGHT", r, "TOPRIGHT", -GOAL_PAD + 4, -2)
	r.Down:SetPoint("RIGHT", r.Del, "LEFT", -4, 0)
	r.Up:SetPoint("RIGHT", r.Down, "LEFT", -4, 0)
	r.Icon:SetPoint("RIGHT", r.Up, "LEFT", -10, 0)
	r.Kind:SetPoint("RIGHT", r.Icon, "LEFT", -10, 0)
	r.Kind:SetJustifyH("LEFT")
	return r
end

local GOAL_BOXES = { "Verb", "Main", "Res", "Shown", "Coord", "Map", "Count", "Quest", "Npc", "Opt", "Note", "More" }
local GOAL_ITEMS = {
	{ "Verb", 150, true, true }, { "Main", 170, true }, { "Res", 150, true },
	{ "Shown", 170, true, true }, { "Coord", 120, true }, { "Map", 160, true },
	{ "Count", 90, true, true }, { "Quest", 170, true }, { "Npc", 160, true },
	{ "Opt", 110, false, true }, { "Note", 240, true },
	{ "More", 240, true, true },
}
local NAMED = { quest = true, npc = true, item = true, object = true, spell = true }

local function goalItems(e)
	local mk = MAIN[e.verb]
	local out = {}
	for _, it in ipairs(GOAL_ITEMS) do
		local k = it[1]
		local skip = (k == "Main" and not mk) or (k == "Res" and not (e.pending or NAMED[mk])) or (k == "Coord" and mk == "coord")
		if not skip then out[#out + 1] = it end
	end
	return out
end

local function goalFlow(e, width)
	local items = goalItems(e)
	local out, line, lines = {}, 0, 0
	local group = {}
	local function flush()
		if #group == 0 then return end
		local placed, n = V.Flow(group, width, 0, 12, 3)
		for k, p in pairs(placed) do out[k] = { p[1], p[2] + lines, p[3] } end
		lines = lines + n
		group = {}
	end
	for _, it in ipairs(items) do
		if it[4] then flush() end
		group[#group + 1] = it
	end
	flush()
	line = lines
	return out, line
end
V.GoalFlow = goalFlow

local function innerW(width) return width - 2 * GOAL_PAD end

local function rowHeight(e, width)
	if e.kind == "blank" then return 0 end
	local n = 1
	if e.kind == "goal" then
		local _, lines = goalFlow(e, innerW(width or V.RowWidth()))
		n = lines
	end
	return GOAL_TOP + GOAL_PAD + n * FIELD_H - ROW_GAP + GOAL_PAD
end
V.RowHeight = rowHeight

local KIND_LABEL = { tip = L["Tip"], note = L["Note row"], comment = L["Author comment"] }
local LIST_LABEL = { pro = L["A good point (Guides list)"], con = L["A catch (Guides list)"],
	reward = L["reward item <ids> | reward spell <id> | reward text <words>"] }

local function place(r, f, x, y, w, rects, name)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", r, "TOPLEFT", x, y)
	f:SetWidth(w)
	rects[#rects + 1] = { name .. ".label", x, y, w, LABEL_H }
	rects[#rects + 1] = { name .. ".box", x, y - LABEL_H, w, BOX_H }
end

local function paintRow(r, e, si, ri, width, ro)
	r.psStep, r.psRow = si, ri
	r:SetWidth(width)
	r:SetHeight(rowHeight(e, width))
	r.Hi:SetShown(V.sel.step == si and V.sel.row == ri)
	for _, k in ipairs(GOAL_BOXES) do r[k]:Hide() end
	r.Text:Hide()
	local rects = {}
	r.psRects = rects
	local pend = e.pending
	setBtn(r.Up, not ro and not pend and si ~= 0, ro and RO_WHY or L["Fill it in first."])
	setBtn(r.Down, not ro and not pend and si ~= 0, ro and RO_WHY or L["Fill it in first."])
	if si == 0 then r.Up:Hide(); r.Down:Hide() end
	setBtn(r.Del, not ro, RO_WHY)
	local bw = 22 * 3 + 4 * 2 + 10 + 22 + GOAL_PAD - 4
	rects[#rects + 1] = { "kind", GOAL_PAD, -6, max(40, width - GOAL_PAD - bw - 10), 16 }
	rects[#rects + 1] = { "buttons", width - bw, -2, bw - GOAL_PAD + 4, 22 }
	local y0 = -(GOAL_TOP + GOAL_PAD)
	if e.kind == "goal" then
		r.psVerb = e.verb
		local mk = MAIN[e.verb]
		r.Kind:SetText(pend and col("warning", L["New goal: fill it in"]) or L["Goal"])
		setDrop(r.Verb, verbChoices(), e.verb, not ro, RO_WHY)
		local ml = mk and MAIN_LABEL[mk]
		r.Main.Label:SetText(ml and ml[1] or L["(no id)"])
		r.Main.Hint:SetText(ml and ml[2] or "")
		local function opt(box, k)
			local ok, why = VM.Allowed(e, k)
			setInput(box, VM.Get(e, k), ok and not ro, ro and RO_WHY or why)
		end
		if mk then opt(r.Main, "main") end
		opt(r.Shown, "name")
		if G().PLACE_VERBS[e.verb] then
			r.Shown.Label:SetText(L["Place name (needed)"])
			r.Shown.Hint:SetText(L["e.g. Goldshire"])
		else
			r.Shown.Label:SetText(L["Name shown"])
			r.Shown.Hint:SetText(L["optional: how the step names it"])
		end
		if mk ~= "coord" then opt(r.Coord, "coord") end
		opt(r.Map, "map")
		opt(r.Count, "count")
		opt(r.Quest, "quest")
		opt(r.Npc, "npc")
		setCheck(r.Opt, VM.Get(e, "optional"), not ro, RO_WHY)
		setInput(r.Note, VM.Get(e, "note"), not ro, RO_WHY)
		setInput(r.More, VM.Get(e, "more"), not ro, RO_WHY)
		local id = tonumber(VM.Get(e, "main"))
		local nm = id and NAMED[mk] and S().NameOf(mk, id)
		fsize(r.Res.Label, FS_LABEL)
		fsize(r.Res.V, FS_TEXT)
		r.Res:SetHeight(LABEL_H + BOX_H)
		r.Res.V:SetHeight(BOX_H)
		if pend then r.Res.V:SetText(col("warning", L["fill in the boxes"])); r.Res.psFull = nil
		elseif nm then r.Res.V:SetText(nm); r.Res.psFull = nm
		else r.Res.V:SetText(id and L["(not in the data)"] or "-"); r.Res.psFull = nil end
		r.Res:Show()
		local placed = goalFlow(e, innerW(width))
		for _, k in ipairs(GOAL_BOXES) do
			local p = placed[k]
			if p then place(r, r[k], GOAL_PAD + p[1], y0 - (p[2] - 1) * FIELD_H, p[3], rects, k) else r[k]:Hide() end
		end
		setBtn(r.Icon, not ro and not pend, ro and RO_WHY or L["Fill it in first."])
	else
		r.psVerb = nil
		r.Kind:SetText(KIND_LABEL[e.kind] or (e.kind == "head" and (L[e.kw] or e.kw)) or (e.kw or L["Line"]))
		local value, hint, label
		if e.kind == "tip" then value, hint, label = e.text, L["shown with the step: where to go, what to watch for"], L["Step tip"]
		elseif e.kind == "note" then value, hint, label = e.text, L["a line the player reads, as its own row"], L["Note row"]
		elseif e.kind == "comment" then value, hint, label = e.text, L["yours only: never shown in the game"], L["Author comment (#)"]
		elseif e.kind == "head" then value, hint, label = e.value, "", LIST_LABEL[e.kw] or e.kw
		else value, hint, label = (e.text or trim(e.raw)), L["the line as written"], L["A line the form has no boxes for: edit it as text"] end
		r.Text.Label:SetText(label)
		r.Text.Hint:SetText(hint)
		setInput(r.Text, value, not ro, RO_WHY)
		place(r, r.Text, GOAL_PAD, y0, innerW(width), rects, "Text")
		if e.kind == "tip" or e.kind == "note" then setBtn(r.Icon, not ro, RO_WHY) else r.Icon:Hide() end
	end
	fsize(r.Kind, FS_TEXT)
	r:Show()
end
V.PaintRow = paintRow
local STEP_NUM_W, STEP_TITLE_X, SUM_W = 70, 112, 96

---------------------------------------------------------------------------
-- Step cards (pooled; only the cards in view are drawn)
---------------------------------------------------------------------------

local function band(f)
	local t = f:CreateTexture(nil, "BACKGROUND")
	t:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	t:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	t:SetHeight(CARD_HEAD)
	t:SetTexture(Theme.Media("white"))
	W.Painter(t, function(x) x:SetVertexColor(Theme.Wash("hover")) end)
	return t
end

local function chevron(f, onClick)
	local c = CreateFrame("Button", nil, f)
	c:SetSize(18, 18)
	c:SetPoint("TOPLEFT", f, "TOPLEFT", CARD_PAD - 4, -11)
	c.T = c:CreateTexture(nil, "ARTWORK")
	c.T:SetAllPoints(c)
	W.Color(c.T, "textDim")
	c:SetScript("OnClick", onClick)
	return c
end

local function cardFrame()
	local c = tremove(V.free)
	if c then return c end
	c = CreateFrame("Button", nil, V.scroll.Child)
	c:RegisterForClicks("LeftButtonUp")
	Theme.Skin(c, "panel")
	c.Band = band(c)
	c.Edge = c:CreateTexture(nil, "BORDER")
	c.Edge:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.Edge:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
	c.Edge:SetWidth(3)
	c.Edge:SetTexture(Theme.Media("white"))
	W.Painter(c.Edge, function(t) t:SetVertexColor(Theme.Accent()) end)
	c:SetScript("OnClick", function(self) V.Select(self.psStep, nil) end)
	c.Chev = chevron(c, function() V.Fold(c.psStep) end)
	c.Num = W.Text(c, "label", "accent")
	c.Num:SetPoint("LEFT", c.Chev, "RIGHT", 6, 0)
	c.Num:SetWidth(STEP_NUM_W)
	c.Up = small(c, "chevron-up", L["Move up"], function() V.MoveStep(c.psStep, -1) end)
	c.Down = small(c, "chevron-down", L["Move down"], function() V.MoveStep(c.psStep, 1) end)
	c.Del = small(c, "close", L["Remove"], function() V.RemoveStep(c.psStep) end)
	c.Up.psTipLines, c.Down.psTipLines, c.Del.psTipLines = nil, nil, nil
	c.Del:SetPoint("TOPRIGHT", c, "TOPRIGHT", -CARD_PAD + 4, -9)
	c.Down:SetPoint("RIGHT", c.Del, "LEFT", -4, 0)
	c.Up:SetPoint("RIGHT", c.Down, "LEFT", -4, 0)
	c.Title = input(c, "", L["Step title: what this step is about (BB codes work)"])
	c.Title.psNoLabel = true
	c.Title:SetHeight(BOX_H)
	c.Title:ClearAllPoints()
	c.Title:SetPoint("TOPLEFT", c, "TOPLEFT", STEP_TITLE_X, -8)
	c.Title.psCommit = function(f, value)
		local si = c.psStep
		local st = V.doc.steps[si]
		if not st then return end
		V.sel.step, V.sel.row = si, nil
		if st.pending then st.line.title = oneLine(value); return end
		V.Commit(function(d) local l = d.steps[si].line; l.title, l.dirty = oneLine(value), true end)
	end
	c.Sum = W.Text(c, "small", "textMuted")
	c.Sum:SetPoint("RIGHT", c.Up, "LEFT", -12, 0)
	c.Sum:SetWidth(SUM_W)
	c.Sum:SetJustifyH("RIGHT")
	c.rows = {}
	c.AddGoal = W.Link(c, L["+ Add goal"], function(self) V.GoalMenu(self, c.psStep) end)
	c.AddTip = W.Link(c, L["+ Add tip"], function() V.Select(c.psStep, nil, true); V.AddText(c.psStep, "tip") end)
	c.AddNote = W.Link(c, L["+ Add note"], function() V.Select(c.psStep, nil, true); V.AddText(c.psStep, "note") end)
	c.AddCmt = W.Link(c, L["+ Add comment"], function() V.Select(c.psStep, nil, true); V.AddText(c.psStep, "comment") end)
	return c
end

local function cardHeight(st)
	if st.collapsed then return CARD_HEAD + 4 end
	local w = V.RowWidth()
	local h = CARD_HEAD + 6 + CARD_FOOT
	for _, e in ipairs(st.body) do
		local rh = rowHeight(e, w)
		if rh > 0 then h = h + rh + GOAL_GAP end
	end
	return h
end
V.CardHeight = cardHeight

local function stepSummary(st)
	local goals, tips = 0, 0
	for _, e in ipairs(st.body) do
		if e.kind == "goal" or e.kind == "note" then goals = goals + 1 elseif e.kind == "tip" then tips = tips + 1 end
	end
	return format(L["%d goals, %d tips"], goals, tips)
end

local function footLinks(f, links, y, shown, ro)
	local x = CARD_PAD
	for _, lk in ipairs(links) do
		lk:SetShown(shown and true or false)
		lk:ClearAllPoints()
		lk:SetPoint("TOPLEFT", f, "TOPLEFT", x, y - 12)
		x = x + max(60, lk:GetWidth() or 80) + 20
		lk:SetAlpha(ro and 0.45 or 1)
		if ro then lk:Disable() else lk:Enable() end
	end
end

local function paintCard(c, st, si, width, ro)
	c.psStep = si
	c:SetWidth(width)
	c:SetHeight(cardHeight(st))
	c.Edge:SetShown(V.sel.step == si)
	c.Chev.T:SetTexture(Theme.Media(st.collapsed and "chevron-right" or "chevron-down"))
	c.Num:SetText(st.pending and col("warning", L["NEW STEP"]) or format(L["STEP %d"], si))
	setInput(c.Title, st.line.title or "", not ro, RO_WHY)
	local narrow = width < 560
	c.Sum:SetShown(not narrow)
	c.Title:SetPoint("RIGHT", c, "RIGHT", -(CARD_PAD + 86 + (narrow and 10 or SUM_W + 22)), 0)
	c.psRects = {
		{ "num", CARD_PAD + 20, -10, STEP_NUM_W, 20 },
		{ "title", STEP_TITLE_X, -8, width - STEP_TITLE_X - (CARD_PAD + 86 + (narrow and 10 or SUM_W + 22)), BOX_H },
		{ "buttons", width - CARD_PAD + 4 - 74, -9, 74, 22 },
	}
	if not narrow then c.psRects[#c.psRects + 1] = { "sum", width - CARD_PAD + 4 - 74 - 12 - SUM_W, -10, SUM_W, 20 } end
	setBtn(c.Up, not ro and si > 1 and not st.pending, ro and RO_WHY or L["It is the first step."])
	setBtn(c.Down, not ro and si < #V.doc.steps and not st.pending, ro and RO_WHY or L["It is the last step."])
	setBtn(c.Del, not ro, RO_WHY)
	c.Sum:SetText(stepSummary(st))
	local y = -CARD_HEAD - 6
	local n = 0
	local rw = width - 2 * CARD_PAD
	if not st.collapsed then
		for ri, e in ipairs(st.body) do
			local h = rowHeight(e, rw)
			if h > 0 then
				n = n + 1
				local r = c.rows[n]
				if not r then r = rowFrame(c); c.rows[n] = r end
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", c, "TOPLEFT", CARD_PAD, y)
				paintRow(r, e, si, ri, rw, ro)
				r.psY = y
				y = y - h - GOAL_GAP
			end
		end
	end
	for i = n + 1, #c.rows do c.rows[i]:Hide() end
	footLinks(c, { c.AddGoal, c.AddTip, c.AddNote, c.AddCmt }, y, not st.collapsed, ro)
	c:Show()
end

---------------------------------------------------------------------------
-- The Guide info card (the header lines)
---------------------------------------------------------------------------

local FACTIONS_C = { { value = "", text = L["Both factions"] }, { value = "Alliance", text = L["Alliance"] }, { value = "Horde", text = L["Horde"] } }
local COORDS_C = { { value = "", text = L["(not set: era)"] }, { value = "era", text = L["era"] }, { value = "live", text = L["live"] } }
local catList
local function categoryChoices()
	if catList then return catList end
	local seen = {}
	for _, v in pairs(G().CATEGORIES) do seen[#seen + 1] = v end
	table.sort(seen)
	catList = { { value = "", text = L["(none)"] } }
	for _, v in ipairs(seen) do catList[#catList + 1] = { value = v, text = L[v] } end
	return catList
end

V.HEAD_FIELDS = {
	{ "guide", L["Guide id (needed)"], L["yourname/guide-name"] },
	{ "title", L["Title (needed)"], L["Elwynn Forest 1-6"] },
	{ "author", L["Author"], L["your name"] },
	{ "levels_min", L["Levels from (needed)"], "1" },
	{ "levels_max", L["Levels to"], "6" },
	{ "version", L["Version"], "1" },
	{ "faction", L["Faction"], nil, "drop" },
	{ "category", L["Category"], nil, "drop" },
	{ "coords", L["Coordinates"], nil, "drop" },
	{ "zone", L["Zone (needed)"], L["Elwynn Forest, or map 1429"] },
	{ "race", L["Only these races"], L["Human Dwarf"] },
	{ "class", L["Only these classes"], L["Warrior Paladin"] },
	{ "folder", L["Folder in the Guides list"], L["My guides"] },
	{ "keywords", L["Search words"], L["kobolds, Goldshire"] },
	{ "collects", L["Collects (item ids)"], "2449,2450" },
	{ "next", L["Next guide id"], L["yourname/next-guide"] },
	{ "pitch", L["Pitch (the Guides list)"], L["one line that sells the guide"], "wide" },
	{ "why", L["Why play it"], L["what the player gets from it"], "wide" },
}

local UNQUOTED = { title = true, author = true, folder = true, why = true, pitch = true }
local function headValue(doc, key)
	if key == "levels_min" or key == "levels_max" then
		local e = VM.Head(doc, "levels")
		local v = e and e.value or ""
		local a, b = v:match("^(%d+)%s*%-%s*(%d+)$")
		if not a then a = v:match("^(%d+)$"); b = a end
		return (key == "levels_min" and a or b) or ""
	end
	local e = VM.Head(doc, key)
	if not e then return "" end
	if UNQUOTED[key] then return G().unquote(e.value) end
	return e.value
end
V.HeadValue = headValue

function V.SetHeadField(key, value)
	value = oneLine(value)
	V.sel.step, V.sel.row = 0, nil
	return V.Commit(function(d)
		if key == "levels_min" or key == "levels_max" then
			local a, b = headValue(d, "levels_min"), headValue(d, "levels_max")
			if key == "levels_min" then a = value else b = value end
			if a == "" and b == "" then return VM.SetHead(d, "levels", "") end
			if a == "" then a = b elseif b == "" then b = a end
			VM.SetHead(d, "levels", a .. "-" .. b)
		else
			VM.SetHead(d, key, value)
		end
	end)
end

local function headRowShown(e)
	if e.kind == "comment" or e.kind == "raw" then return true end
	if e.kind ~= "head" then return false end
	if VM.LISTS[e.kw] then return true end
	return VM.Head(V.doc, e.kw) ~= e
end

local HEAD_COL_MIN, HEAD_COL_GAP = 240, 16
local function headCols(width)
	return max(1, min(3, floor((width - 2 * CARD_PAD + HEAD_COL_GAP) / (HEAD_COL_MIN + HEAD_COL_GAP))))
end
V.HeadCols = headCols
local function headHeight(width)
	if not V.headOpen then return CARD_HEAD + 4 end
	width = width or V.CardWidth()
	local cols = headCols(width)
	local n, wide = 0, 0
	for _, fd in ipairs(V.HEAD_FIELDS) do if fd[4] == "wide" then wide = wide + 1 else n = n + 1 end end
	local h = CARD_HEAD + 8 + math.ceil(n / cols) * FIELD_H + wide * FIELD_H
	local rw = width - 2 * CARD_PAD
	for _, e in ipairs(V.doc.head) do if headRowShown(e) then h = h + rowHeight(e, rw) + GOAL_GAP end end
	return h + CARD_FOOT
end

local function buildHead()
	local h = CreateFrame("Button", nil, V.scroll.Child)
	V.head = h
	Theme.Skin(h, "panel")
	h.Band = band(h)
	h:SetScript("OnClick", function() V.Select(0, nil) end)
	h.Chev = chevron(h, function() V.headOpen = not V.headOpen; V.SaveView(); V.Render() end)
	h.Name = W.Text(h, "label", "accent")
	h.Name:SetPoint("LEFT", h.Chev, "RIGHT", 6, 0)
	h.Name:SetText(L["GUIDE INFO"])
	h.Sub = W.Text(h, "small", "textMuted")
	h.Sub:SetPoint("LEFT", h.Name, "RIGHT", 12, 0)
	h.Sub:SetPoint("RIGHT", h, "RIGHT", -CARD_PAD, 0)
	h.Sub:SetText(L["the header lines: what the Guides list shows and who the guide is for"])
	h.fields = {}
	for _, fd in ipairs(V.HEAD_FIELDS) do
		local key = fd[1]
		local f
		if fd[4] == "drop" then
			f = dropdown(h, fd[2], function(_, value) V.SetHeadField(key, value) end)
		else
			f = input(h, fd[2], fd[3])
			f.psCommit = function(_, value) V.SetHeadField(key, value) end
		end
		f.psKey, f.psWide = key, fd[4] == "wide"
		h.fields[#h.fields + 1] = f
	end
	h.rows = {}
	h.AddPro = W.Link(h, L["+ Add pro"], function() V.AddHeadList("pro") end)
	h.AddCon = W.Link(h, L["+ Add con"], function() V.AddHeadList("con") end)
	h.AddReward = W.Link(h, L["+ Add reward"], function() V.AddHeadList("reward") end)
	return h
end

local function paintHead(width, ro)
	local h = V.head or buildHead()
	h:SetWidth(width)
	h:SetHeight(headHeight(width))
	h.Chev.T:SetTexture(Theme.Media(V.headOpen and "chevron-down" or "chevron-right"))
	local y = -CARD_HEAD - 8
	local cols = headCols(width)
	local inner = width - 2 * CARD_PAD
	local colW = floor((inner - (cols - 1) * HEAD_COL_GAP) / cols)
	local c = 0
	local rects = {}
	h.psRects = rects
	for _, f in ipairs(h.fields) do
		if not V.headOpen then
			f:Hide()
		else
			local key = f.psKey
			if f.B then
				local choices = (key == "faction" and FACTIONS_C) or (key == "coords" and COORDS_C) or categoryChoices()
				setDrop(f, choices, headValue(V.doc, key), not ro, RO_WHY)
			else
				setInput(f, headValue(V.doc, key), not ro, RO_WHY)
			end
			f:ClearAllPoints()
			local fx, fw
			if f.psWide then
				if c > 0 then y = y - FIELD_H; c = 0 end
				fx, fw = CARD_PAD, inner
			else
				fx, fw = CARD_PAD + c * (colW + HEAD_COL_GAP), colW
			end
			f:SetPoint("TOPLEFT", h, "TOPLEFT", fx, y)
			f:SetWidth(fw)
			rects[#rects + 1] = { f.psKey .. ".label", fx, y, fw, LABEL_H }
			rects[#rects + 1] = { f.psKey .. ".box", fx, y - LABEL_H, fw, BOX_H }
			if f.psWide then y = y - FIELD_H
			else
				c = c + 1
				if c >= cols then c = 0; y = y - FIELD_H end
			end
		end
	end
	if c > 0 then y = y - FIELD_H end
	y = y - 4
	local n = 0
	if V.headOpen then
		for ri, e in ipairs(V.doc.head) do
			if headRowShown(e) then
				n = n + 1
				local r = h.rows[n]
				if not r then r = rowFrame(h); h.rows[n] = r end
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", h, "TOPLEFT", CARD_PAD, y)
				paintRow(r, e, 0, ri, inner, ro)
				r.psY = y
				y = y - rowHeight(e, inner) - GOAL_GAP
			end
		end
	end
	for i = n + 1, #h.rows do h.rows[i]:Hide() end
	footLinks(h, { h.AddPro, h.AddCon, h.AddReward }, y, V.headOpen, ro)
	h:Show()
	return h
end

function V.Build(center)
	if V.frame then return end
	local f = CreateFrame("Frame", nil, center)
	V.frame = f
	f:Hide()
	V.scroll = W.Scroll(f)
	V.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	V.scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 0)
	V.scroll:HookScript("OnVerticalScroll", function() V.Place() end)
	V.scroll:HookScript("OnSizeChanged", function() V.Render() end)
	V.Empty = W.Text(f, "body", "textDim")
	V.Empty:SetPoint("BOTTOM", f, "BOTTOM", 0, 30)
end

function V.Layout(center, top, bottom)
	V.Build(center)
	local on = V.On()
	V.frame:ClearAllPoints()
	V.frame:SetPoint("TOPLEFT", center, "TOPLEFT", 0, -top - 2)
	V.frame:SetPoint("BOTTOMRIGHT", center, "BOTTOMRIGHT", -2, bottom)
	V.frame:SetShown(on)
	local win = SV.Win()
	if win and win.Scroll then win.Scroll:SetShown(not on) end
	if on then V.Render() end
end

local function positions()
	local pos, y = {}, HEAD_PAD
	pos[0] = y
	y = y + headHeight() + CARD_GAP
	for i, st in ipairs(V.doc.steps) do
		pos[i] = y
		y = y + cardHeight(st) + CARD_GAP
	end
	return pos, y + 40
end

function V.Render()
	if not (V.frame and V.frame:IsShown()) then return end
	V.Load()
	if not V.doc then return end
	V.Metrics()
	local total
	V.pos, total = positions()
	W.SetScrollContent(V.scroll, total)
	if V.psTop then
		local top = V.psTop
		V.psTop = nil
		W.ScrollTo(V.scroll, top)
	end
	V.Place()
end

function V.Place()
	if not (V.doc and V.pos and V.frame and V.frame:IsShown()) then return end
	local w = V.CardWidth()
	V.scroll.Child:SetWidth(w + 10)
	local ro = readonly()
	local top = V.scroll:GetVerticalScroll() or 0
	local viewH = V.scroll:GetHeight() or 600
	local lo, hi = top - viewH, top + 2 * viewH
	local head = paintHead(w, ro)
	head:ClearAllPoints()
	head:SetPoint("TOPLEFT", V.scroll.Child, "TOPLEFT", 4, -V.pos[0])
	for si, c in pairs(V.used) do
		local st = V.doc.steps[si]
		local y = V.pos[si]
		if not st or not y or y > hi or y + cardHeight(st) < lo then
			c:Hide()
			V.used[si] = nil
			V.free[#V.free + 1] = c
		end
	end
	for si, st in ipairs(V.doc.steps) do
		local y = V.pos[si]
		if y <= hi and y + cardHeight(st) >= lo then
			local c = V.used[si]
			if not c then c = cardFrame(); V.used[si] = c end
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", V.scroll.Child, "TOPLEFT", 4, -y)
			paintCard(c, st, si, w, ro)
		end
	end
	V.Empty:SetShown(#V.doc.steps == 0)
	V.Empty:SetText(L["No steps yet: + Step in the Add panel (right column) starts one."])
end

function V.Paint() if V.frame and V.frame:IsShown() then V.Place() end end

function V.ScrollToCard(si)
	if not (V.scroll and V.frame and V.frame:IsShown()) then return end
	if not V.pos then V.pos = positions() end
	local y = V.pos[si]
	if not y then return end
	local top, viewH = V.scroll:GetVerticalScroll() or 0, V.scroll:GetHeight() or 400
	if y < top or y > top + viewH - 60 then W.ScrollTo(V.scroll, max(0, y - 10)); V.Place() end
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------

function V.Fold(si)
	local st = V.doc and V.doc.steps[si]
	if not st then return end
	st.collapsed = not st.collapsed or nil
	V.SaveView()
	SV.Remember()
	V.Render()
end

function V.FoldAll(on)
	if not V.doc then return end
	for _, st in ipairs(V.doc.steps) do st.collapsed = on or nil end
	V.SaveView()
	SV.Remember()
	V.Render()
end

function V.MoveStep(si, dir)
	if V.Commit(function(d) VM.MoveStep(d, si, dir) end) then
		local a = V.doc.steps[si]
		local b = V.doc.steps[si + dir]
		if a and b then a.collapsed, b.collapsed = b.collapsed, a.collapsed end
		V.Select(si + dir, nil)
		V.Render()
	end
end

function V.RemoveStep(si)
	local st = V.doc and V.doc.steps[si]
	if not st then return end
	if st.pending then
		tremove(V.doc.steps, si)
		V.sel.step, V.sel.row = nil, nil
		return V.Render()
	end
	if V.Commit(function(d) VM.RemoveStep(d, si) end, true) then
		V.sel.step = (#V.doc.steps > 0) and min(si, #V.doc.steps) or nil
		V.sel.row = nil
		V.Render()
		SV.Status(L["Step removed: Edit, Undo brings it back."], "textDim")
	end
end

function V.MoveRow(si, ri, dir)
	if not si or si == 0 or not (V.doc and V.doc.steps[si]) then return end
	local j
	if V.Commit(function(d) j = VM.MoveLine(d.steps[si], ri, dir) end) and j then
		V.Select(si, j)
	end
end

function V.RemoveRow(si, ri)
	local list = (si == 0 and V.doc.head) or (V.doc.steps[si] and V.doc.steps[si].body)
	local e = list and list[ri]
	if not e then return end
	if e.pending then tremove(list, ri); V.sel.row = nil; return V.Render() end
	if V.Commit(function(d) tremove(si == 0 and d.head or d.steps[si].body, ri) end) then
		V.sel.row = nil
		V.Render()
	end
end

local function targetStep()
	local si = V.sel.step
	if V.doc and si and si > 0 and V.doc.steps[si] then return si end
	return nil
end
V.TargetStep = targetStep

function V.AddStep(title)
	if readonly() then return SV.Locked() end
	if not V.doc then return end
	local after = targetStep() or #V.doc.steps
	local st, at = VM.NewStep(V.doc, after, title or L["New step"])
	st.pending, st.line.pending = true, true
	for _, e in ipairs(st.pre) do e.pending = true end
	V.sel.step, V.sel.row = at, nil
	V.Render()
	V.ScrollToCard(at)
	SV.Status(L["New step: + Add goal gives it its first goal; the step is written to the guide with it."], "textDim")
	return at
end

function V.AddGoal(verb, si)
	if readonly() then return SV.Locked() end
	if not V.doc then return end
	si = si or targetStep() or V.AddStep()
	local st = V.doc.steps[si]
	local ri = (V.sel.step == si) and V.sel.row or nil
	local e = { kind = "goal", verb = verb, parts = {}, pending = true }
	local at = VM.AddLine(st, ri, e)
	V.sel.step, V.sel.row = si, at
	if VM.Ready(e) and V.TryPending(si, at) then return at end
	V.Render()
	V.ScrollToCard(si)
	SV.Status(format(L["New %s goal: fill in its needed box (the label says so) and press Enter."], VERB_LABEL[verb] or verb), "textDim")
	return at
end

local TEXT_DEFAULT = { tip = L["Write the step's tip here."], note = L["Write the note here."], comment = L["A note to myself."] }
function V.AddText(si, kind)
	if readonly() then return SV.Locked() end
	si = si or targetStep()
	if not si then return SV.Status(L["Pick a step card first (click it)."], "warning") end
	if V.doc.steps[si].pending then return SV.Status(L["Give the new step its first goal first."], "warning") end
	local ri = (V.sel.step == si) and V.sel.row or nil
	local at
	if V.Commit(function(d) at = VM.AddLine(d.steps[si], ri, { kind = kind, text = TEXT_DEFAULT[kind] }) end, true) then
		V.Select(si, at)
		SV.Status(L["Added: click its box to write it."], "success")
	end
end

function V.AddStepLine(kw, value, si)
	if readonly() then return SV.Locked() end
	si = si or targetStep()
	if not si then return SV.Status(L["Pick a step card first (click it)."], "warning") end
	local line = "  " .. kw .. ((value and oneLine(value) ~= "") and (" " .. oneLine(value)) or "")
	local ok = V.Commit(function(d)
		local e = classify(line, true)
		e.dirty = true
		VM.AddLine(d.steps[si], nil, e)
	end, true)
	if ok then SV.Status(format(L["%s added."], kw), "success") end
	return ok
end

local LIST_DEFAULT = { pro = L["A good point about this guide"], con = L["A catch, honestly"], reward = L["text a reward the guide leads to"] }
function V.AddHeadList(kw, value)
	if readonly() then return SV.Locked() end
	V.sel.step, V.sel.row = 0, nil
	return V.Commit(function(d) VM.AddHead(d, kw, value or LIST_DEFAULT[kw]) end, true)
end

function V.GoalMenu(anchor, si)
	if readonly() then return SV.Locked() end
	local items = {}
	for _, gp in ipairs(VERB_GROUPS) do
		local sub = {}
		for _, v in ipairs(gp[2]) do
			if G().VERBS[v] then sub[#sub + 1] = { text = VERB_LABEL[v] or v, onClick = function() V.Select(si, nil, true); V.AddGoal(v, si) end } end
		end
		items[#items + 1] = { text = gp[1], sub = sub }
	end
	SV.Menu(anchor, items)
end

function V.PickIcon(r)
	if readonly() then return SV.Locked() end
	local box = r.psVerb and r.Note or r.Text
	V.sel.step, V.sel.row = r.psStep, r.psRow
	local IP = SV.IconPicker
	if not IP then return end
	IP.Show(function(code)
		local cur = box.psValue or ""
		box.psCommit(box, (cur ~= "" and (cur .. " ") or "") .. code)
		return true
	end)
end

local function curGoal()
	local si, ri = V.sel.step, V.sel.row
	if not (V.doc and si and si > 0 and ri and V.doc.steps[si]) then return nil end
	local e = V.doc.steps[si].body[ri]
	if e and e.kind == "goal" then return e, si, ri end
	return nil
end

local function rowFor(si, ri)
	local c = V.used[si]
	if not c then return nil end
	for _, r in ipairs(c.rows) do if r:IsShown() and r.psRow == ri then return r end end
end

local function toolbox()
	if V.TOOLS then return V.TOOLS end
	local T = {}
	local function cat(name) T[#T + 1] = { cat = name } end
	local function item(label, tip, can, run, id) T[#T + 1] = { label = label, tip = tip, can = can, run = run, id = id } end
	local function yes() return true end
	local function needStep()
		if not targetStep() then return false, L["Pick a step card first (click it)."] end
		if V.doc.steps[targetStep()].pending then return false, L["Give the new step its first goal first."] end
		return true
	end
	local function ask(title, label, hint, fn) SV.Ask1(title, label, "", fn, hint) end
	cat(L["Guide info"])
	local HEAD_ADD = {
		{ "guide", L["Guide id"], L["yourname/guide-name"] }, { "title", L["Title"] }, { "author", L["Author"] },
		{ "version", L["Version"], L["a number"] }, { "levels", L["Levels"], L["1-6"] }, { "faction", L["Faction"], L["Alliance or Horde"] },
		{ "race", L["Races"], L["Human Dwarf"] }, { "class", L["Classes"], L["Warrior Paladin"] },
		{ "category", L["Category"], L["Leveling, Class, Professions, Reputation, ..."] }, { "zone", L["Zone"], L["Elwynn Forest, or map 1429"] },
		{ "folder", L["Folder"] }, { "keywords", L["Search words"], L["comma separated"] }, { "collects", L["Collects"], L["item ids, like 2449,2450"] },
		{ "coords", L["Coordinates"], L["era or live"] }, { "next", L["Next guide"], L["yourname/next-guide"] },
		{ "pitch", L["Pitch"] }, { "why", L["Why play it"] },
	}
	for _, hd in ipairs(HEAD_ADD) do
		local kw = hd[1]
		item(hd[2], format(L["The guide's %s line."], kw), function()
			if VM.Head(V.doc, kw) then return false, format(L["The guide has its %s line already: change it in Guide info."], kw) end
			return true
		end, function()
			ask(hd[2], hd[2], hd[3], function(v)
				V.sel.step, V.sel.row = 0, nil
				V.Commit(function(d) VM.SetHead(d, kw, v) end)
			end)
		end, "head:" .. kw)
	end
	item(L["Pro"], L["A good point (the Guides list); as many as you like."], yes, function() V.AddHeadList("pro") end, "head:pro")
	item(L["Con"], L["A catch (the Guides list); as many as you like."], yes, function() V.AddHeadList("con") end, "head:con")
	item(L["Reward"], L["reward item <ids>, reward spell <id> or reward text <words>."], yes, function()
		ask(L["Reward"], L["item 2449,2450  /  spell 133  /  text a new mount"], "", function(v) V.AddHeadList("reward", v) end)
	end, "head:reward")
	cat(L["Steps"])
	item(L["Step"], L["A new step card after the picked one."], yes, function() V.AddStep() end, "step")
	local function stepOnce(kw, why)
		return function()
			local ok, w = needStep()
			if not ok then return ok, w end
			if VM.HasLine(V.doc.steps[targetStep()], kw) then return false, why end
			return true
		end
	end
	item(L["Label"], L["A one-word name for the step, for along until and skipto."], stepOnce("label", L["This step has a label already."]),
		function() ask(L["Label"], L["One word: letters, digits, - and _"], "", function(v) V.AddStepLine("label", v) end) end, "step:label")
	item(L["Along"], L["Shows this step with the next one (along), or until a label (along until <label>)."], stepOnce("along", L["This step is along already."]),
		function() ask(L["Along"], L["Empty, or until <label>"], "", function(v) V.AddStepLine("along", v) end) end, "step:along")
	item(L["Only for"], L["Only these races, classes or factions see the step (Warrior,Paladin  !Horde)."], needStep,
		function() ask(L["Only for"], L["Races, classes or factions"], "Warrior,Paladin", function(v) V.AddStepLine("only", v) end) end, "step:only")
	item(L["When"], L["The step shows only when this holds: level<10, onquest 783, has 2449 x3, zone \"Elwynn Forest\" ..."], needStep,
		function() ask(L["When"], L["A condition"], "level<10", function(v) V.AddStepLine("when", v) end) end, "step:when")
	item(L["Skip to"], L["Jump to a label when this holds: skipto <label> when <condition>."], needStep,
		function() ask(L["Skip to"], L["<label> when <condition>"], "town when level>=6", function(v) V.AddStepLine("skipto", v) end) end, "step:skipto")
	for _, gp in ipairs(VERB_GROUPS) do
		cat(L["Goals: "] .. gp[1])
		for _, v in ipairs(gp[2]) do
			if G().VERBS[v] then
				item(VERB_LABEL[v] or v, format(L["A %s goal (%s ...) in the picked step."], VERB_LABEL[v] or v, v), function()
					if #V.doc.steps > 0 and not targetStep() then return false, L["Pick a step card first (click it)."] end
					return true
				end, function() V.AddGoal(v) end, "goal:" .. v)
			end
		end
	end
	cat(L["Text and notes"])
	item(L["Step tip"], L["Shown with the step: where to go, what to watch for."], needStep, function() V.AddText(nil, "tip") end, "text:tip")
	item(L["Note row"], L["A line the player reads, as its own row."], needStep, function() V.AddText(nil, "note") end, "text:note")
	item(L["Author comment"], L["Yours only (# ...), never shown in the game."], needStep, function() V.AddText(nil, "comment") end, "text:comment")
	cat(L["Goal options (the picked goal)"])
	local function goalOpt(k, label, tip, run)
		item(label, tip, function()
			local e = curGoal()
			if not e then return false, L["Pick a goal first (click its row)."] end
			if e.pending then return false, L["Fill in the new goal first."] end
			return VM.Allowed(e, k)
		end, run, "opt:" .. k)
	end
	goalOpt("optional", L["Optional (may skip)"], L["The step does not wait for this goal."], function()
		local e, si, ri = curGoal()
		local on = not VM.Get(e, "optional")
		V.Commit(function(d) VM.Set(VM.Entry(d, si, ri), "optional", on) end)
	end)
	local function focusBox(name)
		return function()
			local _, si, ri = curGoal()
			local r = rowFor(si, ri)
			if r and r[name] then r[name].E:SetFocus() end
		end
	end
	goalOpt("coord", L["Place (x,y)"], L["Where on the map: @47.6,35.1."], focusBox("Coord"))
	goalOpt("map", L["Map id"], L["The place's map, when it is not the zone's."], focusBox("Map"))
	goalOpt("count", L["Count"], L["How many: x5."], focusBox("Count"))
	goalOpt("quest", L["For quest objective"], L["quest 783.1: the objective this goal does."], focusBox("Quest"))
	goalOpt("npc", L["From NPC"], L["npc <id>: who gives it, takes it in or sells it."], focusBox("Npc"))
	goalOpt("name", L["Name shown"], L["\"Name\": how the step names it."], focusBox("Shown"))
	goalOpt("note", L["Goal note"], L["-- note: a tip under the goal."], focusBox("Note"))
	cat(L["Icons and tooltips"])
	local function iconCan()
		local si, ri = V.sel.step, V.sel.row
		local e = V.doc and si and si > 0 and ri and V.doc.steps[si] and V.doc.steps[si].body[ri]
		if not e then return false, L["Pick a tip, note or goal row first."] end
		if not (e.kind == "goal" or e.kind == "tip" or e.kind == "note") then return false, L["Icons go in a tip, a note row or a goal's note."] end
		if e.pending then return false, L["Fill in the new goal first."] end
		return true
	end
	local function iconRun()
		local r = rowFor(V.sel.step, V.sel.row)
		if r then V.PickIcon(r) end
	end
	item(L["Icon..."], L["A game icon in the picked row's text: [icon=...]."], iconCan, iconRun, "icon")
	item(L["Icon with tooltip..."], L["Type its tooltip in the icon window: [icon=...:tooltip]."], iconCan, iconRun, "icon:tip")
	V.TOOLS = T
	return T
end
V.Toolbox = toolbox

function V.Can(it)
	local _, b = active()
	if not b then return false, L["Open or make a guide first (File, New guide)."] end
	if b.readonly then return false, RO_WHY end
	if not V.On() then return false, L["In Visual mode (the toolbar's Visual | Code, or View)."] end
	V.Load()
	if not V.doc then return false, "" end
	return it.can()
end

function V.Tool(id)
	for _, it in ipairs(toolbox()) do if it.id == id then return it end end
end

function V.RenderToolbox(page)
	if not page then return end
	local P = V.tb
	if not P then
		P = { buttons = {}, heads = {} }
		V.tb = P
		P.scroll = W.Scroll(page)
		P.scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -2)
		P.scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -2, 2)
		P.note = W.Text(P.scroll.Child, "small", "textMuted")
		P.note:SetPoint("TOPLEFT", P.scroll.Child, "TOPLEFT", 10, -6)
		P.note:SetJustifyH("LEFT")
		P.note:SetWordWrap(true)
		for i, it in ipairs(toolbox()) do
			if it.cat then
				local h = W.Text(P.scroll.Child, "label", "accent")
				h:SetText(it.cat:upper())
				P.heads[i] = h
			else
				local bt = W.Button(P.scroll.Child, "+ " .. it.label, function()
					local ok, why = V.Can(it)
					if not ok then return SV.Status(why, "warning") end
					it.run()
					V.RenderToolbox(page)
				end, { height = 20, ghost = true })
				bt:HookScript("OnEnter", function(self)
					W.Tooltip(self, "ANCHOR_LEFT", it.label, { it.tip, self.psWhy and col("warning", self.psWhy) or nil })
				end)
				bt:HookScript("OnLeave", function(self) W.HideTooltip(self) end)
				P.buttons[i] = bt
			end
		end
	end
	local w = max(140, (P.scroll:GetWidth() or 260) - 12)
	P.scroll.Child:SetWidth(w + 8)
	P.note:SetWidth(w - 10)
	P.note:SetText(V.On() and L["Adds go into the picked card or row. Greyed out: it cannot go there (hover to see why)."]
		or L["Switch to Visual (the toolbar's Visual | Code) to add with these."])
	local y = -12 - (P.note:GetStringHeight() or 14)
	local colW = floor((w - 16) / 2)
	local c = 0
	for i, it in ipairs(toolbox()) do
		if it.cat then
			if c > 0 then y = y - 22; c = 0 end
			local h = P.heads[i]
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", P.scroll.Child, "TOPLEFT", 10, y - 6)
			y = y - 24
		else
			local bt = P.buttons[i]
			local ok, why = V.Can(it)
			setBtn(bt, ok, why)
			bt:ClearAllPoints()
			bt:SetPoint("TOPLEFT", P.scroll.Child, "TOPLEFT", 8 + c * (colW + 4), y)
			bt:SetWidth(colW)
			c = c + 1
			if c >= 2 then c = 0; y = y - 22 end
		end
	end
	if c > 0 then y = y - 22 end
	W.SetScrollContent(P.scroll, -y + 10)
end

---------------------------------------------------------------------------
-- Hooks the Studio calls
---------------------------------------------------------------------------

function V.OnText()
	if V.On() then V.Render() end
	if V.ModeLink then V.PaintModeLink() end
end

function V.OnEdited()
	local _, b = active()
	if b and V.text ~= b.text and V.On() then V.Render() end
end

function V.Toolbar(bar)
	local lk = W.Link(bar, "", function() V.Toggle() end)
	lk:SetPoint("RIGHT", bar, "RIGHT", -14, 0)
	lk:SetHeight(18)
	lk:HookScript("OnEnter", function(self)
		W.Tooltip(self, "ANCHOR_BOTTOM", L["Visual | Code"], { L["Visual: the guide as a form (boxes, dropdowns, checkboxes). Code: the text. Both edit the same guide."] })
	end)
	lk:HookScript("OnLeave", function(self) W.HideTooltip(self) end)
	V.ModeLink = lk
	V.PaintModeLink()
end

function V.PaintModeLink()
	local lk = V.ModeLink
	if not lk then return end
	local _, b = active()
	local visual = V.Mode(b) == "visual"
	local text = (visual and col("text", L["Visual"]) or col("textMuted", L["Visual"])) .. col("textMuted", "  |  ")
		.. (visual and col("textMuted", L["Code"]) or col("text", L["Code"]))
	if W.SetLinkText then W.SetLinkText(lk, text) else lk.Label:SetText(text) end
	lk:SetWidth(max(80, (lk.Label:GetStringWidth() or 80) + 4))
end
