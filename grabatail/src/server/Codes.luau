--!strict
local Players = game:GetService("Players")

local Util = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Util)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

type Code = { Coins: number, Minutes: number, Luck: number, Till: number? }

local Codes = {}
local LIST: { [string]: Code } = {
	TAILS = { Coins = 2500, Minutes = 10, Luck = 15 },
	XMAS = { Coins = 4000, Minutes = 20, Luck = 30, Till = 1799971200 },
	RIDETOGETHER = { Coins = 2500, Minutes = 10, Luck = 20 },
}
local TRIES, SPAN = 6, 60
local tried: { [Player]: { At: number, Count: number } } = {}

local function reply(player: Player, good: boolean, text: string)
	Tell.to(player, "Code", good, text)
end

function Codes.start()
	Players.PlayerRemoving:Connect(function(player)
		tried[player] = nil
	end)
	Tell.on("Code", function(player, text: any)
		local profile = Data.get(player)
		if not profile or type(text) ~= "string" or #text > 40 then
			return
		end
		local now = os.clock()
		local row = tried[player]
		if not row or now - row.At > SPAN then
			row = { At = now, Count = 0 }
			tried[player] = row
		end
		row.Count += 1
		if row.Count > TRIES then
			reply(player, false, "Too many tries. Wait a minute.")
			return
		end
		local key = string.upper((string.gsub(text, "[^%w]", "")))
		local code = LIST[key]
		if not code or (code.Till and os.time() > code.Till) then
			reply(player, false, "That code does not work")
			return
		elseif profile.Codes[key] then
			reply(player, false, "You already used this code")
			return
		end
		profile.Codes[key] = true
		local coins = math.max(code.Coins, math.floor(Money.rate(player) * code.Minutes * 60))
		Money.add(player, coins, "Code")
		Perks.give(player, "Luck", code.Luck)
		Money.tell(player)
		Track.event(player, "Code" .. key)
		reply(player, true, "+" .. Util.short(coins) .. " coins and 2x luck!")
	end)
end

return Codes
