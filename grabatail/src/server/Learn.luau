--!strict
local Data = require(script.Parent.Data)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Learn = {}
local KEYS = { "Glove", "Train", "Bar", "Pen", "Sell", "Album", "Rebirth" }

local function done(player: Player, key: any)
	local profile = Data.get(player)
	if type(key) ~= "string" or not profile or not Data.live(player) or not table.find(KEYS, key) or profile.Learn[key] then
		return
	end
	profile.Learn[key] = true
	Tell.to(player, "Patch", { Learn = profile.Learn })
	Track.event(player, "Learn" .. key)
end

function Learn.start()
	Tell.on("Learn", done)
end

return Learn
