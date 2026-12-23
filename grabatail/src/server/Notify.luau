--!strict
local HttpService = game:GetService("HttpService")

local Data = require(script.Parent.Data)
local Runs = require(script.Parent.Runs)

local Notify = {}
local GIFT = ""
local KEY = "NOTIFY_KEY"
local HOUR = 17

local function send(id: number, message: string, at: number)
	pcall(function()
		HttpService:RequestAsync({
			Url = "https://apis.roblox.com/cloud/v2/users/" .. id .. "/notifications",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json", ["x-api-key"] = HttpService:GetSecret(KEY) } :: any,
			Body = HttpService:JSONEncode({
				source = { universe = "universes/" .. game.GameId },
				payload = { messageId = message, type = "MOMENT", scheduleTime = DateTime.fromUnixTimestamp(at):ToIsoDate(), joinExperience = { launchData = "gift" }, analyticsData = { category = "gift" } },
			}),
		})
	end)
end

function Notify.start()
	workspace:SetAttribute("Notices", GIFT ~= "")
	table.insert(Data.Leaving, function(player)
		local profile = Data.get(player)
		if GIFT ~= "" and profile and profile.Runs >= 2 and player.UserId > 0 then
			task.spawn(send, player.UserId, GIFT, (Runs.day() + 1) * 86400 + HOUR * 3600)
		end
	end)
end

return Notify
