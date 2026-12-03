













local ADDON, ns = (...), NolvusQuests
local L = ns.L

ns.RegisterDefaults("movers", { grid = true, gridSize = 32, snap = true })

local M = { pending = {} }
ns.Movers = M

function M.Register(spec)
	M.pending[#M.pending + 1] = spec
	return true
end

function M.IsUnlocked() return false end
function M.IsSuspended() return false end
function M.Lock() end
M.Save, M.Exit = M.Lock, M.Lock
function M.Revert() return 0 end
function M.Changed() return 0 end

local function combat() return InCombatLockdown and InCombatLockdown() and true or false end


local LOADS = { "Unlock", "Toggle", "Rect", "MoveTo", "Reset", "ResetAll", "Keys", "Box", "Selected", "Snap",
	"RectOf", "OffsetOf", "Ratio", "DragTo", "EndDrag", "Nudge", "GridLines", "Refresh" }
for _, name in ipairs(LOADS) do
	local stub
	stub = function(...)
		if combat() and (name == "Unlock" or name == "Toggle") then
			ns.Print(L["You can't move frames in combat."])
			return false
		end
		local UI = ns.UI
		if not (UI and UI.LoadOptions and UI.LoadOptions()) or M[name] == stub then return nil end
		return M[name](...)
	end
	M[name] = stub
end

ns.RegisterCommand("unlock", function() M.Toggle() end, L["Move Nolvus's frames (again to lock them)"])
ns.RegisterCommand("lock", function() M.Lock() end, L["Lock Nolvus's frames in place"])
