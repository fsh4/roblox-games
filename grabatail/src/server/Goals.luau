--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Goals)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Goals = {}
local COOL, OLD = 0.4, 5
local acted: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local sent: { [Player]: string } = setmetatable({}, { __mode = "k" }) :: any

local function look(player: Player, force: boolean?)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local goal = Rules.List[profile.Goal]
	local have = if goal then math.floor(Rules.have(profile, goal.Kind)) else 0
	local key = profile.Goal .. ":" .. have
	if force or sent[player] ~= key then
		sent[player] = key
		Tell.to(player, "Patch", { Goal = profile.Goal, Have = have, Fused = profile.Fused })
	end
end

local function claim(player: Player)
	local profile = Data.get(player)
	local now = os.clock()
	if not profile or not Data.live(player) or now - (acted[player] or -COOL) < COOL then
		return
	end
	acted[player] = now
	local goal = Rules.List[profile.Goal]
	if not goal or Rules.have(profile, goal.Kind) < goal.Need then
		look(player, true)
		return
	end
	local coins = Rules.pay(goal, Money.rate(player))
	profile.Goal += 1
	Money.add(player, coins, "Goal")
	if goal.Luck then
		Perks.give(player, "Luck", goal.Luck)
	end
	Money.tell(player, { GoalWon = { Coins = coins, Luck = goal.Luck, Text = goal.Text } })
	look(player, true)
	Track.event(player, "Goal", profile.Goal - 1)
	if profile.Goal == 4 then
		Track.step(player, "ThirdGoal")
	end
end

function Goals.start()
	Data.Ready:Connect(function(player: Player)
		local profile = Data.get(player)
		if profile and profile.Goal == 0 then
			profile.Goal = if profile.Runs >= OLD then Rules.skip(profile) else 1
		end
	end)
	Tell.on("Goal", claim)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				look(player)
			end
		end
	end)
end

return Goals
