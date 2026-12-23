--!strict
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared.Badges)
local Worlds = require(Shared.Worlds)

local Badges = {}

local ids: { [string]: number } = {}
for _, badge in List do
	ids[badge.Key] = badge.Id
end
local given: { [Player]: { [string]: boolean } } = {}

function Badges.give(player: Player, key: string)
	local id = ids[key]
	local mine = given[player] or {}
	given[player] = mine
	if not id or id == 0 or mine[key] then
		return
	end
	mine[key] = true
	task.spawn(function()
		local ok = pcall(function()
			if not BadgeService:UserHasBadgeAsync(player.UserId, id) then
				BadgeService:AwardBadgeAsync(player.UserId, id)
			end
		end)
		if not ok and given[player] then
			mine[key] = false
		end
	end)
end

function Badges.reached(player: Player, best: number)
	for index, world in Worlds.List do
		if index > 1 and best >= world.From then
			Badges.give(player, world.Name)
		end
	end
end

function Badges.gone(player: Player)
	given[player] = nil
end

return Badges
