local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local time, tostring, ipairs, pcall, type = time, tostring, ipairs, pcall, type

local KINDS = { "idea", "suggestion", "comment", "bug", "error" }
local NAMES = { idea = L["Idea"], suggestion = L["Suggestion"], comment = L["Comment"], bug = L["Bug"], error = L["Error"] }
local TEXT_MAX, QUEUE_MAX = 4000, 50
local WIDTH, PAD = 560, 20
local F

local function queue()
	NolvusDB = NolvusDB or {}
	NolvusDB.feedback = NolvusDB.feedback or {}
	return NolvusDB.feedback
end

local function errorText()
	local R = UI.Report
	if not (R and R.Details) then return "" end
	local ok, d = pcall(R.Details)
	if not ok or type(d) ~= "table" then return "" end
	return table.concat(d.lines or {}, "\n")
end

local function pick(kind)
	F.kind = kind
	for _, k in ipairs(KINDS) do W.SetButtonText(F.Kinds[k], (k == kind and "> " or "") .. NAMES[k]) end
	if kind == "error" and (F.Box:GetText() or "") == "" then F.Box:SetText(errorText()) end
end

local function send()
	local text = (F.Box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if #text < 3 then F.Note:SetText(L["Write something first."]); return end
	local q = queue()
	if #q >= QUEUE_MAX then table.remove(q, 1) end
	local name, realm = UnitName("player"), GetRealmName and GetRealmName() or ""
	q[#q + 1] = { id = tostring(time()) .. "-" .. tostring(math.random(100000, 999999)), kind = F.kind, text = text:sub(1, TEXT_MAX),
		at = time(), char = (name or "?") .. "-" .. (realm or ""), ver = tostring(ns.version or "") }
	F.Box:SetText("")
	F.Note:SetText(L["Saved. The Nolvus app sends it after you /reload or log out."])
end

local function build()
	F = CreateFrame("Frame", "NolvusFeedback", UIParent)
	F:SetFrameStrata("DIALOG")
	F:SetToplevel(true)
	F:SetClampedToScreen(true)
	F:EnableMouse(true)
	F:SetMovable(true)
	F:RegisterForDrag("LeftButton")
	F:SetScript("OnDragStart", F.StartMoving)
	F:SetScript("OnDragStop", F.StopMovingOrSizing)
	F:SetSize(WIDTH, 360)
	F:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	Theme.Skin(F, "window")
	F.Title = W.Text(F, "title", "text")
	F.Title:SetPoint("TOPLEFT", F, "TOPLEFT", PAD, -16)
	F.Title:SetText(L["Send feedback"])
	F.Close = W.IconButton(F, "close", 28, L["Close"], function() F:Hide() end, 14)
	F.Close:SetPoint("TOPRIGHT", F, "TOPRIGHT", -12, -10)
	F.Kinds = {}
	local prev
	for _, k in ipairs(KINDS) do
		local b = W.Button(F, NAMES[k], function() pick(k) end)
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", F, "TOPLEFT", PAD, -52) end
		F.Kinds[k], prev = b, b
	end
	local e = CreateFrame("EditBox", nil, F)
	e:SetAutoFocus(false)
	e:SetMultiLine(true)
	e:SetMaxLetters(TEXT_MAX)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetPoint("TOPLEFT", F, "TOPLEFT", PAD, -92)
	e:SetSize(WIDTH - PAD * 2, 190)
	e:SetTextInsets(10, 10, 8, 8)
	Theme.Skin(e, "editbox")
	e:SetScript("OnEscapePressed", e.ClearFocus)
	F.Box = e
	F.Note = W.Text(F, "note", "textDim")
	F.Note:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", PAD, 22)
	F.Note:SetPoint("RIGHT", F, "RIGHT", -150, 0)
	F.Note:SetJustifyH("LEFT")
	F.Send = W.Button(F, L["Send"], send, { primary = true })
	F.Send:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -PAD, 16)
end

function UI.ShowFeedback(kind)
	if not F then build() end
	F.Note:SetText(L["Type or paste below. Errors fill in on their own."])
	pick(kind or F.kind or "idea")
	F:Show()
	F:Raise()
	F.Box:SetFocus()
end

ns.RegisterCommand("feedback", function() UI.ShowFeedback() end, L["Send an idea, suggestion, comment, bug or error"])
