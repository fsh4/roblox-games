--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Grip = require(Shared.Grip)
local Intro = require(Shared.Intro)
local Rules = require(Shared.Rebirth)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Pens = require(script.Parent.Pens)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Rebirths = {}

function Rebirths.raise(player: Player, profile: Data.Profile)
	Money.settle(player)
	profile.Coins = 0
	profile.Trained = math.floor(profile.Trained * Rules.keep(profile.Rebirths))
	local worn = Intro.on(profile, "Wear")
	profile.Rebirths += 1
	if not worn and Intro.on(profile, "Wear") then
		profile.Worn = Grip.best(profile.Tails)
	end
	Runs.wear(player, profile)
	player:SetAttribute("Rebirths", profile.Rebirths)
	Runs.stats(player)
	Pens.changed(player, { Rebirths = profile.Rebirths, Trained = profile.Trained, Worn = profile.Worn, Max = Runs.max(player), Raised = profile.Rebirths })
	Tell.all("Raised", player.UserId, profile.Rebirths)
	Track.event(player, "Rebirth", profile.Rebirths)
	Track.step(player, "FirstRebirth")
end

function Rebirths.start()
	Data.Ready:Connect(function(player: Player, profile: Data.Profile)
		player:SetAttribute("Rebirths", profile.Rebirths)
	end)
	Tell.on("Rebirth", function(player)
		local profile = Data.get(player)
		if not profile or Runs.Live[player] then
			return
		end
		Money.settle(player)
		if Rules.ready(profile.Rebirths, profile.Coins, profile.Best) then
			Rebirths.raise(player, profile)
			task.spawn(Data.save, player)
		end
	end)
end

return Rebirths
