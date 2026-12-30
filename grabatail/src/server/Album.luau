--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Intro = require(Shared.Intro)
local Rules = require(Shared.Album)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Album = {}

local function claim(player: Player, key: any)
	local profile = Data.get(player)
	if type(key) ~= "string" or not profile or not Intro.on(profile, "Book") or not Data.live(player) or not Rules.need(key, 1) then
		return
	end
	local before, reach = profile.Album[key] or 0, Rules.reach(profile.Tails, key)
	if reach <= before then
		return
	end
	Perks.settle(player)
	profile.Album[key] = reach
	local whole = key == Rules.All
	if not whole and before == 0 then
		Perks.give(player, "Luck", Rules.Minutes)
	end
	Perks.show(player)
	Money.tell(player, { Album = profile.Album, AlbumWon = { Key = key, From = before, To = reach } })
	Track.event(player, "Album", reach)
end

function Album.start()
	Tell.on("Album", claim)
end

return Album
