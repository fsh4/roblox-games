--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Faults = { List = {} :: { [string]: number } }
local KEEP, EACH, REST = 40, 8, 60
local fresh: { [string]: number } = {}
local spent: { [Player]: number } = {}

function Faults.add(text: string)
	Faults.List[text] = (Faults.List[text] or 0) + 1
	fresh[text] = (fresh[text] or 0) + 1
end

function Faults.save()
	if not next(fresh) then
		return
	end
	local batch = fresh
	fresh = {}
	local ok = pcall(function()
		DataStoreService:GetDataStore("Faults"):UpdateAsync("v" .. game.PlaceVersion, function(old: any)
			local all: { [string]: number } = if type(old) == "table" then old else {}
			local count = 0
			for _ in all do
				count += 1
			end
			for text, times in batch do
				if all[text] then
					all[text] += times
				elseif count < KEEP then
					all[text] = times
					count += 1
				end
			end
			return all
		end)
	end)
	if not ok then
		for text, times in batch do
			fresh[text] = (fresh[text] or 0) + times
		end
	end
end

function Faults.start()
	local came: { [Player]: number } = {}
	local function join(player: Player)
		came[player] = os.clock()
	end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		join(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		came[player] = nil
	end)
	Tell.on("Loaded", function(player)
		local since = came[player]
		if since then
			came[player] = nil
			Track.event(player, "LoadSeconds", math.floor((os.clock() - since) * 10 + 0.5) / 10)
		end
	end)
	Tell.on("Fault", function(player, text: any)
		local used = spent[player] or 0
		if type(text) == "string" and #text <= 300 and utf8.len(text) and used < EACH then
			spent[player] = used + 1
			Faults.add(text)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		spent[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(REST)
			Faults.save()
		end
	end)
	game:BindToClose(Faults.save)
end

return Faults
