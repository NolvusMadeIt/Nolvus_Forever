local ADDON, ns = ...
local QoL = ns.QoL

---------------------------------------------------------------------------
-- FlareUI modules in Nolvus (code from FlareUI by Malkkav, MIT: LICENSES/FlareUI-MIT.txt; none of
-- FlareUI's Media art). Standalone: nothing here needs FlareUI or reads its settings. If the FlareUI
-- addon is loaded too, the Options rows only warn that both may do the same thing.
---------------------------------------------------------------------------

local Flare = {}
QoL.Flare = Flare

function Flare.Loaded()
	local A = C_AddOns
	return A and A.IsAddOnLoaded and A.IsAddOnLoaded("FlareUI") and true or false
end

function Flare.On(key) return QoL.On(key) end

-- the Options line, with a warning while the FlareUI addon is loaded too
function Flare.Help(text)
	if not Flare.Loaded() then return text end
	return text .. " " .. ns.L["The FlareUI addon is loaded too: if its copy of this is on as well, turn one of them off."]
end

-- on-screen note (never the chat)
function Flare.Note(text)
	local f = UIErrorsFrame
	if f and f.AddMessage and text then f:AddMessage(text, 1, 0.82, 0) end
end

-- a CVar Nolvus sets for a switch, and the player's own value to put back (per character)
function Flare.Forced()
	local q = QoL.State()
	if type(q.flareForced) ~= "table" then q.flareForced = {} end
	return q.flareForced
end
function Flare.ForceCVar(key, cvar, on, value)
	local forced = Flare.Forced()
	if on then
		if forced[key] == nil then forced[key] = GetCVar(cvar) or false end
		pcall(SetCVar, cvar, value)
	elseif forced[key] ~= nil then
		local old = forced[key]
		if old == false then
			local ok, d = pcall(C_CVar.GetCVarDefault, cvar)
			old = ok and d or nil
		end
		if old ~= nil then pcall(SetCVar, cvar, old) end
		forced[key] = nil
	end
end
