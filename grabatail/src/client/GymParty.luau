--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Intro = require(Shared.Intro)
local Layout = require(Shared.Pens)
local Stampede = require(Shared.Stampede)
local Fx = require(script.Parent.Fx)
local Gym = require(script.Parent.Gym)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)
local GymBar = require(script.Parent.UI.GymBar)
local Invite = require(script.Parent.UI.Invite)
local Toast = require(script.Parent.UI.Toast)

local GymParty = { Go = nil :: ((CFrame) -> ())? }
local me = Players.LocalPlayer
local rules = Config.Party
local full = false

local function read(name: string, plain: any): any
	local value = Workspace:GetAttribute(name)
	return if value == nil then plain else value
end

local function go()
	local index = me:GetAttribute("Pen")
	if GymParty.Go and type(index) == "number" then
		GymParty.Go(Layout.gym(index) * CFrame.new(0, 3.1, -9))
	end
end

function GymParty.step()
	local live = Stampede.find(Workspace:GetServerTimeNow(), Stampede.Power)
	if not live or not Intro.on(Store.Profile, "Shop") then
		Gym.Party, full = 1, false
		GymBar.party(nil)
		Invite.set("Party", nil)
		return
	end
	local reps, goal, done = read("PartyReps", 0), read("PartyGoal", rules.Reps), read("PartyFull", false)
	Gym.Party = if done then rules.Full else rules.Times
	local line = if done then "Bar full: " .. rules.Full .. "x Grip!" else reps .. " / " .. goal .. " reps for " .. rules.Full .. "x"
	GymBar.party(if Gym.On then { Text = line, Share = if done then 1 else reps / goal, Full = done, Times = Gym.Party } else nil)
	if done and not full and Gym.On then
		Audio.play("Quest")
		Toast.say("Together! " .. rules.Full .. "x Grip until the end")
		local index = me:GetAttribute("Pen")
		if type(index) == "number" then
			Fx.burst("Confetti", (Layout.gym(index) * CFrame.new(0, 9, -2)).Position, 26)
		end
	end
	full = done
	Invite.set("Party", if Gym.On then nil else { Key = tostring(live.Id), Icon = "EvPower", Title = "Gym Party", Line = if done then line else "Train now: " .. rules.Times .. "x Grip", Color = "ffb02e", Text = "Go", Paint = "Lime", Press = go })
end

return GymParty
