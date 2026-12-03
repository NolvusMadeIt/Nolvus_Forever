-- Nolvus Error Log: the copyable error window, the small error button and the slash command.
local ADDON, NG = ...
NG.ErrorLogSpace = NG.ErrorLogSpace or {}
local ns = NG.ErrorLogSpace

local WIN_NAME = "NolvusErrorLogFrame"
local win, edit, scroll, title, orderBtn, errBtn
local lastDragStop = -10

local function D() return NolvusErrorLogDB end

local function esc(s)
    return (tostring(s):gsub("|", "||"))
end

local function updateTitle()
    if not title then return end
    local u, t = ns.Counts()
    local s = "Nolvus Error Log - " .. u .. (u == 1 and " error" or " errors")
    if t > u then s = s .. " (" .. t .. " total)" end
    title:SetText(s)
end

local function updateOrderButton()
    if orderBtn then
        orderBtn:SetText(ns.GetNewestFirst() and "Newest first" or "Oldest first")
    end
end

local function populate(resetScroll)
    if not win or not edit then return end
    updateTitle()
    updateOrderButton()
    edit.nolText = esc(ns.GetText())
    edit:SetText(edit.nolText)
    if resetScroll and scroll then scroll:SetVerticalScroll(0) end
end

local function saveWindow()
    local d, f = D(), win
    if not d or not f then return end
    local l, b = f:GetLeft(), f:GetBottom()
    if l and b then
        d.win = { x = l, y = b, w = f:GetWidth(), h = f:GetHeight() }
    end
end

local function createWindow()
    local f = CreateFrame("Frame", WIN_NAME, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    win = f
    f:SetFrameStrata("DIALOG")
    f:SetWidth(640)
    f:SetHeight(420)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetBackdropColor(0, 0, 0, 0.92)
    f:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    f:SetMovable(true)
    f:SetResizable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(420, 240)
    elseif f.SetMinResize then
        f:SetMinResize(420, 240)
    end

    local d = D()
    local w = d and d.win
    if type(w) == "table" and tonumber(w.x) and tonumber(w.y) then
        f:ClearAllPoints()
        f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", w.x, w.y)
        if tonumber(w.w) and tonumber(w.h) then
            f:SetWidth(math.max(420, w.w))
            f:SetHeight(math.max(240, w.h))
        end
    end

    title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)

    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveWindow()
    end)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)

    local function mkButton(text, width, xOff)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetWidth(width)
        b:SetHeight(22)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", xOff, -32)
        b:SetText(text)
        return b
    end
    local selectBtn = mkButton("Select All", 90, 14)
    local refreshBtn = mkButton("Refresh", 80, 108)
    local clearBtn = mkButton("Clear", 70, 192)
    orderBtn = mkButton("Newest first", 100, 266)

    scroll = CreateFrame("ScrollFrame", "NolvusErrorLogScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -62)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 24)

    edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    pcall(edit.SetMaxLetters, edit, 0)
    edit:SetWidth(math.max(100, (scroll:GetWidth() or 0)))
    scroll:SetScrollChild(edit)

    scroll:SetScript("OnSizeChanged", function(_, width)
        if width and width > 40 then edit:SetWidth(width) end
    end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll() or 0
        local max = self:GetVerticalScrollRange() or 0
        local new = cur - (delta or 0) * 60
        if new < 0 then new = 0 end
        if new > max then new = max end
        self:SetVerticalScroll(new)
    end)

    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    -- The text is read-only: any typing is reverted.
    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput and self.nolText then
            self:SetText(self.nolText)
            return
        end
        scroll:UpdateScrollChildRect()
    end)
    edit:SetScript("OnCursorChanged", function(_, _, y, _, h)
        y = -(y or 0)
        h = h or 0
        local top = scroll:GetVerticalScroll() or 0
        local height = scroll:GetHeight() or 0
        if y < top then
            scroll:SetVerticalScroll(y)
        elseif y + h > top + height then
            scroll:SetVerticalScroll(y + h - height)
        end
    end)

    selectBtn:SetScript("OnClick", function()
        edit:SetFocus()
        edit:HighlightText()
    end)
    refreshBtn:SetScript("OnClick", function() populate(true) end)
    clearBtn:SetScript("OnClick", function() ns.Clear() end)
    orderBtn:SetScript("OnClick", function()
        ns.SetNewestFirst(not ns.GetNewestFirst())
        ns.Flush()
        populate(true)
    end)

    local grip = CreateFrame("Button", nil, f)
    grip:SetWidth(16)
    grip:SetHeight(16)
    grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        saveWindow()
    end)

    f:SetScript("OnShow", function() populate(true) end)
    f:SetScript("OnHide", function() saveWindow() end)
    if UISpecialFrames then table.insert(UISpecialFrames, WIN_NAME) end
    f:Hide()
    return f
end

local function showWindow()
    if not win then createWindow() end
    win:Show()
end

function ns.Toggle()
    if win and win:IsShown() then
        win:Hide()
    else
        showWindow()
    end
end

---------------------------------------------------------------------------
-- Small red button, created only when errors exist
---------------------------------------------------------------------------
local function createButton()
    local b = CreateFrame("Button", "NolvusErrorLogButton", UIParent, "UIPanelButtonTemplate")
    errBtn = b
    b:SetFrameStrata("HIGH")
    b:SetWidth(100)
    b:SetHeight(22)
    b:SetMovable(true)
    b:SetClampedToScreen(true)
    b:EnableMouse(true)
    b:RegisterForDrag("LeftButton")
    local d = D()
    local p = d and d.btn
    if type(p) == "table" and tonumber(p.x) and tonumber(p.y) then
        b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", p.x, p.y)
    else
        b:SetPoint("TOP", UIParent, "TOP", 0, -60)
    end
    local fs = b:GetFontString()
    if fs then fs:SetTextColor(1, 0.25, 0.25) end
    b:SetScript("OnDragStart", function(self) self:StartMoving() end)
    b:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        lastDragStop = GetTime and GetTime() or 0
        local dd = D()
        local l, bt = self:GetLeft(), self:GetBottom()
        if dd and l and bt then dd.btn = { x = l, y = bt } end
    end)
    b:SetScript("OnClick", function()
        local now = GetTime and GetTime() or 0
        if now - lastDragStop < 0.25 then return end
        ns.Toggle()
    end)
    return b
end

local function updateButton()
    local u = ns.Counts()
    if u == 0 then
        if errBtn then errBtn:Hide() end
        return
    end
    if not errBtn then createButton() end
    errBtn:SetText("Errors: " .. u)
    local fs = errBtn:GetFontString()
    if fs then
        fs:SetTextColor(1, 0.25, 0.25)
        errBtn:SetWidth(math.max(80, (fs:GetStringWidth() or 0) + 24))
    end
    errBtn:Show()
end

function ns.OnChanged()
    updateButton()
    if win and win:IsShown() then
        if edit and edit:HasFocus() then
            updateTitle()   -- do not disturb a selection in progress; use Refresh
        else
            populate(false)
        end
    end
end

---------------------------------------------------------------------------
-- Slash command
---------------------------------------------------------------------------
SLASH_NOLVUSERRORLOG1 = "/nolerr"
SlashCmdList["NOLVUSERRORLOG"] = function(msg)
    local cmd = tostring(msg or ""):lower():match("^%s*(%S*)") or ""
    if cmd == "clear" then
        ns.Clear()
        print("Nolvus Error Log: cleared.")
    elseif cmd == "show" then
        showWindow()
    elseif cmd == "hide" then
        if win then win:Hide() end
    else
        ns.Toggle()
    end
end
