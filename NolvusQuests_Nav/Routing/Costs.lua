









local ns = select(2, ...)


local Costs = {
	CLASS = { NORMAL = 0, ROAD = 1, GENTLE = 2, STEEP = 3, INDOOR = 4, CITY = 5 },
	HUB_ALLIANCE = 8,
	HUB_HORDE = 16,



	MULT = { [0] = 1.0, 0.8, 1.3, 2.5, 2.0, 1.0 },
	HUB = 20,
	MIN = 0.8,
}





Costs.STYLES = {
	fastest = { MULT = { [0] = 1.0, 1.0, 1.0, 1.2, 2.0, 1.0 }, MIN = 1.0 },
	balanced = { MULT = Costs.MULT, MIN = Costs.MIN },
	roads = { MULT = { [0] = 1.0, 0.5, 1.6, 4.0, 2.0, 1.0 }, MIN = 0.5 },
}




function Costs.Style(style)
	return Costs.STYLES[style] and style or "balanced"
end




function Costs.Min(style)
	return Costs.STYLES[Costs.Style(style)].MIN
end





function Costs.Profile(faction)
	if faction == "Alliance" or faction == "Horde" then
		return faction
	end
	return nil
end






function Costs.Mult(classByte, profile, style)
	local mult = Costs.STYLES[Costs.Style(style)].MULT[classByte % 8] or 1.0
	local hub = classByte - classByte % 8
	local hostile = (profile == "Horde" and hub % 16 >= 8) or (profile == "Alliance" and hub % 32 >= 16)
	return hostile and mult * Costs.HUB or mult
end

ns.Costs = Costs
NolvusQuests_NavCosts = Costs
