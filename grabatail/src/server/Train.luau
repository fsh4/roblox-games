--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Train = {}

type Work = { At: number, Idle: number, Reps: number }
local works: { [Player]: Work } = {}

local function stop(player: Player)
	local work = works[player]
	works[player] = nil
	if player:GetAttribute("Training") then
		player:SetAttribute("Training", nil)
		if work then
			Track.event(player, "Train", work.Reps)
		end
	end
end

function Train.start()
	Tell.on("Train", function(player, on: any)
		local profile = Data.get(player)
		if on ~= true or not profile or Runs.Live[player] or type(player:GetAttribute("Pen")) ~= "number" then
			stop(player)
			return
		end
		works[player] = { At = os.clock(), Idle = 0, Reps = 0 }
		player:SetAttribute("Training", profile.Bar)
	end)
	Tell.on("Rep", function(player, quick: any)
		local work, profile = works[player], Data.get(player)
		if not work or not profile or Runs.Live[player] then
			return
		end
		local now = os.clock()
		if now - work.At < Config.Train.Quick * 0.8 then
			return
		end
		work.Idle = if quick == true then 0 else work.Idle + math.min(now - work.At, Config.Train.Beat)
		work.At = now
		if work.Idle > Config.Train.Rest then
			stop(player)
			return
		end
		work.Reps += 1
		profile.Trained += Config.Train.Gain[profile.Bar]
		Tell.to(player, "Patch", { Trained = profile.Trained, Max = Runs.max(player) })
	end)
	Tell.on("Bar", function(player)
		local profile = Data.get(player)
		local price = if profile then Config.Train.Price[profile.Bar + 1] else nil
		if not profile or not price or not Money.take(player, price, "Bar") then
			return
		end
		profile.Bar += 1
		if player:GetAttribute("Training") then
			player:SetAttribute("Training", profile.Bar)
		end
		player:SetAttribute("Bar", profile.Bar)
		Track.event(player, "Bar", profile.Bar)
		Money.tell(player, { Bar = profile.Bar })
	end)
	Data.Ready:Connect(function(player: Player, profile: Data.Profile)
		player:SetAttribute("Bar", profile.Bar)
	end)
	Players.PlayerRemoving:Connect(function(player)
		works[player] = nil
	end)
end

return Train
