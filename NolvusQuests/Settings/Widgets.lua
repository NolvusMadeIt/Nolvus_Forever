-- Nolvus Guides: settings controls. Each control is tied to one saved key and
-- re-reads it whenever any setting changes, so the panel always shows the truth.
local _, NG = ...

local W = {}
NG.Widgets = W

local function tooltip(frame, title, desc)
	if not desc then return end
	frame:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(title, 1, 1, 1)
		GameTooltip:AddLine(desc, nil, nil, nil, true)
		GameTooltip:Show()
	end)
	frame:HookScript("OnLeave", GameTooltip_Hide)
end

function W.Header(parent, text)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(26)
	local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	fs:SetPoint("BOTTOMLEFT", 0, 4)
	fs:SetPoint("RIGHT", -4, 4)
	fs:SetJustifyH("LEFT")
	fs:SetText(text)
	local line = f:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 0.82, 0, 0.35)
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT")
	return f
end

function W.Check(parent, key, label, desc)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(26)
	local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
	cb:SetSize(24, 24)
	cb:SetPoint("LEFT")
	local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
	fs:SetText(label)
	cb:SetScript("OnClick", function(self)
		PlaySound(self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
		NG:Set(key, self:GetChecked() and true or false)
	end)
	tooltip(cb, label, desc)
	f.Refresh = function() cb:SetChecked(NG:Get(key) and true or false) end
	return f
end

function W.Slider(parent, key, label, minV, maxV, step, fmt, desc, preview)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(32)
	local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	fs:SetPoint("LEFT")
	fs:SetWidth(170)
	fs:SetJustifyH("LEFT")
	fs:SetText(label)
	local s = CreateFrame("Frame", nil, f, "MinimalSliderWithSteppersTemplate")
	s:SetPoint("LEFT", 175, 0)
	s:SetSize(220, 20)
	local formatter = function(v) return string.format(fmt or "%s", v) end
	local steps = math.floor((maxV - minV) / step + 0.5)
	local function sliderValue()
		local v = NG:Get(key)
		if type(v) ~= "number" then v = NG.defaults[key] end
		if type(v) ~= "number" then v = minV end
		if type(minV) == "number" and v < minV then v = minV end
		if type(maxV) == "number" and v > maxV then v = maxV end
		return v
	end
	s:Init(sliderValue(), minV, maxV, steps, { [MinimalSliderWithSteppersMixin.Label.Right] = formatter })
	local updating
	s:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, v)
		if updating then return end
		v = math.floor(v / step + 0.5) * step
		-- with a preview: shown at once, written when the value has rested a moment
		if preview and C_Timer and C_Timer.NewTimer then
			preview(v)
			f.psPending = v
			if f.psTimer then f.psTimer:Cancel() end
			f.psTimer = C_Timer.NewTimer(0.3, function()
				f.psTimer = nil
				local p = f.psPending
				f.psPending = nil
				if p and math.abs((NG:Get(key) or 0) - p) > 1e-6 then NG:Set(key, p) end
			end)
			return
		end
		if math.abs((NG:Get(key) or 0) - v) > 1e-6 then NG:Set(key, v) end
	end, f)
	tooltip(s.Slider, label, desc)
	f.Refresh = function()
		updating = true
		s:SetValue(sliderValue())
		updating = false
	end
	return f
end

function W.Dropdown(parent, key, label, options, desc)
	-- options: list of { id, label }
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(32)
	local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	fs:SetPoint("LEFT")
	fs:SetWidth(170)
	fs:SetJustifyH("LEFT")
	fs:SetText(label)
	local dd = CreateFrame("DropdownButton", nil, f, "WowStyle1DropdownTemplate")
	dd:SetPoint("LEFT", 175, 0)
	dd:SetWidth(200)
	dd:SetupMenu(function(_, root)
		for _, o in ipairs(type(options) == "function" and options() or options) do
			root:CreateRadio(o.label,
				function() return NG:Get(key) == o.id end,
				function() NG:Set(key, o.id) end)
		end
	end)
	tooltip(dd, label, desc)
	f.Refresh = function() dd:GenerateMenu() end
	return f
end

-- always = true: usable whether or not custom theme colours are on (arrow colours).
function W.Color(parent, key, label, desc, always)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(26)
	local sw = CreateFrame("Button", nil, f)
	sw:SetSize(20, 20)
	sw:SetPoint("LEFT", 2, 0)
	local edge = sw:CreateTexture(nil, "BACKGROUND")
	edge:SetColorTexture(0.6, 0.6, 0.6, 1)
	edge:SetAllPoints()
	local fill = sw:CreateTexture(nil, "ARTWORK")
	fill:SetColorTexture(1, 1, 1, 1)
	fill:SetPoint("TOPLEFT", 1, -1); fill:SetPoint("BOTTOMRIGHT", -1, 1)
	local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	fs:SetPoint("LEFT", sw, "RIGHT", 8, 0)
	fs:SetText(label)
	sw:SetScript("OnClick", function()
		local c = NG:Get(key)
		local prev = { c[1], c[2], c[3], c[4] }
		local function apply()
			local r, g, b = ColorPickerFrame:GetColorRGB()
			local a = ColorPickerFrame:GetColorAlpha()
			NG:Set(key, { r, g, b, always and 1 or (a or prev[4]) })
		end
		ColorPickerFrame:SetupColorPickerAndShow({
			r = c[1], g = c[2], b = c[3], opacity = c[4], hasOpacity = not always,
			swatchFunc = apply, opacityFunc = apply,
			cancelFunc = function() NG:Set(key, prev) end,
		})
	end)
	tooltip(sw, label, desc)
	f.Refresh = function()
		local c = NG:Get(key)
		fill:SetColorTexture(c[1], c[2], c[3], 1)
		local usable = always or NG:Get("customColors")
		sw:SetEnabled(usable)
		sw:SetAlpha(usable and 1 or 0.4)
	end
	return f
end

function W.Button(parent, label, onClick, desc)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(30)
	local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	b:SetSize(200, 22)
	b:SetPoint("LEFT")
	b:SetText(label)
	b:SetScript("OnClick", onClick)
	tooltip(b, label, desc)
	f.Refresh = function() end
	return f
end

function W.Note(parent, text)
	local f = CreateFrame("Frame", nil, parent)
	local fs = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	fs:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	fs:SetText(text)
	f:SetHeight(18)
	f.Refresh = function()
		local width = math.max(80, f:GetWidth() or 80)
		fs:SetWidth(width)
		fs:SetJustifyH("LEFT")
		f:SetHeight((fs:GetStringHeight() or 12) + 6)
	end
	return f
end

function W.Input(parent, key, label, desc)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(desc and 52 or 36)
	local lab = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	lab:SetPoint("TOPLEFT")
	lab:SetText(label)
	local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
	box:SetAutoFocus(false)
	box:SetPoint("TOPLEFT", lab, "BOTTOMLEFT", 6, -4)
	box:SetPoint("RIGHT", f, "RIGHT", -8, 0)
	box:SetHeight(20)
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEditFocusLost", function(self)
		NG:Set(key, self:GetText() or "")
	end)
	if desc then
		f:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(label)
			GameTooltip:AddLine(desc, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		f:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	function f:Refresh()
		if not box:HasFocus() then box:SetText(NG:Get(key) or "") end
	end
	return f
end
