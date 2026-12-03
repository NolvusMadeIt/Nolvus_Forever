-- Nolvus Guides: the Recorder page. The Recorder (Recorder\*.lua, from Nolvus 2.x) notes the quests you
-- take and hand in, where you are, what you kill and loot, flights and levels, while it is on. Its
-- recordings stay in the game's saved variables across /reload and log-outs, and each play session
-- turns into a Studio Writer draft that plays in the guide window.
local _, NG = ...
local ns = NG.Legacy
local K = NG.ScreenKit
local W = ns.Widgets
local R = NG.Recorder

local page = {}

local function recCmd(c) if R and R.Command then R.Command(c) end end

local function paint()
	if not page.root then return end
	local on = R and R.IsEnabled and R.IsEnabled()
	page.State.Title:SetText(on and "Recording" or "Recording is off")
	W.Color(page.State.Title, on and "success" or "textDim")
	local st = R and R.Stats and R.Stats() or { chunks = 0, bytes = 0 }
	local tr = R and R.Trail and R.Trail()
	local lines = {
		string.format("Kept for you: %d pieces, about %d KiB (it keeps at most %d KiB; the oldest go first).",
			st.chunks or 0, math.floor((st.bytes or 0) / 1024 + 0.5), math.floor(((R and R.STORE_BYTES) or 0) / 1024)),
		tr and ("Trail running: " .. (tr.label or "") .. ", " .. (tr.n or 0) .. " points.") or "No trail running.",
		"It notes quests taken and handed in, places, kills, loot, flights and levels while it is on. Nothing leaves your computer.",
	}
	page.State.Body:SetText(table.concat(lines, "\n"))
	W.SetButtonText(page.Toggle, on and "Stop recording" or "Start recording")
	page.Toggle.psPrimary = not on or nil
	if W.RepaintButton then W.RepaintButton(page.Toggle) end
	page.Switch:Refresh()
	local ok, sessions = pcall(function() return ns.Studio and ns.Studio.Sessions() or {} end)
	sessions = ok and sessions or {}
	local items = {}
	for i, s in ipairs(sessions) do
		if i > 40 then break end
		local lv = s.minLevel and ("level " .. s.minLevel .. ((s.maxLevel and s.maxLevel ~= s.minLevel) and ("-" .. s.maxLevel) or "")) or ""
		items[#items + 1] = { text = (s.first and date("%Y-%m-%d %H:%M", s.first) or "?") .. "   " .. lv,
			sub = string.format("%d accepted, %d turned in", s.accepts or 0, s.turnins or 0), data = s,
			tip = { "Click: open it in the Studio Writer as a draft guide." } }
	end
	if #items == 0 then items[1] = { text = "No sessions yet. Start recording and play: each play session shows here.", color = "textMuted" } end
	K.SetItems(page.List, items, function(it)
		if type(it.data) ~= "table" or not ns.Studio then return end
		local okText, text = pcall(ns.Studio.FromSession, it.data)
		if okText and type(text) == "string" then
			ns.Studio.NewDraft(text)
			if ns.UI.ShowOptions then ns.UI.ShowOptions("studiowriter") end
		end
	end)
end
NG.PaintRecorderPage = paint

local function build(view)
	local root = CreateFrame("Frame", nil, view)
	page.root = root
	page.State = K.Panel(root)
	page.State:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
	page.State:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, 0)
	page.State:SetHeight(132)
	page.Toggle = K.Button(root, "Start recording", function()
		recCmd(R.IsEnabled() and "off" or "on")
		paint()
	end, { compact = true, primary = true })
	page.Toggle:SetPoint("TOPRIGHT", page.State, "TOPRIGHT", -12, -10)
	page.Panel = K.Button(root, "Recorder panel", function() if R and R.TogglePanel then R.TogglePanel() end end)
	page.Panel:SetPoint("TOPLEFT", page.State, "BOTTOMLEFT", 0, -10)
	page.Save = K.Button(root, "Save now", function() ReloadUI() end)
	page.Save:SetPoint("LEFT", page.Panel, "RIGHT", 6, 0)
	page.Save.psTip = "Reloads the interface so the game writes the recording to disk."
	local function clear() if R and R.ClearAll then R.ClearAll() end paint() end
	page.Clear = K.Button(root, "Delete recordings", nil, { compact = true, danger = true })
	page.Clear.psSetText = function(self, t) W.SetButtonText(self, t) end
	W.Confirm(page.Clear, "Delete recordings", clear)
	page.Clear:SetPoint("LEFT", page.Save, "RIGHT", 6, 0)
	page.Switch = W.Switch(root, function() return NG:Get("recorderButton") end, function(v) NG:Set("recorderButton", v) end,
		"Show the Recorder's own minimap button.")
	page.Switch:SetPoint("TOPRIGHT", page.State, "BOTTOMRIGHT", 0, -10)
	page.SwitchText = K.Text(root, "label", "text")
	page.SwitchText:SetText("Minimap button")
	page.SwitchText:SetPoint("RIGHT", page.Switch, "LEFT", -6, 0)
	page.Head = K.Text(root, "heading", "text")
	page.Head:SetText("Your sessions")
	page.Head:SetPoint("TOPLEFT", page.Panel, "BOTTOMLEFT", 0, -16)
	page.List = K.List(root, 24)
	page.List:SetPoint("TOPLEFT", page.Head, "BOTTOMLEFT", 0, -8)
	return root
end

local function layout(root, w, h)
	page.List:SetSize(w, math.max(80, h - 132 - 10 - 28 - 16 - 30))
end

NG.AddScreen({ key = "recorder", page = "Recorder", icon = "record", order = 74,
	subtitle = "Record your play to write guides from it.", build = build, layout = layout, show = paint })

-- for the tests (tests/harness.lua)
NG.ScreenPages = NG.ScreenPages or {}
NG.ScreenPages.recorder = page
