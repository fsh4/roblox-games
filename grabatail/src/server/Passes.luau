--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage:WaitForChild("Shared").Products)

local Passes = {}
local TRIES, PATIENCE = 5, 4
local SURE = 6
local asking: { [string]: boolean } = {}
local left: { [Player]: number } = {}

function Passes.has(player: Player, key: string): boolean
	return player:GetAttribute(key) == true
end

function Passes.all(player: Player): { [string]: boolean }
	local list = {}
	for _, item in Products.Passes do
		list[item.Key] = Passes.has(player, item.Key)
	end
	return list
end

function Passes.find(id: number): Products.Item?
	for _, item in Products.Passes do
		if item.Id == id then
			return item
		end
	end
	return nil
end

function Passes.check(player: Player, found: (Player, string) -> ())
	left[player] = #Products.Passes
	for _, item in Products.Passes do
		task.spawn(function()
			local waiting = true
			for try = 1, if item.Id > 0 then TRIES else 0 do
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.Id)
				end)
				if not player.Parent then
					return
				end
				if ok then
					if owns and not Passes.has(player, item.Key) then
						found(player, item.Key)
					end
					break
				end
				if waiting then
					waiting = false
					left[player] -= 1
				end
				task.wait(2 ^ try)
				if not player.Parent then
					return
				end
			end
			if waiting and left[player] then
				left[player] -= 1
			end
		end)
	end
end

function Passes.sure(player: Player, item: Products.Item): boolean
	local key = player.UserId .. ":" .. item.Id
	if asking[key] then
		return false
	end
	asking[key] = true
	local owned = false
	for try = 1, SURE do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.Id)
		end)
		if not player.Parent then
			break
		elseif ok and owns then
			owned = true
			break
		elseif try < SURE then
			task.wait(try * 2)
		end
	end
	asking[key] = nil
	return owned and not Passes.has(player, item.Key)
end

function Passes.wait(player: Player)
	local from = os.clock()
	while left[player] ~= 0 and player.Parent and os.clock() - from < PATIENCE do
		task.wait(0.05)
	end
end

Players.PlayerRemoving:Connect(function(player)
	left[player] = nil
end)

return Passes
