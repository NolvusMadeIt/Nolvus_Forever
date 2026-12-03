













local ADDON, ns = (...), NolvusQuests
local API = { version = 1 }
ns.API = API

function API.ReplaceSteps(guideId, steps)
	if ns.Dispatching() then return false, "busy" end
	return ns.Engine.ReplaceSteps(guideId, steps)
end
