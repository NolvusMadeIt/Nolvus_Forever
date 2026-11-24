local ADDON, ns = ...
local QoL = ns.QoL

---------------------------------------------------------------------------
-- FlareUI modules in Nolvus (code from FlareUI by Malkkav, MIT: LICENSES/FlareUI-MIT.txt; none of
-- FlareUI's Media art). Shared bits: whether the user's own FlareUI addon already runs a module, so
-- the same thing never runs twice.
---------------------------------------------------------------------------

local Flare = {}
QoL.Flare = Flare

-- FlareUI's live settings (it sets the global FlareUI to its namespace; AceDB fills the defaults)
local function flareProfile()
	local A = C_AddOns
	if not (A and A.IsAddOnLoaded and A.IsAddOnLoaded("FlareUI")) then return nil end
	local f = rawget(_G, "FlareUI")
	local db = type(f) == "table" and rawget(f, "db")
	local ok, profile = pcall(function() return db and db.profile end)
	return ok and type(profile) == "table" and profile or nil
end

-- true when FlareUI itself runs this module now: its section switched on and the module's key set
function Flare.Theirs(section, key)
	local p = flareProfile()
	local s = p and p[section]
	if type(s) ~= "table" then return false end
	return s.enabled ~= false and s[key] and true or false
end

-- a Nolvus copy of a FlareUI module: on in Nolvus and not already run by FlareUI
function Flare.On(nolvusKey, section, key)
	return QoL.On(nolvusKey) and not Flare.Theirs(section, key)
end

-- the Options line under a module FlareUI already runs
function Flare.Help(text, section, key)
	if not Flare.Theirs(section, key) then return text end
	return text .. " " .. ns.L["FlareUI is running this itself, so the Nolvus copy stays off."]
end

-- on-screen note (never the chat)
function Flare.Note(text)
	local f = UIErrorsFrame
	if f and f.AddMessage and text then f:AddMessage(text, 1, 0.82, 0) end
end
