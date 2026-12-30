--!strict
local Tell = require(script.Parent.Tell)

local Restart = {}
local CALLS = { 300, 120, 30 }
local due: number?

local function say(left: number)
	local text = if left >= 90 then math.floor(left / 60 + 0.5) .. " minutes" else math.max(math.floor(left), 1) .. " seconds"
	Tell.all("Toast", "Game update in " .. text .. "! Your pets and coins are saved.")
end

function Restart.plan(at: number)
	due = at
	local left = at - os.time()
	if left <= 0 then
		return
	end
	say(left)
	for _, call in CALLS do
		if left > call + 20 then
			task.delay(left - call, function()
				if due == at then
					say(call)
				end
			end)
		end
	end
end

function Restart.start()
	pcall(function()
		(game :: any).ServerRestartScheduled:Connect(function(at: DateTime)
			Restart.plan(at.UnixTimestamp)
		end)
	end)
end

return Restart
