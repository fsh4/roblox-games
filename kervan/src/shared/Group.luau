-- The Saz Games group reward: join the group in the lobby, claim a one-time gift. Pure data and rules, shared by
-- the server (grants it) and the client (draws the button and the popup).
local Group = {}

Group.ID = 273225384
Group.REWARD = 250
Group.CURRENCY = "Silver"
Group.COOLDOWN = 1.5
Group.RECHECKS = 4
Group.RECHECK_WAIT = 2
Group.WELCOME = 250
Group.WELCOME_DELAY = 12

Group.TITLE = "Join our group"
Group.OFFER = "Join our group for +250 Silver"
Group.CLAIMED = "Reward claimed. Thanks for joining!"
Group.NEED = "Join the group first, then press CLAIM"
Group.WAIT = "Joined? It can take a moment to show up. Press CLAIM again"

-- the group's own picture, drawn by Roblox
function Group.icon(size: number?): string
	local s = size or 150
	return string.format("rbxthumb://type=GroupIcon&id=%d&w=%d&h=%d", Group.ID, s, s)
end

-- what the server answers to a claim: ok (paid), done (paid before), need (not a member), wait (just joined)
function Group.verdict(claimed: boolean, member: boolean, joinedHint: boolean): string
	if claimed then
		return "done"
	end
	if member then
		return "ok"
	end
	return if joinedHint then "wait" else "need"
end

return Group
