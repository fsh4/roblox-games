--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bubbles = require(Shared.Bubbles)
local Config = require(Shared.Config)
local Stations = require(Shared.Stations)
local Data = require(script.Parent.Data)
local GymParty = require(script.Parent.GymParty)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Quests = require(script.Parent.Quests)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Train = {}

type Bubble = { Id: number, Kind: number, Till: number }
type Work = { At: number, Idle: number, Reps: number, Next: number, Bubble: Bubble?, Times: number, Till: number }
local dice = Random.new()
local serial = 0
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

local function bubble(player: Player, work: Work, kind: number)
	local now = os.clock()
	local info = Bubbles.Kinds[kind]
	serial += 1
	work.Bubble = { Id = serial, Kind = kind, Till = now + info.Life + Bubbles.Grace }
	work.Next = now + info.Life + dice:NextNumber(Bubbles.Wait[1], Bubbles.Wait[2])
	Tell.to(player, "Bubble", serial, kind, dice:NextInteger(1, Bubbles.Spots))
end

function Train.bubble(player: Player, kind: number): boolean
	local work = works[player]
	if work then
		bubble(player, work, kind)
	end
	return work ~= nil
end

function Train.start()
	table.insert(Runs.Began, stop)
	Tell.on("Pop", function(player, id: any)
		local work = works[player]
		local row = if work then work.Bubble else nil
		if not work or not row or row.Id ~= id or os.clock() > row.Till then
			return
		end
		work.Bubble = nil
		work.Times = Bubbles.Kinds[row.Kind].Times
		work.Till = os.clock() + Bubbles.Last
		Tell.to(player, "Popped", row.Kind)
		Quests.bump(player, "Bubbles", 1)
	end)
	Tell.on("Train", function(player, on: any)
		local profile = Data.get(player)
		if on ~= true or not profile or player:GetAttribute("PetThrow") or player:GetAttribute("JarThrow") or player:GetAttribute("Tugging") or player:GetAttribute("Racing") or Runs.Live[player] or type(player:GetAttribute("Pen")) ~= "number" then
			stop(player)
			return
		end
		works[player] = { At = os.clock(), Idle = 0, Reps = 0, Next = os.clock() + dice:NextNumber(Bubbles.First[1], Bubbles.First[2]), Times = 1, Till = 0 }
		player:SetAttribute("Training", profile.Bar)
	end)
	Tell.on("Rep", function(player, quick: any)
		local work, profile = works[player], Data.get(player)
		if not work or not profile or Runs.Live[player] then
			return
		end
		local now = os.clock()
		local beat = Stations.beat(profile.Bar)
		if now - work.At < beat.Quick * 0.8 then
			return
		end
		work.Idle = if quick == true or player:GetAttribute("Auto") then 0 else work.Idle + math.min(now - work.At, beat.Slow)
		work.At = now
		if work.Idle > Config.Train.Rest then
			stop(player)
			return
		end
		work.Reps += 1
		profile.Trained += Config.Train.Gain[profile.Bar] * Perks.train(player) * GymParty.rep(player) * (if now < work.Till then work.Times else 1) * (if work.Reps % Config.Train.Every == 0 then Config.Train.Big else 1)
		Tell.to(player, "Patch", { Trained = profile.Trained, Max = Runs.max(player) })
		Quests.bump(player, "Reps", 1)
		if now >= work.Next then
			bubble(player, work, Bubbles.roll(dice:NextNumber()))
		end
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
