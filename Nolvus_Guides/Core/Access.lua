-- Nolvus Guides: tester access (unlock codes).
--
-- Levels 1-20 stay free. A signed code unlocks the rest for this character
-- (name only on WoW Forever, which has no realms). /nolvus unlock CODE
-- saves the code in NolvusAccessDB; the Nolvus app may also write
-- NolvusLauncherCodes into SavedVariables while WoW is closed.

local ADDON, ns = ...

local GAME = "F"
local GAME_NAME = "WoW Forever"
local ACCESS_URL = "https://nolvusaddons.vercel.app"
local PUBKEYS = {
	[1] = "ea403c3f1451069bc5daf9becfc9f44d035c91219150a66573de15c2bdc6b388",
}

local Access = {}
ns.Access = Access

local floor, byte, char, sub = math.floor, string.byte, string.char, string.sub
local function T(s) return (ns.L and rawget(ns.L, s)) or s end
local function say(msg) if ns.Print then ns.Print(msg) elseif UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 0.82, 0) end end

local TIER_OF = { [0xa1] = "member", [0xa2] = "tester", [0xa3] = "admin" }

---------------------------------------------------------------------------
-- Character key: ASCII and Latin-1 letters lowered. Forever has no realms:
-- the key is the name alone, with the surname if the character has one.
---------------------------------------------------------------------------
local function lowerKey(s)
	s = s:gsub("[A-Z]", string.lower)
	s = s:gsub("\195([\128-\158])", function(c)
		local b = byte(c)
		if b == 0x97 then return "\195" .. c end -- multiplication sign
		return "\195" .. char(b + 32)
	end)
	return s
end

local function foreverName()
	local name, second
	if UnitNameUnmodified then name, second = UnitNameUnmodified("player") end
	if type(name) ~= "string" or name == "" then name, second = UnitName("player") end
	if type(name) ~= "string" or name == "" or name == UNKNOWNOBJECT then return nil end
	if type(second) == "string" and second ~= "" and not name:find("%s") then name = name .. " " .. second end
	name = name:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	return name
end

function Access.CharKey()
	if not UnitName then return nil end
	if GAME == "F" then
		local name = foreverName()
		return name and name ~= "" and lowerKey(name) or nil
	end
	local name = UnitName("player")
	local realm = GetRealmName and GetRealmName()
	if not name or name == "" or name == UNKNOWNOBJECT or not realm or realm == "" then return nil end
	realm = realm:gsub("[%s%-']", ""):gsub("\226\128\153", "")
	return lowerKey(name) .. "-" .. lowerKey(realm)
end

function Access.BattleTagKey()
	if BNFeaturesEnabled and not BNFeaturesEnabled() then return nil, "bnet_disabled" end
	if BNConnected and not BNConnected() then return nil, "bnet_offline" end
	if not BNGetInfo then return nil, "bnet_unavailable" end
	local _, tag = BNGetInfo()
	if type(tag) ~= "string" then return nil, "bnet_offline" end
	tag = tag:gsub("^%s+", ""):gsub("%s+$", "")
	if tag == "" or not tag:find("#%d+$") then return nil, "bnet_offline" end
	return lowerKey(tag)
end

local function now() return (GetServerTime and GetServerTime()) or time() end

function Access.PublicKey(version)
	return PUBKEYS[version]
end

function Access.Now()
	return now()
end


---------------------------------------------------------------------------
-- Code format: "NLV-" + Crockford base32 of 76 bytes:
--   [1] key version  [2] game 'R'/'F'  [3..6] expiry (unix, big-endian)
--   [7..11] Discord id tag  [12] tier  [13..76] Ed25519 signature
-- Signed message: "NLV" .. bytes 1..12 .. character key
---------------------------------------------------------------------------
local B32 = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
local B32I = {}
for i = 1, 32 do B32I[sub(B32, i, i)] = i - 1 end
B32I.I, B32I.L, B32I.O = 1, 1, 0

local function decode(code)
	if type(code) ~= "string" then return nil end
	code = code:upper():gsub("^%s*NLV%-?", ""):gsub("[^0-9A-Z]", "")
	local out, acc, bits = {}, 0, 0
	for i = 1, #code do
		local v = B32I[sub(code, i, i)]
		if v == nil then return nil end
		acc = acc * 32 + v; bits = bits + 5
		if bits >= 8 then
			bits = bits - 8
			local b = floor(acc / 2 ^ bits)
			out[#out + 1] = char(b)
			acc = acc - b * 2 ^ bits
		end
	end
	local raw = table.concat(out)
	if #raw ~= 76 then return nil end
	local e1, e2, e3, e4 = byte(raw, 3, 6)
	local tierByte = byte(raw, 12)
	return {
		version = byte(raw, 1),
		game = sub(raw, 2, 2),
		expires = ((e1 * 256 + e2) * 256 + e3) * 256 + e4,
		tag = sub(raw, 7, 11),
		tier = TIER_OF[tierByte] or "tester",
		head = sub(raw, 1, 12),
		sig = sub(raw, 13, 76),
	}
end
Access.Decode = decode

local function hexbytes(h) return (h:gsub("%x%x", function(c) return char(tonumber(c, 16)) end)) end

local function precheck(code, key)
	local c = decode(code)
	if not c then return nil, T("That is not a Nolvus unlock code. Copy it again from the access page or the launcher.") end
	if not PUBKEYS[c.version] then return nil, T("This code was made with a key this version of Nolvus Guides does not know. Update the addon.") end
	if c.game ~= GAME then
		return nil, (T("This code is for %s, not %s.")):format(c.game == "F" and "WoW Forever" or "Retail", GAME_NAME)
	end
	if c.expires <= now() then return nil, T("This code has expired. Get a fresh one from the access page or the launcher.") end
	if not key then return nil, T("Your character is still loading. Try again in a moment.") end
	return c
end

local state = "unknown" -- unknown | locked | checking | unlocked
local active             -- { code, expires, tier }

local function db()
	NolvusAccessDB = type(NolvusAccessDB) == "table" and NolvusAccessDB or {}
	local d = NolvusAccessDB
	d.codes = type(d.codes) == "table" and d.codes or {}
	d.verified = type(d.verified) == "table" and d.verified or {}
	return d
end

local function applied()
	if ns.Modules and ns.Modules.Retry then ns.Modules.Retry() end
	if ns.Guides then
		if ns.Guides.ScanInstalled then ns.Guides.ScanInstalled() end
	end
	if ns.Fire then ns.Fire("GUIDES_REGISTERED") end
	if ns.Fire then ns.Fire("ACCESS_CHANGED", true) end
end

local function setUnlocked(code, c)
	local was = state
	state, active = "unlocked", { code = code, expires = c.expires, tier = c.tier or "tester" }
	if was ~= "unlocked" then applied() end
end

local function setLocked()
	local was = state
	state, active = "locked", nil
	if was == "unlocked" and ns.Fire then ns.Fire("ACCESS_CHANGED", false) end
end

local function verifyAsync(code, c, key, done)
	local msg = "NLV" .. c.head .. key
	local pub = hexbytes(PUBKEYS[c.version])
	local Ed = ns.Ed25519
	if not (Ed and Ed.Verify) then return done(false) end
	local co = coroutine.create(function(tick) return Ed.Verify(c.sig, msg, pub, tick) end)
	local start = 0
	local clock = debugprofilestop or function() return os.clock() * 1000 end
	local function tick() if clock() - start > 8 then coroutine.yield() end end
	local function step()
		start = clock()
		local ok, res = coroutine.resume(co, tick)
		if not ok then return done(false) end
		if coroutine.status(co) == "dead" then return done(res == true) end
		if C_Timer then C_Timer.After(0, step) else step() end
	end
	step()
end

local function candidates(key)
	local d, list = db(), {}
	if d.codes[key .. GAME] then list[#list + 1] = d.codes[key .. GAME] end
	if type(NolvusLauncherCodes) == "table" then
		for _, code in ipairs(NolvusLauncherCodes) do
			if type(code) == "string" then list[#list + 1] = code end
		end
	end
	return list
end

function Access.Evaluate()
	local key = Access.CharKey()
	if not key then state = "unknown"; return state end
	local d = db()
	local pending = {}
	for _, code in ipairs(candidates(key)) do
		local c = precheck(code, key)
		if c then
			if d.verified[code] == key .. GAME then
				setUnlocked(code, c)
				verifyAsync(code, c, key, function(ok)
					if not ok then
						d.verified[code] = nil
						if active and active.code == code then setLocked(); say(T("Your unlock code did not pass the check. Levels 21+ are locked again.")) end
					end
				end)
				return state
			end
			pending[#pending + 1] = { code, c }
		end
	end
	if #pending == 0 then setLocked(); return state end
	state = "checking"
	local i = 0
	local function nextOne()
		i = i + 1
		local p = pending[i]
		if not p then setLocked(); return end
		verifyAsync(p[1], p[2], key, function(ok)
			if ok then
				d.verified[p[1]] = key .. GAME
				d.codes[key .. GAME] = p[1]
				setUnlocked(p[1], p[2])
			else
				nextOne()
			end
		end)
	end
	nextOne()
	return state
end

function Access.IsUnlocked()
	if state == "unknown" then Access.Evaluate() end
	if state == "unlocked" and active and active.expires <= now() then
		setLocked()
		say(T("Your unlock code has expired. Get a fresh one from the access page or the launcher."))
	end
	return state == "unlocked"
end

function Access.State() Access.IsUnlocked(); return state end
function Access.Tier()
	if not Access.IsUnlocked() then return nil end
	return active and active.tier or "tester"
end

function Access.Unlock(code)
	code = (code or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if code == "" then
		say(T("Paste your code after the command: /nolvus unlock CODE"))
		return
	end
	local key = Access.CharKey()
	local c, why = precheck(code, key)
	if not c then say(why); return end
	say(T("Checking your code..."))
	verifyAsync(code, c, key, function(ok)
		if not ok then
			say(T("That code is not for this character, or it was changed. Codes only work on the character they were made for."))
			return
		end
		local d = db()
		d.codes[key .. GAME] = code
		d.verified[code] = key .. GAME
		setUnlocked(code, c)
		say((T("Unlocked for %s until %s. Levels 21+ are now available.")):format(key, date("%Y-%m-%d", c.expires)))
	end)
end

local function statusLine()
	local s = Access.State()
	if s == "unlocked" then
		local days = floor((active.expires - now()) / 86400)
		return (T("Unlocked on this character, %d days left.")):format(days)
	elseif s == "checking" then
		return T("Checking your unlock code...")
	end
	return (T("Levels 1-20 are free. To unlock 21+, get a code at %s, then type /nolvus unlock CODE")):format(ACCESS_URL)
end

if ns.RegisterCommand then
	ns.RegisterCommand("unlock", Access.Unlock, T("Unlock levels 21+ with your code"))
	ns.RegisterCommand("access", function() say(statusLine()) end, T("Show whether this character is unlocked"))
end
