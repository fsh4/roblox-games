local process = require("@lune/process")
local World = require("./world")
local Engine = require("./engine")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
local function shared(name)
	return World.within(World.serverContext, function()
		return Engine.require(World.game:GetService("ReplicatedStorage").Shared[name])
	end)
end
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local Data, Shop = World.server("Data"), World.server("Shop")
local Animals, Gifts = shared("Animals"), shared("Gifts")
local profile = Data.get(p)
profile.Runs, profile.Trained, profile.Coins, profile.Best = 6, 9000, 41000, 9000
profile.Gift.Day, profile.Gift.Streak = World.server("Runs").day() - 1, 3
local taken = 0
for _, info in Animals.List do
	if info.World == "Meadow" and taken < 6 then
		taken += 1
		profile.Tails[info.Name] = if taken < 4 then 7 else 1
	end
end
Shop.send(p)
local c = World.client(p)
World.run(1.5)
local failed = 0
local function check(name, ok, extra)
	if not ok then
		failed += 1
		print("FAIL", name, extra)
	end
end
local function shot(name, wait)
	World.run(wait or 0.7)
	World.snapshot(name, p)
end
local function open(module)
	local item = World.module(c, "UI." .. module)
	World.within(c, function()
		item.open()
	end)
end
shot("dots")
open("Index")
shot("album")
local Perks = World.server("Perks")
check("no luck yet", Perks.luck(p) == 1, Perks.luck(p))
World.button(c, "Index.Zone.Claim")
World.run(0.5)
check("half the zone gives luck", Perks.luck(p) == 2 and profile.Album.Meadow == 1, Perks.luck(p))
World.button(c, "Index.Total.Claim")
World.run(0.5)
check("twelve tails give luck forever", math.abs(Perks.luck(p) - 2.04) < 0.001 and profile.Album.All == 1, Perks.luck(p))
shot("claimed", 0.4)
local coins = Perks.coins(p)
for _, info in Animals.List do
	if info.World == "Meadow" then
		profile.Tails[info.Name] = 1
	end
end
World.within(c, function()
	local Net = World.module(c, "Net")
	for _, key in { "Meadow", "Meadow", "Any", "Nope", "Moon" } do
		Net.send("Album", key)
	end
end)
World.run(0.5)
check("a whole zone gives coins forever once", math.abs(Perks.coins(p) / coins - 1.03) < 0.001 and profile.Album.Meadow == 2 and profile.Album.Any == nil and profile.Album.Moon == nil, Perks.coins(p) / coins)
World.within(c, function()
	World.module(c, "UI.Modal").shut()
end)
World.run(0.5)
open("Gift")
shot("gift")
local before = profile.Coins
World.button(c, "Gift.Claim")
World.run(0.3)
check("day four pays coins and four minutes of luck", profile.Gift.Streak == 4 and profile.Coins >= before + Gifts.Days[4].Coins * Gifts.scale(profile.Best, 0) and Perks.boosted(p, "Luck"), profile.Boost.Luck)
shot("gifted", 0.3)
World.run(1.5)
profile.Best, profile.Rebirths = 9000, 0
open("Rebirth")
shot("birth")
World.write("build/" .. (if phone then "m" else "") .. "prizes.json")
print("problems", World.problems(), "failed", failed)
