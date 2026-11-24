local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL
local readable = ns.Compat.Readable

local format = string.format

local Social = {}
QoL.Social = Social

---------------------------------------------------------------------------
-- Who is a friend
---------------------------------------------------------------------------

local function byGUID(guid)
	if C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) then return true end
	if C_BattleNet and C_BattleNet.GetGameAccountInfoByGUID and C_BattleNet.GetGameAccountInfoByGUID(guid) then return true end
	return IsGuildMember and IsGuildMember(guid) and true or false
end

local function byName(name)
	if C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(name) then return true end
	local G = C_GuildInfo
	return G and G.MemberExistsByName and G.MemberExistsByName(name) and true or false
end

function Social.IsFriend(name, guid)
	guid, name = readable(guid), readable(name)
	if guid and guid ~= "" and byGUID(guid) then return true end
	if not name or name == "" then return false end
	if byName(name) then return true end
	local short = name:match("^([^%-]+)%-")
	return short and byName(short) or false
end

---------------------------------------------------------------------------
-- Blizzard's dialogs
---------------------------------------------------------------------------

local gamepadUI = ns.GamepadUI

local function nextFrame(fn)
	if C_Timer and C_Timer.After then ns.After(0, fn) else fn() end
end

local closePopup = QoL.ClosePopup

local function inCombat(unit)
	return UnitAffectingCombat and UnitAffectingCombat(unit) and true or false
end

local function hardcore()
	return C_GameRules and C_GameRules.IsHardcoreActive and C_GameRules.IsHardcoreActive() and true or false
end

---------------------------------------------------------------------------
-- Party invitations
---------------------------------------------------------------------------

function Social.PartyAnswer(name, guid, roleCheck)
	if Social.IsFriend(name, guid) then
		if not QoL.On("acceptPartyFriends") or QoL.Shift() or roleCheck then return nil end
		if WillAcceptInviteRemoveQueues and WillAcceptInviteRemoveQueues() then return nil end
		return "accept"
	end
	if QoL.On("declinePartyStrangers") then return "decline" end
	return nil
end

function Social.OnPartyInvite(_, name, isTank, isHealer, isDamage, _, _, guid)
	name = readable(name)
	local answer = Social.PartyAnswer(name, guid, (isTank or isHealer or isDamage) and true or false)
	if answer == "accept" and AcceptGroup then
		AcceptGroup()
		closePopup("PARTY_INVITE", "inviteAccepted")
		ns.Print(format(L["Joined %s's party."], name or "?"))
	elseif answer == "decline" and DeclineGroup then
		DeclineGroup()
		closePopup("PARTY_INVITE")
		ns.Print(format(L["Declined a party invitation from %s."], name or "?"))
	end
end

QoL.WhileOn({ "acceptPartyFriends", "declinePartyStrangers" }, "PARTY_INVITE_REQUEST", Social.OnPartyInvite)

---------------------------------------------------------------------------
-- Guild invitations
---------------------------------------------------------------------------

function Social.DeclineGuild(inviter)
	return QoL.On("declineGuildInvites") and not Social.IsFriend(inviter) or false
end

function Social.OnGuildInvite(_, inviter, guildName)
	inviter, guildName = readable(inviter), readable(guildName)
	if not (Social.DeclineGuild(inviter) and DeclineGuild) then return end
	DeclineGuild()
	nextFrame(function()
		local f = GuildInviteFrame
		if f and not gamepadUI() and f:IsShown() then f:Hide() end
	end)
	ns.Print(format(L["Declined an invitation to %s."], guildName or (inviter or "?")))
end

QoL.WhileOn("declineGuildInvites", "GUILD_INVITE_REQUEST", Social.OnGuildInvite)

---------------------------------------------------------------------------
-- Duels
---------------------------------------------------------------------------

function Social.DeclineDuel(challenger)
	return QoL.On("declineDuels") and not Social.IsFriend(challenger) or false
end

function Social.OnDuel(_, challenger)
	challenger = readable(challenger)
	if not (Social.DeclineDuel(challenger) and CancelDuel) then return end
	CancelDuel()
	closePopup("DUEL_REQUESTED")
	ns.Print(challenger and format(L["Declined a duel from %s."], challenger) or L["Declined a duel."])
end

QoL.WhileOn("declineDuels", "DUEL_REQUESTED", Social.OnDuel)
