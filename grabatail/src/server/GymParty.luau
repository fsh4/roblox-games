--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stampede = require(Shared.Stampede)

local GymParty = {}
local rules = Config.Party
local event, reps, heads, full = 0, 0, 0, false
local seen: { [number]: boolean } = {}

local function tell()
	Workspace:SetAttribute("PartyReps", reps)
	Workspace:SetAttribute("PartyGoal", rules.Reps * math.max(1, heads))
	Workspace:SetAttribute("PartyFull", full)
end

function GymParty.rep(player: Player): number
	local live = Stampede.find(Workspace:GetServerTimeNow(), Stampede.Power)
	if not live then
		return 1
	end
	if live.Id ~= event then
		event, reps, heads, full = live.Id, 0, 0, false
		table.clear(seen)
	end
	if not seen[player.UserId] then
		seen[player.UserId] = true
		heads += 1
	end
	if not full then
		reps += 1
		full = reps >= rules.Reps * heads
	end
	tell()
	return if full then rules.Full else rules.Times
end

function GymParty.start()
	tell()
	task.spawn(function()
		while true do
			task.wait(1)
			if reps > 0 and not Stampede.find(Workspace:GetServerTimeNow(), Stampede.Power) then
				event, reps, heads, full = 0, 0, 0, false
				table.clear(seen)
				tell()
			end
		end
	end)
end

return GymParty
