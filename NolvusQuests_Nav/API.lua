



























local _, ns = ...
local Path = ns.Path

Path.cacheKB = 8 * 1024
Path.graphKB = 16 * 1024
Path.graphRestKB = 1024

function Path.Available(map)
	return map ~= nil and Path.HasData(map)
end










local enc = C_EncodingUtil
local decodes = type(enc) == "table" and type(enc.DecodeBase64) == "function" and type(enc.DecompressString) == "function"
for map, D in pairs(type(NolvusQuestsPathData) == "table" and NolvusQuestsPathData or {}) do
	local whole = decodes and type(D) == "table"
	if whole and not D.part and type(D.packed) == "table" and type(D.counts) == "table" then
		for field, want in pairs(D.counts) do
			local n = 0
			for _ in pairs(D.packed[field] or {}) do
				n = n + 1
			end
			if n ~= want then
				whole = false
				break
			end
		end
	end
	if not whole then
		NolvusQuestsPathData[map] = nil
	end
end

NolvusQuests_NavEngine = Path
