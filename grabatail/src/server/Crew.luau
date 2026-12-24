--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage:WaitForChild("Shared").Crew)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)

local Crew = {}

local function mates(lead: Player): { Runs.Run }
	local list = {}
	for _, run in Runs.Live do
		if run.Lead == lead then
			table.insert(list, run)
		end
	end
	return list
end

local function seat(list: { Runs.Run }): number
	for index = 1, Rules.Most do
		local free = true
		for _, run in list do
			if run.Seat == index then
				free = false
			end
		end
		if free then
			return index
		end
	end
	return Rules.Most
end

function Crew.start()
	Tell.on("Follow", function(player, id: any)
		if not Rules.Open then
			return
		end
		local lead = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
		if Runs.Live[player] or not lead or lead == player then
			return
		end
		local theirs = Runs.Live[lead]
		if not theirs or theirs.Lead or theirs.Over then
			return
		end
		local list = mates(lead)
		if #list >= Rules.Most then
			Tell.to(player, "Toast", "This crew is full")
			return
		end
		local place = seat(list)
		local run = Runs.begin(player, 1, lead)
		if not run then
			return
		end
		run.Seat = place
		run.Joined = theirs.S
		run.Top = theirs.S
		run.PullAt = os.clock() + Rules.Land - Rules.Wait
		theirs.Crew = math.max(theirs.Crew, #list + 1)
		Tell.all("Join", player.UserId, lead.UserId, place, theirs.S, true)
	end)
	Tell.on("Throw", function(player)
		local run = Runs.Live[player]
		local lead = run and run.Lead
		local theirs = lead and Runs.Live[lead]
		if not run or not lead or not theirs or theirs.Over then
			return
		end
		local now = os.clock()
		if now - run.PullAt < Rules.Wait * 0.94 then
			return
		end
		run.PullAt = now
		local item = Rules.item(run.Seat, run.Pulls)
		run.Pulls += 1
		Tell.all("Throw", player.UserId, lead.UserId, item, #mates(lead))
	end)
end

return Crew
