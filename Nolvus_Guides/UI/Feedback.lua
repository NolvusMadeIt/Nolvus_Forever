local ADDON, ns = ...
local UI, L = ns.UI, ns.L

function UI.ShowFeedback(kind) UI.ShowReport(kind or "idea") end

ns.RegisterCommand("feedback", function() UI.ShowFeedback() end, L["Send an idea, suggestion, comment, bug or error"])
