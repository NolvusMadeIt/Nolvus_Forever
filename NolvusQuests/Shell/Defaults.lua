-- Nolvus Guides: the look settings of the Nolvus main window (from Nolvus 2.x UI.lua). Only the
-- window's own look; every other setting is a 3.0 setting.
local _, NG = ...
NG.Legacy.RegisterDefaults("ui", {
	font = "skin", textSize = 1, scheme = "dusk", accent = false, bgColor = false,
	brightness = 0, matchAccent = true, classAccent = false, matchFont = false, menuScale = 1,
	border = true, borderColor = false, borderAccent = false, borderSize = 1, band = true, shadow = true,
	reduceMotion = false, pickerW = 0, pickerH = 0, theme = "nolvo", skin = "citadel",
})
